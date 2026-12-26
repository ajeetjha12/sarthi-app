package com.example.sarthi_app

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.pm.ServiceInfo
import android.os.Build
import android.os.IBinder
import android.os.PowerManager

/** Keeps Sarthi alive (mic allowed, CPU awake) while the screen is off or the app is minimised. */
class SarthiListenService : Service() {
    private var wl: PowerManager.WakeLock? = null

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        val chId = "sarthi_listen"
        val nm = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        if (Build.VERSION.SDK_INT >= 26) {
            nm.createNotificationChannel(
                NotificationChannel(chId, "Sarthi listening", NotificationManager.IMPORTANCE_LOW)
            )
        }
        val b = if (Build.VERSION.SDK_INT >= 26) Notification.Builder(this, chId) else Notification.Builder(this)
        b.setContentTitle("Sarthi is listening")
        b.setContentText("Say Sarthi to talk. Say out to stop.")
        b.setSmallIcon(android.R.drawable.ic_btn_speak_now)
        b.setOngoing(true)
        val notif = b.build()
        if (Build.VERSION.SDK_INT >= 30) {
            startForeground(1001, notif, ServiceInfo.FOREGROUND_SERVICE_TYPE_MICROPHONE)
        } else {
            startForeground(1001, notif)
        }
        if (wl == null) {
            val pm = getSystemService(Context.POWER_SERVICE) as PowerManager
            wl = pm.newWakeLock(PowerManager.PARTIAL_WAKE_LOCK, "sarthi:listen")
            wl?.acquire()
        }
        return START_STICKY
    }

    override fun onDestroy() {
        val w = wl
        if (w != null && w.isHeld) w.release()
        super.onDestroy()
    }
}
