package co.nezam.duekeep

import android.Manifest
import android.content.pm.PackageManager
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private var pendingPermission: MethodChannel.Result? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        DeviceBridge.register(
            flutterEngine,
            context = this,
            activity = this,
            onPermissionResult = { pendingPermission = it },
        )
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray,
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode != DeviceBridge.PERMISSION_REQUEST) return
        val granted = ContextCompat.checkSelfPermission(
            this,
            Manifest.permission.CALL_PHONE,
        ) == PackageManager.PERMISSION_GRANTED
        // After a denial, Android only says "show a rationale" while the user
        // can still be asked again. When it does not, the choice is permanent
        // and only the system settings page can change it.
        val outcome = when {
            granted -> "granted"
            ActivityCompat.shouldShowRequestPermissionRationale(
                this,
                Manifest.permission.CALL_PHONE,
            ) -> "denied"
            else -> "permanentlyDenied"
        }
        pendingPermission?.success(outcome)
        pendingPermission = null
    }
}
