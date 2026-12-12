package co.nezam.duekeep

import android.content.Context
import androidx.work.Worker
import androidx.work.WorkerParameters
import io.flutter.FlutterInjector
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.embedding.engine.dart.DartExecutor
import io.flutter.plugins.GeneratedPluginRegistrant
import java.util.concurrent.CountDownLatch
import java.util.concurrent.TimeUnit
import java.util.concurrent.atomic.AtomicBoolean

class RefreshWorker(
    context: Context,
    params: WorkerParameters,
) : Worker(context, params) {
    override fun doWork(): Result {
        val loader = FlutterInjector.instance().flutterLoader()
        if (!loader.initialized()) {
            loader.startInitialization(applicationContext)
        }
        loader.ensureInitializationComplete(applicationContext, null)
        val engine = FlutterEngine(applicationContext)
        val latch = CountDownLatch(1)
        val ok = AtomicBoolean(false)
        try {
            GeneratedPluginRegistrant.registerWith(engine)
            DeviceBridge.register(
                engine,
                context = applicationContext,
                onFinished = { success ->
                    ok.set(success)
                    latch.countDown()
                },
            )
            engine.dartExecutor.executeDartEntrypoint(
                DartExecutor.DartEntrypoint(
                    loader.findAppBundlePath(),
                    "backgroundRefresh",
                ),
            )
            val finished = latch.await(5, TimeUnit.MINUTES)
            return if (finished && ok.get()) Result.success() else Result.retry()
        } catch (_: Exception) {
            return Result.retry()
        } finally {
            engine.destroy()
        }
    }
}
