package com.humint.app

import android.content.pm.PackageManager
import android.os.Build
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        FocusBlockerChannel.register(this, flutterEngine.dartExecutor.binaryMessenger)
        VoiceInputChannel.register(this, flutterEngine.dartExecutor.binaryMessenger)

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "com.humint.app/package_info",
        ).setMethodCallHandler { call, result ->
            if (call.method == "getPackageInfo") {
                try {
                    val packageInfo = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                        applicationContext.packageManager.getPackageInfo(
                            applicationContext.packageName,
                            PackageManager.PackageInfoFlags.of(0),
                        )
                    } else {
                        @Suppress("DEPRECATION")
                        applicationContext.packageManager.getPackageInfo(
                            applicationContext.packageName,
                            0,
                        )
                    }

                    val versionName = packageInfo.versionName ?: ""
                    val buildNumber = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
                        packageInfo.longVersionCode.toString()
                    } else {
                        @Suppress("DEPRECATION")
                        packageInfo.versionCode.toString()
                    }

                    result.success(
                        mapOf(
                            "version" to versionName,
                            "buildNumber" to buildNumber,
                        ),
                    )
                } catch (e: Exception) {
                    result.error("PACKAGE_INFO_ERROR", e.message, null)
                }
            } else {
                result.notImplemented()
            }
        }
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray,
    ) {
        if (VoiceInputChannel.onRequestPermissionsResult(requestCode, grantResults)) {
            return
        }
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
    }

    override fun onDestroy() {
        VoiceInputChannel.dispose()
        super.onDestroy()
    }
}
