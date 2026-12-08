package com.humint.app

import android.app.Activity
import android.app.AlarmManager
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.pm.ApplicationInfo
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.provider.Settings
import android.util.Log
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

object FocusBlockerChannel {
    private const val TAG = "HumintFocus"
    private const val CHANNEL_NAME = "com.humint.app/focus_blocker"

    fun register(activity: Activity, messenger: BinaryMessenger) {
        MethodChannel(messenger, CHANNEL_NAME).setMethodCallHandler { call, result ->
            handleCall(activity, call, result)
        }
    }

    private fun handleCall(
        activity: Activity,
        call: MethodCall,
        result: MethodChannel.Result,
    ) {
        val context = activity.applicationContext
        when (call.method) {
            "getCapabilities" -> {
                val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as? AlarmManager
                val canExact = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                    alarmManager?.canScheduleExactAlarms() ?: false
                } else {
                    true
                }
                result.success(
                    mapOf(
                        "supportsSystemAppBlocking" to true,
                        "supportsInstalledAppsQuery" to true,
                        "hasUsageAccessPermission" to FocusConfigStore.hasUsageAccessPermission(context),
                        "hasOverlayPermission" to FocusConfigStore.hasOverlayPermission(context),
                        "hasExactAlarmPermission" to canExact,
                        "hasNotificationPermission" to FocusConfigStore.areNotificationsEnabled(context),
                        "isIgnoringBatteryOptimizations" to FocusConfigStore.isIgnoringBatteryOptimizations(context),
                        "isXiaomiHyperOs" to FocusConfigStore.isXiaomiHyperOs(),
                        "deviceManufacturer" to Build.MANUFACTURER.orEmpty(),
                        "platformMode" to "android_native",
                    ),
                )
            }

            "getInstalledApps" -> {
                result.success(queryLaunchableApps(context))
            }

            "requestUsageAccessPermission" -> {
                launchWithFallbacks(
                    activity,
                    listOf(
                        Intent(
                            Settings.ACTION_USAGE_ACCESS_SETTINGS,
                            Uri.parse("package:${context.packageName}"),
                        ).apply {
                            flags = Intent.FLAG_ACTIVITY_NEW_TASK
                        },
                        Intent(Settings.ACTION_USAGE_ACCESS_SETTINGS).apply {
                            flags = Intent.FLAG_ACTIVITY_NEW_TASK
                        },
                        appDetailsIntent(context),
                    ),
                )
                result.success(null)
            }

            "requestOverlayPermission" -> {
                launchWithFallbacks(
                    activity,
                    listOf(
                        Intent(
                            Settings.ACTION_MANAGE_OVERLAY_PERMISSION,
                            Uri.parse("package:${context.packageName}"),
                        ).apply {
                            flags = Intent.FLAG_ACTIVITY_NEW_TASK
                        },
                        Intent(Settings.ACTION_MANAGE_OVERLAY_PERMISSION).apply {
                            flags = Intent.FLAG_ACTIVITY_NEW_TASK
                        },
                        appDetailsIntent(context),
                    ),
                )
                result.success(null)
            }

            "requestExactAlarmPermission" -> {
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                    val intent = Intent(
                        Settings.ACTION_REQUEST_SCHEDULE_EXACT_ALARM,
                        Uri.parse("package:${context.packageName}"),
                    ).apply {
                        flags = Intent.FLAG_ACTIVITY_NEW_TASK
                    }
                    try {
                        activity.startActivity(intent)
                    } catch (_: Exception) {
                        val fallback = Intent(
                            Settings.ACTION_APPLICATION_DETAILS_SETTINGS,
                            Uri.parse("package:${context.packageName}"),
                        ).apply {
                            flags = Intent.FLAG_ACTIVITY_NEW_TASK
                        }
                        activity.startActivity(fallback)
                    }
                }
                result.success(null)
            }

