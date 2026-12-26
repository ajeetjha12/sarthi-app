package com.example.sarthi_app

import android.app.Notification
import android.content.Context
import android.os.Bundle
import android.service.notification.NotificationListenerService
import android.service.notification.StatusBarNotification
import org.json.JSONArray
import org.json.JSONObject

class SarthiNotificationListener : NotificationListenerService() {

    companion object {
        private const val PREFS = "sarthi_notifs"
        private const val KEY = "items"
        private val lock = Any()
        private val WATCH = setOf(
            "com.whatsapp", "com.whatsapp.w4b", "org.telegram.messenger",
            "com.instagram.android", "com.google.android.apps.messaging",
            "com.samsung.android.messaging", "com.android.mms",
            "com.google.android.dialer", "com.android.dialer", "com.truecaller"
        )

        fun dump(ctx: Context): String = synchronized(lock) {
            ctx.getSharedPreferences(PREFS, Context.MODE_PRIVATE).getString(KEY, "[]") ?: "[]"
        }

        fun store(ctx: Context, items: List<JSONObject>) {
            synchronized(lock) {
                val prefs = ctx.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
                val arr = try {
                    JSONArray(prefs.getString(KEY, "[]"))
                } catch (e: Exception) {
                    JSONArray()
                }
                val keys = HashSet<String>()
                for (i in 0 until arr.length()) keys.add(arr.getJSONObject(i).optString("key"))
                for (o in items) {
                    if (keys.add(o.optString("key"))) arr.put(o)
                }
                val out = JSONArray()
                val start = maxOf(0, arr.length() - 400)
                for (i in start until arr.length()) out.put(arr.get(i))
                prefs.edit().putString(KEY, out.toString()).apply()
            }
        }
    }

    override fun onNotificationPosted(sbn: StatusBarNotification) {
        try {
            val pkg = sbn.packageName ?: return
            if (pkg !in WATCH) return
            val n = sbn.notification ?: return
            if ((n.flags and Notification.FLAG_GROUP_SUMMARY) != 0) return
            val ex = n.extras ?: return
            val title = ex.getCharSequence(Notification.EXTRA_TITLE)?.toString() ?: ""
            val convo = ex.getCharSequence(Notification.EXTRA_CONVERSATION_TITLE)?.toString()
            val chat = if (!convo.isNullOrBlank()) convo else title
            val items = ArrayList<JSONObject>()

            @Suppress("DEPRECATION")
            val msgs = ex.getParcelableArray(Notification.EXTRA_MESSAGES)
            if (msgs != null && msgs.isNotEmpty()) {
                for (m in msgs) {
                    val b = m as? Bundle ?: continue
                    val text = b.getCharSequence("text")?.toString() ?: continue
                    val sender = b.getCharSequence("sender")?.toString() ?: title
                    val time = b.getLong("time", sbn.postTime)
                    items.add(item(pkg, chat, sender, text, time))
                }
            } else {
                val text = (ex.getCharSequence(Notification.EXTRA_BIG_TEXT)
                    ?: ex.getCharSequence(Notification.EXTRA_TEXT))?.toString() ?: return
                if (text.contains("new messages") && title.isBlank()) return
                items.add(item(pkg, chat, title, text, sbn.postTime))
            }
            if (items.isNotEmpty()) store(applicationContext, items)
        } catch (e: Exception) {
        }
    }

    private fun item(pkg: String, chat: String, sender: String, text: String, time: Long): JSONObject {
        val o = JSONObject()
        o.put("key", pkg + "|" + chat + "|" + sender + "|" + time + "|" + text.hashCode())
        o.put("package", pkg)
        o.put("chat", chat)
        o.put("sender", sender)
        o.put("text", text)
        o.put("time", time)
        return o
    }
}
