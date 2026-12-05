package com.example.kasir_platform;

import android.app.Notification;
import android.app.NotificationChannel;
import android.app.NotificationManager;
import android.app.PendingIntent;
import android.app.Service;
import android.content.Context;
import android.content.Intent;
import android.content.pm.ServiceInfo;
import android.os.Build;
import android.os.IBinder;
import android.os.PowerManager;
import android.os.ResultReceiver;

import java.util.Map;

/**
 * Keeps the existing Flutter host process eligible for ongoing LAN work.
 * It owns no database or credentials and never restarts a host after process death.
 * A private activation token prevents a retired engine from stopping a newer host.
 */
public final class LanHostService extends Service {
    private static final String CHANNEL = "skybee-lan-host";
    private static String requestedToken;
    private static LanHostService active;
    private String token;
    private PowerManager.WakeLock cpu;
    private boolean foreground;

    // These entrypoints run on the platform channel's main thread, like Service callbacks.
    static void start(Context context, String owner, String title, String text, ResultReceiver reply) {
        if (owner == null || !owner.matches("[a-f0-9-]{36}") ||
                title == null || title.trim().isEmpty() || title.length() > 120 ||
                text == null || text.trim().isEmpty() || text.length() > 240) {
            throw new IllegalArgumentException("Invalid LAN service activation");
        }
        if (requestedToken != null && !requestedToken.equals(owner)) {
            throw new IllegalStateException("LAN service already owned");
        }
        requestedToken = owner;
        Intent intent = new Intent(context, LanHostService.class)
                .putExtra("owner", owner).putExtra("title", title)
                .putExtra("text", text).putExtra("reply", reply);
        try {
            if (Build.VERSION.SDK_INT >= 26) context.startForegroundService(intent);
            else context.startService(intent);
        } catch (RuntimeException error) {
            if (owner.equals(requestedToken)) requestedToken = null;
            throw error;
        }
    }

    static void stop(String owner) {
        if (owner == null || !owner.equals(requestedToken)) return;
        requestedToken = null;
        if (active != null && owner.equals(active.token)) {
            active.releaseCpu();
            active.stopForeground(STOP_FOREGROUND_REMOVE);
            active.foreground = false;
            active.token = null;
            active.stopSelf();
        }
    }

    static Map<String, Object> status() {
        return Map.of(
                "active", active != null && active.foreground,
                "wakeLockHeld", active != null && active.cpu != null && active.cpu.isHeld(),
                "notificationId", active == null ? 0 : active.notificationId());
    }

    private int notificationId() {
        return getPackageName().endsWith(".integration") ? 1777550055 : 41755;
    }

    @Override public void onCreate() {
        super.onCreate();
        active = this;
    }

    @SuppressWarnings("deprecation")
    @Override public int onStartCommand(Intent intent, int flags, int startId) {
        ResultReceiver reply = intent == null ? null : intent.getParcelableExtra("reply");
        String owner = intent == null ? null : intent.getStringExtra("owner");
        if (owner == null || !owner.equals(requestedToken)) {
            if (reply != null) reply.send(0, null);
            if (requestedToken == null) stopSelf(startId);
            return START_NOT_STICKY;
        }
        try {
            String title = intent.getStringExtra("title");
            String text = intent.getStringExtra("text");
            NotificationManager notifications = getSystemService(NotificationManager.class);
            if (Build.VERSION.SDK_INT >= 26) {
                NotificationChannel channel = new NotificationChannel(
                        CHANNEL, title, NotificationManager.IMPORTANCE_LOW);
                channel.setLockscreenVisibility(Notification.VISIBILITY_PRIVATE);
                notifications.createNotificationChannel(channel);
            }
            Notification.Builder builder = Build.VERSION.SDK_INT >= 26
                    ? new Notification.Builder(this, CHANNEL) : new Notification.Builder(this);
            builder.setSmallIcon(android.R.drawable.stat_notify_sync)
                    .setContentTitle(title).setContentText(text)
                    .setCategory(Notification.CATEGORY_SERVICE)
                    .setVisibility(Notification.VISIBILITY_PRIVATE)
                    .setOngoing(true).setOnlyAlertOnce(true).setShowWhen(false);
            Intent launch = getPackageManager().getLaunchIntentForPackage(getPackageName());
            if (launch != null) {
                builder.setContentIntent(PendingIntent.getActivity(this, 41755, launch,
                        PendingIntent.FLAG_UPDATE_CURRENT | PendingIntent.FLAG_IMMUTABLE));
            }
            if (Build.VERSION.SDK_INT >= 31) {
                builder.setForegroundServiceBehavior(Notification.FOREGROUND_SERVICE_IMMEDIATE);
            }
            token = owner;
            if (Build.VERSION.SDK_INT >= 29) {
                startForeground(notificationId(), builder.build(),
                        ServiceInfo.FOREGROUND_SERVICE_TYPE_CONNECTED_DEVICE);
            } else {
                startForeground(notificationId(), builder.build());
            }
            foreground = true;
            PowerManager power = getSystemService(PowerManager.class);
            if (cpu == null) {
                cpu = power.newWakeLock(PowerManager.PARTIAL_WAKE_LOCK, "kasir:lan-host");
                cpu.setReferenceCounted(false);
            }
            // The owner explicitly enables this continuous host. stop/onDestroy
            // release the lock, and Android releases it when the process dies.
            if (!cpu.isHeld()) cpu.acquire();
            if (reply != null) reply.send(1, null);
        } catch (RuntimeException error) {
            stop(owner);
            if (reply != null) reply.send(0, null);
        }
        return START_NOT_STICKY;
    }

    private void releaseCpu() {
        if (cpu != null && cpu.isHeld()) cpu.release();
        cpu = null;
    }

    @Override public void onDestroy() {
        releaseCpu();
        stopForeground(STOP_FOREGROUND_REMOVE);
        foreground = false;
        if (token != null && token.equals(requestedToken)) requestedToken = null;
        if (active == this) active = null;
        super.onDestroy();
    }

    @Override public IBinder onBind(Intent intent) {
        return null;
    }
}
