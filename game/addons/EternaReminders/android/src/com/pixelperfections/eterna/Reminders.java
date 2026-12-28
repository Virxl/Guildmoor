package com.pixelperfections.eterna;

import android.Manifest;
import android.app.Activity;
import android.app.AlarmManager;
import android.app.NotificationManager;
import android.app.PendingIntent;
import android.content.Context;
import android.content.Intent;
import android.content.SharedPreferences;
import android.content.pm.PackageManager;
import android.os.Build;
import android.provider.Settings;
import java.util.Collections;
import java.util.Set;
import org.godotengine.godot.Godot;
import org.godotengine.godot.plugin.GodotPlugin;
import org.godotengine.godot.plugin.SignalInfo;
import org.godotengine.godot.plugin.UsedByGodot;

/** Messages the phone shows later, also when the game is closed. What they say and when is decided in play/reminders.gd. Nothing leaves the phone. */
public class Reminders extends GodotPlugin {
    static final String NOTES = "eterna_reminders";
    static final int MOST = 4;
    private static final int ASKED = 7304;

    public Reminders(Godot godot) { super(godot); }

    @Override public String getPluginName() { return "EternaReminders"; }
    @Override public Set<SignalInfo> getPluginSignals() { return Collections.singleton(new SignalInfo("answered", Boolean.class)); }

    static SharedPreferences notes(Context c) { return c.getSharedPreferences(NOTES, Context.MODE_PRIVATE); }
    private Context app() { return getActivity().getApplicationContext(); }

    /** Whether the phone lets the game show messages. */
    @UsedByGodot public boolean allowed() {
        return ((NotificationManager) app().getSystemService(Context.NOTIFICATION_SERVICE)).areNotificationsEnabled();
    }

    /** The phone's own question. Once it no longer appears, the phone's page for this app opens instead. */
    @UsedByGodot public void ask() {
        final Activity a = getActivity();
        if (a == null || allowed()) { emitSignal("answered", a != null); return; }
        final boolean page = Build.VERSION.SDK_INT < 33 || notes(a).getBoolean("refused", false)
                || a.checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) == PackageManager.PERMISSION_GRANTED;
        a.runOnUiThread(new Runnable() {
            @Override public void run() {
                if (!page) { a.requestPermissions(new String[] {Manifest.permission.POST_NOTIFICATIONS}, ASKED); return; }
                Intent i = new Intent(Build.VERSION.SDK_INT >= 26 ? Settings.ACTION_APP_NOTIFICATION_SETTINGS : Settings.ACTION_APPLICATION_DETAILS_SETTINGS);
                if (Build.VERSION.SDK_INT >= 26) i.putExtra(Settings.EXTRA_APP_PACKAGE, a.getPackageName());
                else i.setData(android.net.Uri.fromParts("package", a.getPackageName(), null));
                try { a.startActivity(i); } catch (RuntimeException e) { emitSignal("answered", false); }
            }
        });
    }

    @Override public void onMainRequestPermissionsResult(int code, String[] what, int[] got) {
        if (code != ASKED) return;
        boolean yes = got.length > 0 && got[0] == PackageManager.PERMISSION_GRANTED;
        Activity a = getActivity();
        if (a != null && Build.VERSION.SDK_INT >= 33)
            notes(a).edit().putBoolean("refused", !yes && got.length > 0 && !a.shouldShowRequestPermissionRationale(Manifest.permission.POST_NOTIFICATIONS)).apply();
        emitSignal("answered", yes);
    }

    private PendingIntent later(int id, Intent i) {
        return PendingIntent.getBroadcast(app(), id, i, PendingIntent.FLAG_UPDATE_CURRENT | PendingIntent.FLAG_IMMUTABLE);
    }

    /** Shows this in so many seconds. The phone may wait a little longer to save power. */
    @UsedByGodot public void plan(int id, int seconds, String title, String text) {
        if (id < 1 || id > MOST || seconds < 1) return;
        Intent i = new Intent(app(), ReminderReceiver.class).putExtra("id", id).putExtra("title", title).putExtra("text", text);
        ((AlarmManager) app().getSystemService(Context.ALARM_SERVICE)).setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, System.currentTimeMillis() + seconds * 1000L, later(id, i));
    }

    /** Forgets what is planned and takes away what is shown. */
    @UsedByGodot public void clear() {
        AlarmManager m = (AlarmManager) app().getSystemService(Context.ALARM_SERVICE);
        for (int id = 1; id <= MOST; id++) m.cancel(later(id, new Intent(app(), ReminderReceiver.class)));
        ((NotificationManager) app().getSystemService(Context.NOTIFICATION_SERVICE)).cancelAll();
    }

    /** When the last one was shown, in seconds since 1970. 0 if none ever was. */
    @UsedByGodot public int last() { return (int) (notes(app()).getLong("last", 0L) / 1000L); }
}
