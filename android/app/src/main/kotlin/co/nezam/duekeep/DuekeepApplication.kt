package co.nezam.duekeep

import android.app.Application
import androidx.work.Configuration

/**
 * WorkManager's default startup initializer is removed in the manifest.
 * Implementing [Configuration.Provider] makes [androidx.work.WorkManager.getInstance]
 * initialize on first use, including when a scheduled refresh starts the process.
 */
class DuekeepApplication : Application(), Configuration.Provider {
    override val workManagerConfiguration: Configuration
        get() = Configuration.Builder().build()
}