            "openAppNotificationSettings" -> {
                val intent = Intent().apply {
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                        action = Settings.ACTION_APP_NOTIFICATION_SETTINGS
                        putExtra(Settings.EXTRA_APP_PACKAGE, context.packageName)
                    } else {
                        action = Settings.ACTION_APPLICATION_DETAILS_SETTINGS
                        data = Uri.parse("package:${context.packageName}")
                    }
                    flags = Intent.FLAG_ACTIVITY_NEW_TASK
                }
                activity.startActivity(intent)
                result.success(null)
            }

            "requestIgnoreBatteryOptimizations" -> {
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                    val primary = Intent(
                        Settings.ACTION_REQUEST_IGNORE_BATTERY_OPTIMIZATIONS,
                        Uri.parse("package:${context.packageName}"),
                    ).apply {
                        flags = Intent.FLAG_ACTIVITY_NEW_TASK
                    }
                    launchWithFallbacks(
                        activity,
                        listOf(
                            primary,
                            Intent(Settings.ACTION_IGNORE_BATTERY_OPTIMIZATION_SETTINGS).apply {
                                flags = Intent.FLAG_ACTIVITY_NEW_TASK
                            },
                            appDetailsIntent(context),
                        ),
                    )
                }
                result.success(null)
            }

            "openOemAutostartSettings" -> {
                val miuiComponent = Intent().apply {
                    component = ComponentName(
                        "com.miui.securitycenter",
                        "com.miui.permcenter.autostart.AutoStartManagementActivity",
                    )
                    flags = Intent.FLAG_ACTIVITY_NEW_TASK
                }
                val miuiAction = Intent("miui.intent.action.OP_AUTO_START").apply {
                    addCategory(Intent.CATEGORY_DEFAULT)
                    flags = Intent.FLAG_ACTIVITY_NEW_TASK
                }
                launchWithFallbacks(
                    activity,
                    listOf(miuiComponent, miuiAction, appDetailsIntent(context)),
                )
                result.success(null)
            }

            "openOemBackgroundSettings" -> {
                val miuiPermEditor = Intent("miui.intent.action.APP_PERM_EDITOR").apply {
                    setClassName(
                        "com.miui.securitycenter",
                        "com.miui.permcenter.permissions.PermissionsEditorActivity",
                    )
                    putExtra("extra_pkgname", context.packageName)
                    flags = Intent.FLAG_ACTIVITY_NEW_TASK
                }
                val miuiPermActionOnly = Intent("miui.intent.action.APP_PERM_EDITOR").apply {
                    putExtra("extra_pkgname", context.packageName)
                    flags = Intent.FLAG_ACTIVITY_NEW_TASK
                }
                val miuiAutostart = Intent().apply {
                    component = ComponentName(
                        "com.miui.securitycenter",
                        "com.miui.permcenter.autostart.AutoStartManagementActivity",
                    )
                    flags = Intent.FLAG_ACTIVITY_NEW_TASK
                }
                launchWithFallbacks(
                    activity,
                    listOf(
                        miuiPermEditor,
                        miuiPermActionOnly,
                        miuiAutostart,
                        appDetailsIntent(context),
                    ),
                )
                result.success(null)
            }

            "syncFocusConfig" -> {
                @Suppress("UNCHECKED_CAST")
                val blocked = call.argument<List<String>>("blockedPackages") ?: emptyList()
                @Suppress("UNCHECKED_CAST")
                val allowed = call.argument<List<String>>("allowedPackages") ?: emptyList()
                @Suppress("UNCHECKED_CAST")
                val schedules = call.argument<List<Map<String, Any?>>>("schedules") ?: emptyList()
                val focusNotifEnabled = call.argument<Boolean>("focusNotificationsEnabled") ?: true
                @Suppress("UNCHECKED_CAST")
                val dismissedOccurrences = call.argument<List<String>>("dismissedOccurrences")

                FocusConfigStore.syncConfig(
                    context = context,
                    blockedPackages = blocked,
                    allowedPackages = allowed,
                    schedules = schedules,
                    focusNotificationsEnabled = focusNotifEnabled,
                    dismissedOccurrences = dismissedOccurrences,
                )
                FocusScheduleAlarmReceiver.scheduleAllAlarms(context)
                result.success(null)
            }

            "startNativeBlockingSession" -> {
                val sessionId = call.argument<String>("sessionId") ?: ""
                val scheduleId = call.argument<String>("scheduleId")
                val label = call.argument<String>("label") ?: "Mode Fokus"
                val endEpochMs = call.argument<Number>("endEpochMs")?.toLong() ?: 0L
                @Suppress("UNCHECKED_CAST")
                val blocked = call.argument<List<String>>("blockedPackages")?.toSet()
                @Suppress("UNCHECKED_CAST")
                val allowed = call.argument<List<String>>("allowedPackages")?.toSet()
                val wasAutomatic = call.argument<Boolean>("wasAutomatic") ?: false

                Log.i(TAG, "MethodChannel startNativeBlockingSession: sessionId=$sessionId blocked=$blocked allowed=$allowed")
                FocusConfigStore.startSession(
                    context = context,
                    sessionId = sessionId,
                    scheduleId = scheduleId,
                    label = label,
                    endEpochMs = endEpochMs,
                    blockedPackages = blocked,
                    allowedPackages = allowed,
                    wasAutomatic = wasAutomatic,
                )
                FocusScheduleAlarmReceiver.startMonitorService(context)
                result.success(null)
            }

            "stopNativeBlockingSession" -> {
                Log.i(TAG, "MethodChannel stopNativeBlockingSession")
                FocusConfigStore.stopSession(context)
                FocusShieldOverlayManager.dismiss(context, abandonAudioFocus = false)
                FocusShieldActivity.finishIfActive()
                FocusAudioFocusManager.abandon(context, "manual_session_stopped")
                FocusMonitorService.markStopped()
                context.stopService(Intent(context, FocusMonitorService::class.java))
                result.success(null)
            }

            "ensureNativeEnforcement" -> {
                if (!FocusConfigStore.isSessionActive(context)) {
                    result.success(false)
                } else {
                    result.success(FocusScheduleAlarmReceiver.startMonitorService(context))
                }
            }

            "updateActiveSession" -> {
                val label = call.argument<String>("label") ?: "Mode Fokus"
                val endEpochMs = call.argument<Number>("endEpochMs")?.toLong() ?: 0L
                @Suppress("UNCHECKED_CAST")
                val blocked = call.argument<List<String>>("blockedPackages")?.toSet()
                @Suppress("UNCHECKED_CAST")
                val allowed = call.argument<List<String>>("allowedPackages")?.toSet()
                FocusConfigStore.updateActiveSession(
                    context = context,
                    label = label,
                    endEpochMs = endEpochMs,
                    blockedPackages = blocked,
                    allowedPackages = allowed,
                )
                FocusScheduleAlarmReceiver.scheduleAllAlarms(context)
                result.success(null)
            }

            "getNativeFocusState" -> {
                result.success(FocusConfigStore.getStateMap(context))
            }

            else -> result.notImplemented()
        }
    }

    private fun queryLaunchableApps(context: Context): List<Map<String, Any>> {
        val pm = context.packageManager
        val mainIntent = Intent(Intent.ACTION_MAIN, null).apply {
            addCategory(Intent.CATEGORY_LAUNCHER)
        }
        val resolveInfos = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            pm.queryIntentActivities(
                mainIntent,
                PackageManager.ResolveInfoFlags.of(PackageManager.MATCH_ALL.toLong()),
            )
        } else {
            @Suppress("DEPRECATION")
            pm.queryIntentActivities(mainIntent, 0)
        }

        val seen = mutableSetOf<String>()
        val items = mutableListOf<Map<String, Any>>()
        for (info in resolveInfos) {
            val pkg = info.activityInfo?.packageName ?: continue
            if (!seen.add(pkg)) continue
            if (FocusConfigStore.isSystemSafePackage(context, pkg)) continue

            val appName = info.loadLabel(pm)?.toString()?.trim().orEmpty()
            if (appName.isEmpty()) continue

            val appInfo = info.activityInfo.applicationInfo
            val isSystem = (appInfo.flags and ApplicationInfo.FLAG_SYSTEM) != 0

            items.add(
                mapOf(
                    "packageId" to pkg,
                    "appName" to appName,
                    "category" to if (isSystem) "Sistem" else "Aplikasi",
                    "isSystemApp" to isSystem,
                ),
            )
        }

        val sorted = items.sortedBy { (it["appName"] as String).lowercase() }
        Log.i(TAG, "queryLaunchableApps found ${sorted.size} launchable apps")
        return sorted
    }

    private fun appDetailsIntent(context: Context): Intent = Intent(
        Settings.ACTION_APPLICATION_DETAILS_SETTINGS,
        Uri.parse("package:${context.packageName}"),
    ).apply {
        flags = Intent.FLAG_ACTIVITY_NEW_TASK
    }

    private fun launchWithFallbacks(activity: Activity, candidates: List<Intent>) {
        for (intent in candidates) {
            try {
                activity.startActivity(intent)
                return
            } catch (_: Exception) {
                // Try next OEM/standard settings fallback.
            }
        }
    }
}
