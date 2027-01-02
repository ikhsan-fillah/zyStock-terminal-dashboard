package id.zystock.zystock

import android.app.ActivityManager
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.os.PowerManager
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

/**
 * Kanal kecil untuk layar Pengaturan: status baterai, membuka info app, versi
 * app, dan tingkat API Android. Tidak butuh izin tambahan.
 */
class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "id.zystock.zystock/sistem")
            .setMethodCallHandler { panggilan, hasil ->
                when (panggilan.method) {
                    "baterai" -> hasil.success(statusBaterai())
                    "bukaBaterai" -> {
                        startActivity(
                            Intent(
                                Settings.ACTION_APPLICATION_DETAILS_SETTINGS,
                                Uri.fromParts("package", packageName, null),
                            ),
                        )
                        hasil.success(null)
                    }
                    "sdk" -> hasil.success(Build.VERSION.SDK_INT)
                    "versi" -> hasil.success(
                        packageManager.getPackageInfo(packageName, 0).versionName,
                    )
                    else -> hasil.notImplemented()
                }
            }
    }

    private fun statusBaterai(): String {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P &&
            getSystemService(ActivityManager::class.java).isBackgroundRestricted
        ) {
            return "dibatasi"
        }
        val daya = getSystemService(PowerManager::class.java)
        return if (daya.isIgnoringBatteryOptimizations(packageName)) {
            "tidak_dibatasi"
        } else {
            "dioptimalkan"
        }
    }
}
