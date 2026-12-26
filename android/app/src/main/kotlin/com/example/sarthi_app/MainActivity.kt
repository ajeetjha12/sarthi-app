package com.example.sarthi_app

import android.app.AppOpsManager
import android.app.usage.UsageStatsManager
import android.content.Context
import android.content.Intent
import android.os.Process
import android.provider.CallLog
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import org.json.JSONArray
import org.json.JSONObject
import java.util.Calendar

class MainActivity : FlutterActivity() {

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "sarthi/device")
            .setMethodCallHandler { call, result ->
                try {
                    when (call.method) {
                        "status" -> result.success(
                            hashMapOf<String, Any>(
                                "usage" to hasUsageAccess(),
                                "notifications" to hasNotificationAccess(),
                                "accessibility" to hasAccessibility(),
                                "overlay" to Settings.canDrawOverlays(this)
                            )
                        )
                        "openUsageSettings" -> { open(Settings.ACTION_USAGE_ACCESS_SETTINGS); result.success(true) }
                        "openNotificationSettings" -> { open("android.settings.ACTION_NOTIFICATION_LISTENER_SETTINGS"); result.success(true) }
                        "openAccessibilitySettings" -> { open(Settings.ACTION_ACCESSIBILITY_SETTINGS); result.success(true) }
                        "openAppSettings" -> {
                            val i = Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS)
                            i.data = android.net.Uri.parse("package:" + packageName)
                            i.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                            startActivity(i)
                            result.success(true)
                        }
                        "usage" -> result.success(usageJson(call.argument<Int>("days") ?: 1))
                        "notifications" -> result.success(SarthiNotificationListener.dump(applicationContext))
                        "callLog" -> result.success(callLogJson(call.argument<Int>("limit") ?: 30))
                        "armSend" -> { SarthiAccessibilityService.armed = System.currentTimeMillis(); result.success(true) }
                        "openOverlaySettings" -> {
                            val i = Intent(Settings.ACTION_MANAGE_OVERLAY_PERMISSION)
                            i.data = android.net.Uri.parse("package:" + packageName)
                            i.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                            startActivity(i)
                            result.success(true)
                        }
                        "setAlarm" -> {
                            val i = Intent(android.provider.AlarmClock.ACTION_SET_ALARM)
                            i.putExtra(android.provider.AlarmClock.EXTRA_HOUR, call.argument<Int>("hour") ?: 0)
                            i.putExtra(android.provider.AlarmClock.EXTRA_MINUTES, call.argument<Int>("minute") ?: 0)
                            i.putExtra(android.provider.AlarmClock.EXTRA_MESSAGE, call.argument<String>("label") ?: "Sarthi")
                            i.putExtra(android.provider.AlarmClock.EXTRA_SKIP_UI, true)
                            i.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                            startActivity(i)
                            result.success(true)
                        }
                        "setTimer" -> {
                            val i = Intent(android.provider.AlarmClock.ACTION_SET_TIMER)
                            i.putExtra(android.provider.AlarmClock.EXTRA_LENGTH, call.argument<Int>("seconds") ?: 60)
                            i.putExtra(android.provider.AlarmClock.EXTRA_MESSAGE, call.argument<String>("label") ?: "Sarthi")
                            i.putExtra(android.provider.AlarmClock.EXTRA_SKIP_UI, true)
                            i.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                            startActivity(i)
                            result.success(true)
                        }
                        "bringToFront" -> {
                            val i = Intent(this, MainActivity::class.java)
                            i.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_REORDER_TO_FRONT or Intent.FLAG_ACTIVITY_SINGLE_TOP)
                            startActivity(i)
                            result.success(true)
                        }
                        "startListenService" -> {
                            val i = Intent(this, SarthiListenService::class.java)
                            if (android.os.Build.VERSION.SDK_INT >= 26) startForegroundService(i) else startService(i)
                            result.success(true)
                        }
                        "stopListenService" -> {
                            stopService(Intent(this, SarthiListenService::class.java))
                            result.success(true)
                        }
                        "openBatterySettings" -> { open(Settings.ACTION_IGNORE_BATTERY_OPTIMIZATION_SETTINGS); result.success(true) }
                        else -> result.notImplemented()
                    }
                } catch (e: Exception) {
                    result.error("ERR", e.message, null)
                }
            }
    }

    private fun open(action: String) {
        startActivity(Intent(action).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
    }

    private fun hasUsageAccess(): Boolean {
        val ops = getSystemService(Context.APP_OPS_SERVICE) as AppOpsManager
        @Suppress("DEPRECATION")
        val mode = ops.checkOpNoThrow(AppOpsManager.OPSTR_GET_USAGE_STATS, Process.myUid(), packageName)
        return mode == AppOpsManager.MODE_ALLOWED
    }

    private fun hasNotificationAccess(): Boolean {
        val flat = Settings.Secure.getString(contentResolver, "enabled_notification_listeners") ?: ""
        return flat.contains(packageName)
    }

    private fun hasAccessibility(): Boolean {
        val flat = Settings.Secure.getString(contentResolver, Settings.Secure.ENABLED_ACCESSIBILITY_SERVICES) ?: ""
        return flat.contains(packageName)
    }

    private fun label(pkg: String): String = try {
        val ai = packageManager.getApplicationInfo(pkg, 0)
        packageManager.getApplicationLabel(ai).toString()
    } catch (e: Exception) {
        pkg
    }

    private fun usageJson(days: Int): String {
        val usm = getSystemService(Context.USAGE_STATS_SERVICE) as UsageStatsManager
        val cal = Calendar.getInstance()
        cal.set(Calendar.HOUR_OF_DAY, 0)
        cal.set(Calendar.MINUTE, 0)
        cal.set(Calendar.SECOND, 0)
        cal.set(Calendar.MILLISECOND, 0)
        cal.add(Calendar.DAY_OF_YEAR, -(days - 1))
        val start = cal.timeInMillis
        val end = System.currentTimeMillis()
        val stats = usm.queryAndAggregateUsageStats(start, end)
        val arr = JSONArray()
        stats.values
            .filter { it.totalTimeInForeground > 60000L }
            .sortedByDescending { it.totalTimeInForeground }
            .take(30)
            .forEach {
                val o = JSONObject()
                o.put("app", label(it.packageName))
                o.put("package", it.packageName)
                o.put("minutes", it.totalTimeInForeground / 60000L)
                o.put("last", it.lastTimeUsed)
                arr.put(o)
            }
        return arr.toString()
    }

    private fun callLogJson(limit: Int): String {
        val arr = JSONArray()
        val cur = contentResolver.query(
            CallLog.Calls.CONTENT_URI,
            arrayOf(
                CallLog.Calls.NUMBER, CallLog.Calls.CACHED_NAME, CallLog.Calls.TYPE,
                CallLog.Calls.DATE, CallLog.Calls.DURATION
            ),
            null, null, CallLog.Calls.DATE + " DESC"
        ) ?: return arr.toString()
        cur.use {
            var n = 0
            while (it.moveToNext() && n < limit) {
                val o = JSONObject()
                o.put("number", it.getString(0) ?: "")
                o.put("name", it.getString(1) ?: "")
                o.put(
                    "type", when (it.getInt(2)) {
                        CallLog.Calls.INCOMING_TYPE -> "incoming"
                        CallLog.Calls.OUTGOING_TYPE -> "outgoing"
                        CallLog.Calls.MISSED_TYPE -> "missed"
                        CallLog.Calls.REJECTED_TYPE -> "rejected"
                        else -> "other"
                    }
                )
                o.put("date", it.getLong(3))
                o.put("duration", it.getLong(4))
                arr.put(o)
                n++
            }
        }
        return arr.toString()
    }
}
