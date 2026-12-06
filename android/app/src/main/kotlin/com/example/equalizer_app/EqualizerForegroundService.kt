package com.example.equalizer_app

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.pm.ServiceInfo
import android.os.Build
import android.os.IBinder
import android.util.Log

/**
 * Uygulama arka plandayken veya ekran kilitliyken ses efektlerinin kesilmemesi
 * için çalışan ön plan servisi (foreground service) — SPEC §4 Senaryo 8, K7.
 */
class EqualizerForegroundService : Service() {

    override fun onCreate() {
        super.onCreate()
        createChannelIfNeeded(this)
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        if (intent?.action == ACTION_STOP) {
            stopSelfCleanly()
            return START_NOT_STICKY
        }

        val profileName = intent?.getStringExtra(EXTRA_PROFILE_NAME)
            ?: AudioEngine.currentState.profileName
        val notification = buildNotification(this, profileName)

        try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                startForeground(
                    NOTIFICATION_ID,
                    notification,
                    ServiceInfo.FOREGROUND_SERVICE_TYPE_MEDIA_PLAYBACK,
                )
            } else {
                startForeground(NOTIFICATION_ID, notification)
            }
            AudioEngine.isServiceRunning = true
            // Arka plandayken cihaz bağlantı değişimlerini de dinle (K3)
            AudioDeviceMonitor.start(this)
        } catch (t: Throwable) {
            Log.e(TAG, "Ön plan servisi başlatılamadı: ${t.message}")
            AudioEngine.isServiceRunning = false
            stopSelf()
            return START_NOT_STICKY
        }

        return START_STICKY
    }

    override fun onDestroy() {
        AudioEngine.isServiceRunning = false
        super.onDestroy()
    }

    override fun onBind(intent: Intent?): IBinder? = null

    private fun stopSelfCleanly() {
        AudioEngine.isServiceRunning = false
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
            stopForeground(STOP_FOREGROUND_REMOVE)
        } else {
            @Suppress("DEPRECATION")
            stopForeground(true)
        }
        stopSelf()
    }

    companion object {
        private const val TAG = "EqForegroundService"
        private const val CHANNEL_ID = "equalizer_active_channel"
        private const val NOTIFICATION_ID = 1001
        private const val ACTION_START = "com.example.equalizer_app.START_EQ_SERVICE"
        private const val ACTION_STOP = "com.example.equalizer_app.STOP_EQ_SERVICE"
        private const val EXTRA_PROFILE_NAME = "profileName"

        fun sync(context: Context, shouldRun: Boolean, profileName: String): Boolean {
            return if (shouldRun) {
                startOrUpdate(context, profileName)
            } else {
                stop(context)
                false
            }
        }

        fun startOrUpdate(context: Context, profileName: String): Boolean {
            if (AudioEngine.isServiceRunning) {
                updateNotification(context, profileName)
                return true
            }
            val intent = Intent(context, EqualizerForegroundService::class.java).apply {
                action = ACTION_START
                putExtra(EXTRA_PROFILE_NAME, profileName)
            }
            return try {
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                    context.startForegroundService(intent)
                } else {
                    context.startService(intent)
                }
                AudioEngine.isServiceRunning = true
                true
            } catch (t: Throwable) {
                Log.w(TAG, "Servis başlatma isteği reddedildi: ${t.message}")
                AudioEngine.isServiceRunning = false
                false
            }
        }

        fun updateNotification(
            context: Context,
            profileName: String = AudioEngine.currentState.profileName,
        ) {
            if (!AudioEngine.isServiceRunning) return
            val nm = context.getSystemService(Context.NOTIFICATION_SERVICE) as? NotificationManager
                ?: return
            runCatching {
                createChannelIfNeeded(context)
                nm.notify(NOTIFICATION_ID, buildNotification(context, profileName))
            }
        }

        fun stop(context: Context) {
            if (!AudioEngine.isServiceRunning) return
            AudioEngine.isServiceRunning = false
            runCatching {
                context.stopService(Intent(context, EqualizerForegroundService::class.java))
            }
        }

        private fun createChannelIfNeeded(context: Context) {
            if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return
            val nm = context.getSystemService(Context.NOTIFICATION_SERVICE) as? NotificationManager
                ?: return
            if (nm.getNotificationChannel(CHANNEL_ID) != null) return
            val channel = NotificationChannel(
                CHANNEL_ID,
                "Ekolayzer Servisi",
                NotificationManager.IMPORTANCE_LOW,
            ).apply {
                description = "Ekolayzer arka planda etkin olduğunda gösterilir."
                setShowBadge(false)
            }
            nm.createNotificationChannel(channel)
        }

        private fun buildNotification(context: Context, profileName: String): Notification {
            val openIntent = Intent(context, MainActivity::class.java).apply {
                flags = Intent.FLAG_ACTIVITY_SINGLE_TOP or Intent.FLAG_ACTIVITY_CLEAR_TOP
            }
            val pendingFlags = PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            val pendingIntent = PendingIntent.getActivity(context, 0, openIntent, pendingFlags)

            val builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                Notification.Builder(context, CHANNEL_ID)
            } else {
                @Suppress("DEPRECATION")
                Notification.Builder(context)
            }

            return builder
                .setContentTitle("Ekolayzer etkin")
                .setContentText("Aktif profil: $profileName")
                .setSmallIcon(R.drawable.ic_eq_notification)
                .setOngoing(true)
                .setOnlyAlertOnce(true)
                .setContentIntent(pendingIntent)
                .build()
        }
    }
}
