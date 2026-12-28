package com.pixelperfections.eterna;

import android.app.Notification;
import android.app.NotificationChannel;
import android.app.NotificationManager;
import android.app.PendingIntent;
import android.content.BroadcastReceiver;
import android.content.Context;
import android.content.Intent;
import android.os.Build;

/** Its time has come: the message is shown, and a tap on it opens the game. */
public class ReminderReceiver extends BroadcastReceiver {
    private static final String CHANNEL = "reminders";

    @Override public void onReceive(Context c, Intent i) {
        String title = i.getStringExtra("title"); String text = i.getStringExtra("text");
        Intent open = c.getPackageManager().getLaunchIntentForPackage(c.getPackageName());
        if (title == null || open == null) return;
        NotificationManager m = (NotificationManager) c.getSystemService(Context.NOTIFICATION_SERVICE);
        if (!m.areNotificationsEnabled()) return;
        Notification.Builder b;
        if (Build.VERSION.SDK_INT >= 26) {
            m.createNotificationChannel(new NotificationChannel(CHANNEL, "Reminders", NotificationManager.IMPORTANCE_DEFAULT));
            b = new Notification.Builder(c, CHANNEL);
        } else b = new Notification.Builder(c);
        int icon = c.getResources().getIdentifier("eterna_reminder", "drawable", c.getPackageName());
        b.setSmallIcon(icon != 0 ? icon : c.getApplicationInfo().icon).setColor(0xFFB3202C).setContentTitle(title).setContentText(text).setAutoCancel(true)
                .setContentIntent(PendingIntent.getActivity(c, 0, open, PendingIntent.FLAG_UPDATE_CURRENT | PendingIntent.FLAG_IMMUTABLE));
        m.notify(1, b.build());        // always the same one: a new message takes the place of the old
        Reminders.notes(c).edit().putLong("last", System.currentTimeMillis()).apply();
    }
}
