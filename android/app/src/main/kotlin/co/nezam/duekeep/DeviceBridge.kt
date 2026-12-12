package co.nezam.duekeep

import android.Manifest
import android.app.Activity
import android.app.AlarmManager
import android.app.AppOpsManager
import android.app.usage.NetworkStats
import android.app.usage.NetworkStatsManager
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.net.ConnectivityManager
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.os.Process
import android.provider.Settings
import android.telephony.SubscriptionManager
import android.telephony.TelephonyManager
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import androidx.core.net.toUri
import androidx.work.ExistingPeriodicWorkPolicy
import androidx.work.PeriodicWorkRequestBuilder
import androidx.work.WorkManager
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.util.concurrent.TimeUnit
import java.util.concurrent.atomic.AtomicBoolean

object DeviceBridge {
    const val CHANNEL = "co.nezam.duekeep/device"
    const val PERMISSION_REQUEST = 4101
    const val REFRESH_WORK = "duekeep-line-refresh"

    fun register(
        engine: FlutterEngine,
        context: Context,
        activity: Activity? = null,
        onPermissionResult: ((MethodChannel.Result) -> Unit)? = null,
        onFinished: ((Boolean) -> Unit)? = null,
    ) {
        MethodChannel(engine.dartExecutor.binaryMessenger, CHANNEL)
            .setMethodCallHandler { call, result ->
                try {
                    handle(call, result, context, activity, onPermissionResult, onFinished)
                } catch (error: Exception) {
                    result.error(
                        "device",
                        error.message ?: "The phone could not do that.",
                        null,
                    )
                }
            }
    }

    private fun handle(
        call: MethodCall,
        result: MethodChannel.Result,
        context: Context,
        activity: Activity?,
        onPermissionResult: ((MethodChannel.Result) -> Unit)?,
        onFinished: ((Boolean) -> Unit)?,
    ) {
        val resolved = context
        when (call.method) {
            "permissions" -> result.success(permissionMap(resolved))
            "requestPhone" -> requestPhone(activity, result, onPermissionResult)
            "openUsageSettings" -> {
                openSettings(resolved, Intent(Settings.ACTION_USAGE_ACCESS_SETTINGS))
                result.success(null)
            }
            "openAppSettings" -> {
                val intent = Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS).apply {
                    data = "package:${resolved.packageName}".toUri()
                }
                openSettings(resolved, intent)
                result.success(null)
            }
            "sendUssd" -> {
                val code = call.argument<String>("code")?.trim().orEmpty()
                if (code.isEmpty()) {
                    result.error("ussd", "The USSD code is empty.", null)
                } else {
                    sendUssd(resolved, code, result)
                }
            }
            "mobileBytes" -> mobileBytes(resolved, call, result)
            "setPeriodicRefresh" -> {
                val enabled = call.argument<Boolean>("enabled") == true
                val hours = call.argument<Int>("hours") ?: 24
                setPeriodic(resolved, enabled, hours)
                result.success(null)
            }
            "refreshFinished" -> {
                onFinished?.invoke(call.argument<Boolean>("ok") == true)
                result.success(null)
            }
            else -> result.notImplemented()
        }
    }

    private fun permissionMap(context: Context): Map<String, Boolean> {
        return mapOf(
            "callPhone" to granted(context, Manifest.permission.CALL_PHONE),
            "notifications" to notificationsGranted(context),
            "exactAlarm" to canScheduleExact(context),
            "usage" to hasUsageAccess(context),
        )
    }

    private fun notificationsGranted(context: Context): Boolean {
        if (Build.VERSION.SDK_INT < 33) return true
        return granted(context, Manifest.permission.POST_NOTIFICATIONS)
    }

    private fun granted(context: Context, permission: String): Boolean {
        return ContextCompat.checkSelfPermission(context, permission) ==
            PackageManager.PERMISSION_GRANTED
    }

    private fun canScheduleExact(context: Context): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.S) return true
        val alarms = context.getSystemService(AlarmManager::class.java) ?: return false
        return alarms.canScheduleExactAlarms()
    }

    private fun hasUsageAccess(context: Context): Boolean {
        val appOps = context.getSystemService(AppOpsManager::class.java) ?: return false
        val mode = appOps.unsafeCheckOpNoThrow(
            AppOpsManager.OPSTR_GET_USAGE_STATS,
            Process.myUid(),
            context.packageName,
        )
        return mode == AppOpsManager.MODE_ALLOWED
    }

    private fun requestPhone(
        activity: Activity?,
        result: MethodChannel.Result,
        onPermissionResult: ((MethodChannel.Result) -> Unit)?,
    ) {
        if (activity == null) {
            result.error("permission", "Open Duekeep to grant phone access.", null)
            return
        }
        val needed = arrayOf(
            Manifest.permission.CALL_PHONE,
            Manifest.permission.READ_PHONE_STATE,
            Manifest.permission.READ_PHONE_NUMBERS,
        )
        if (needed.all { granted(activity, it) }) {
            result.success("granted")
            return
        }
        onPermissionResult?.invoke(result)
        ActivityCompat.requestPermissions(activity, needed, PERMISSION_REQUEST)
    }

    private fun openSettings(context: Context, intent: Intent) {
        intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        context.startActivity(intent)
    }

    private fun sendUssd(context: Context, code: String, result: MethodChannel.Result) {
        if (!granted(context, Manifest.permission.CALL_PHONE)) {
            result.error(
                "permission",
                "Phone permission is required to dial USSD. Grant it in Settings, or type the values by hand.",
                null,
            )
            return
        }
        val telephony = context.getSystemService(TelephonyManager::class.java)
        if (telephony == null) {
            result.error("telephony", "This device has no phone service.", null)
            return
        }
        val handler = Handler(Looper.getMainLooper())
        val done = AtomicBoolean(false)
        fun finish(block: () -> Unit) {
            if (done.compareAndSet(false, true)) block()
        }
        handler.postDelayed({
            finish {
                result.error(
                    "timeout",
                    "The carrier did not answer within 25 seconds. Type the values by hand.",
                    null,
                )
            }
        }, 25_000)
        try {
            telephony.sendUssdRequest(
                code,
                object : TelephonyManager.UssdResponseCallback() {
                    override fun onReceiveUssdResponse(
                        telephonyManager: TelephonyManager,
                        request: String,
                        response: CharSequence,
                    ) {
                        handler.post { finish { result.success(response.toString()) } }
                    }

                    override fun onReceiveUssdResponseFailed(
                        telephonyManager: TelephonyManager,
                        request: String,
                        failureCode: Int,
                    ) {
                        handler.post {
                            finish {
                                result.error("ussd", ussdFailureMessage(failureCode), failureCode)
                            }
                        }
                    }
                },
                handler,
            )
        } catch (error: SecurityException) {
            finish {
                result.error(
                    "permission",
                    error.message ?: "The system blocked the USSD request.",
                    null,
                )
            }
        } catch (error: Exception) {
            finish { result.error("ussd", error.message ?: "Could not send USSD.", null) }
        }
    }

    private fun ussdFailureMessage(code: Int): String {
        return when (code) {
            TelephonyManager.USSD_RETURN_FAILURE ->
                "The carrier rejected the USSD request."
            TelephonyManager.USSD_ERROR_SERVICE_UNAVAIL ->
                "USSD is unavailable. Check that a SIM is active and try again from the app."
            else -> "USSD failed (code $code)."
        }
    }

    private fun mobileBytes(context: Context, call: MethodCall, result: MethodChannel.Result) {
        if (!hasUsageAccess(context)) {
            result.success(null)
            return
        }
        val start = call.argument<Number>("startMs")?.toLong() ?: 0L
        val end = call.argument<Number>("endMs")?.toLong() ?: System.currentTimeMillis()
        try {
            result.success(readMobileBytes(context, start, end).toString())
        } catch (error: Exception) {
            result.error(
                "usage",
                error.message ?: "Could not read mobile data usage.",
                null,
            )
        }
    }

    @Suppress("DEPRECATION")
    private fun readMobileBytes(context: Context, start: Long, end: Long): Long {
        val stats = context.getSystemService(Context.NETWORK_STATS_SERVICE) as NetworkStatsManager
        try {
            return bucketBytes(stats, null, start, end)
        } catch (_: Exception) {
            val ids = subscriberIds(context)
            if (ids.isEmpty()) throw IllegalStateException(
                "Android did not return a mobile-data total for this cycle.",
            )
            var total = 0L
            var any = false
            var last: Exception? = null
            for (id in ids) {
                try {
                    total += bucketBytes(stats, id, start, end)
                    any = true
                } catch (error: Exception) {
                    last = error
                }
            }
            if (!any) throw last ?: IllegalStateException("Could not read mobile data.")
            return total
        }
    }

    @Suppress("DEPRECATION")
    private fun bucketBytes(
        stats: NetworkStatsManager,
        subscriberId: String?,
        start: Long,
        end: Long,
    ): Long {
        val bucket: NetworkStats.Bucket =
            stats.querySummaryForDevice(ConnectivityManager.TYPE_MOBILE, subscriberId, start, end)
        val rx = if (bucket.rxBytes > 0) bucket.rxBytes else 0L
        val tx = if (bucket.txBytes > 0) bucket.txBytes else 0L
        return rx + tx
    }

    @Suppress("DEPRECATION", "MissingPermission")
    private fun subscriberIds(context: Context): List<String> {
        if (!granted(context, Manifest.permission.READ_PHONE_STATE)) return emptyList()
        val found = mutableListOf<String>()
        try {
            val manager = context.getSystemService(SubscriptionManager::class.java) ?: return emptyList()
            val infos = manager.activeSubscriptionInfoList ?: return emptyList()
            val base = context.getSystemService(TelephonyManager::class.java) ?: return emptyList()
            for (info in infos) {
                val telephony = base.createForSubscriptionId(info.subscriptionId)
                try {
                    val id = telephony.subscriberId
                    if (!id.isNullOrBlank()) found.add(id)
                } catch (_: SecurityException) {
                    // Ordinary apps cannot read the subscriber id on Android 10+.
                }
            }
        } catch (_: SecurityException) {
            return emptyList()
        }
        return found
    }

    fun setPeriodic(context: Context, enabled: Boolean, hours: Int) {
        // The manifest removes WorkManager's startup initializer. The
        // Application supplies a configuration, and getInstance builds
        // WorkManager the first time a refresh is scheduled.
        val work = WorkManager.getInstance(context.applicationContext)
        if (!enabled) {
            work.cancelUniqueWork(REFRESH_WORK)
            return
        }
        val interval = hours.coerceAtLeast(12).toLong()
        val request = PeriodicWorkRequestBuilder<RefreshWorker>(interval, TimeUnit.HOURS).build()
        work.enqueueUniquePeriodicWork(
            REFRESH_WORK,
            ExistingPeriodicWorkPolicy.UPDATE,
            request,
        )
    }
}
