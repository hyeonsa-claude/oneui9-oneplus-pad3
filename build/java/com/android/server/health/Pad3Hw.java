package com.android.server.health;

import android.app.ActivityThread;
import android.app.AlarmManager;
import android.content.ContentResolver;
import android.content.Context;
import android.database.ContentObserver;
import android.os.Handler;
import android.os.Looper;
import android.provider.Settings;
import android.util.Slog;
import com.android.server.LocalServices;
import com.android.server.display.color.DisplayTransformManager;
import java.io.FileOutputStream;

/** Samsung settings that normally drive Samsung hardware nodes, redirected to what the Pad 3 has. */
public final class Pad3Hw {
    static final String TAG = "Pad3Hw";
    static final String CHG = "/sys/class/oplus_chg/battery/mmi_charging_enable";
    static final int NIGHT = 101, ACCESS = 102, LENS = 103, WHITE = 104;
    static float[] sWhite;
    static final int[] HUE = {240, 210, 180, 150, 120, 90, 60, 30, 0, 330, 300, 270};
    static int sLimit = 100, sLevel = -1, sCharge = 1;

    static boolean put(String path, String v) {
        try (FileOutputStream f = new FileOutputStream(path)) {
            f.write(v.getBytes());
            return true;
        } catch (Exception e) {
            Slog.e(TAG, "cannot write " + path + ": " + e);
            return false;
        }
    }

    /** Unrounded battery level in 1/100 percent; Samsung reads it from a node of its own fuel gauge. */
    public static int rawSoc() {
        try (java.io.BufferedReader r = new java.io.BufferedReader(new java.io.FileReader("/sys/class/oplus_chg/battery/chip_soc"))) {
            return Integer.parseInt(r.readLine().trim()) * 100;
        } catch (Exception e) { return -1; }
    }

    /** Nodes of Samsung's own charger and gauge drivers; the charge limit node is handled by batteryNode. */
    public static boolean absent(String p) {
        return p != null && !p.endsWith("/batt_full_capacity") && (p.startsWith("/sys/class/power_supply/") || p.contains("sys/class/sec/")) && !new java.io.File(p).exists();
    }

    /** Null: read the node as usual. The charge cycle count has another name here; the rest of the missing nodes read as empty. */
    public static String batteryRead(String p) {
        if (!absent(p)) return null;
        if (p.endsWith("/battery/battery_cycle")) {
            try { return Long.toString(number("/sys/class/power_supply/battery/cycle_count")); } catch (Exception e) { return ""; }
        }
        return "";
    }

    /** The tablet has no GPS, and an app that insists on it gets an error. Such apps get the combined location instead; not the system and Google's services, which build that location themselves. */
    public static boolean gps(String provider) {
        if (!"gps".equals(provider)) return false;
        int uid = android.os.Binder.getCallingUid();
        if (uid % 100000 < 10000) return false;
        long id = android.os.Binder.clearCallingIdentity();
        try {
            Context c = ActivityThread.currentActivityThread().getSystemContext();  // ContextImpl itself is not accessible
            String n = c.getPackageManager().getNameForUid(uid);
            return n != null && !n.startsWith("com.google.uid.shared") && !n.startsWith("com.google.android.gms");
        } catch (Throwable e) {
            return false;
        } finally {
            android.os.Binder.restoreCallingIdentity(id);
        }
    }

    static void matrix(int level, float[] m) {
        DisplayTransformManager d = LocalServices.getService(DisplayTransformManager.class);
        if (d == null) { Slog.w(TAG, "no DisplayTransformManager"); return; }
        d.setColorMatrix(level, m);
    }

    static float[] gain(float r, float g, float b) {
        return new float[] {r, 0, 0, 0, 0, g, 0, 0, 0, 0, b, 0, 0, 0, 0, 1};
    }

    static float clamp(double v) { return (float) Math.max(0, Math.min(1, v)); }

    /** Eye comfort shield. index 0-10 is the manual strength, above that the given colour temperature applies. */
    public static void night(boolean on, int index, int cct) {
        try {
            if (!on) { matrix(NIGHT, null); Slog.i(TAG, "eye comfort off"); return; }
            int base = index >= 204 ? index - 204 : index >= 102 ? index - 102 : index;
            int t = base >= 0 && base <= 10 ? 6100 - 330 * base : cct;
            t = Math.max(2600, Math.min(6500, t));
            double q = (double) t * t;
            matrix(NIGHT, gain(1f, clamp(-0.00000000962353339 * q + 0.000153045476 * t + 0.390782778),
                    clamp(-0.0000000189359041 * q + 0.000302412211 * t - 0.198650895)));
            Slog.i(TAG, "eye comfort index " + index + " -> " + t + " K");
        } catch (Throwable e) { Slog.e(TAG, "night", e); }
    }

    /** Returns true when the write to a Samsung display node was handled here. */
    public static boolean display(String path, String v) {
        try {
            if (path == null || !path.startsWith("/sys/class/mdnie/mdnie/")) return false;
            String node = path.substring(23);
            String[] a = v.trim().split(" +");
            int mode = Integer.parseInt(a[0]);
            if (node.equals("accessibility")) {
                Slog.i(TAG, "accessibility " + v);
                matrix(ACCESS, access(mode, a));
                return true;
            }
            if (node.equals("mode")) {
                // 4 = vivid: the panel's own wide colours; 0 = natural: colours managed to sRGB / P3, without the white balance sliders
                boolean vivid = mode == 4;
                DisplayTransformManager.applySaturation(1f);
                DisplayTransformManager.setDisplayColor(vivid ? 1 : 0, 0);
                matrix(WHITE, vivid ? sWhite : null);
                Slog.i(TAG, "screen mode " + mode + (vivid ? " vivid" : " natural"));
                return true;
            }
            if (node.equals("whiteRGB")) {   // offsets from 255 per colour, 0 or below
                int g = Integer.parseInt(a[1]), b = Integer.parseInt(a[2]);
                sWhite = mode == 0 && g == 0 && b == 0 ? null : gain(clamp(1 + mode / 255f), clamp(1 + g / 255f), clamp(1 + b / 255f));
                matrix(WHITE, sWhite);
                Slog.i(TAG, "white balance " + v);
                return true;
            }
            if (node.equals("color_lens")) {
                Slog.i(TAG, "color lens " + v);
                if (mode == 0) { matrix(LENS, null); return true; }
                int h = HUE[Integer.parseInt(a[1])];
                float s = 0.10f + 0.045f * Integer.parseInt(a[2]);
                matrix(LENS, gain(1 - s * (1 - hue(h, 5)), 1 - s * (1 - hue(h, 3)), 1 - s * (1 - hue(h, 1))));
                return true;
            }
        } catch (Throwable e) { Slog.e(TAG, "display " + path + " " + v, e); }
        return false;
    }

    // fully saturated hue, n = 5/3/1 for r/g/b
    static float hue(int h, int n) {
        float k = (n + h / 60f) % 6;
        return 1 - Math.max(0, Math.min(Math.min(k, 4 - k), 1));
    }

    static float[] access(int mode, String[] a) {
        float[] gray = {.2126f, .2126f, .2126f, 0, .7152f, .7152f, .7152f, 0, .0722f, .0722f, .0722f, 0, 0, 0, 0, 1};
        float[] neg = {.402f, -.598f, -.599f, 0, -1.174f, -.174f, -1.175f, 0, -.228f, -.228f, .772f, 0, 1, 1, 1, 1};
        switch (mode) {
            case 1: return neg;
            case 2: {
                if (a.length < 10) return null;
                float[] m = new float[16];
                m[15] = 1;
                for (int i = 0; i < 9; i++) m[(i / 3) * 4 + i % 3] = ((Integer.parseInt(a[i + 1]) >> 8) & 255) / 255f;
                if (m[0] < .3f || m[5] < .3f || m[10] < .3f) { Slog.w(TAG, "unexpected colour table"); return null; }
                return m;
            }
            case 3: return gain(0, 0, 0);
            case 4: return gray;
            case 5: {
                float[] m = gray.clone();
                for (int i = 0; i < 12; i++) if (i % 4 != 3) m[i] = -m[i];
                m[12] = m[13] = m[14] = 1;
                return m;
            }
            default: return null;
        }
    }

    public static void doubleTap(boolean on) {
        Slog.i(TAG, "double tap to wake " + on);
        put("/proc/touchpanel/double_tap_enable", on ? "1" : "0");
        watchTouch();
    }

    static boolean sWatching;

    /** "Increase touch sensitivity": Samsung sends GLOVE to its own touch HAL, the Pad 3 driver takes a level (0 = default, 5 = lightest touch). */
    static synchronized void watchTouch() {
        if (sWatching) return;
        try {
            Context c = ActivityThread.currentActivityThread().getSystemContext();
            final ContentResolver r = c.getContentResolver();
            ContentObserver o = new ContentObserver(new Handler(Looper.getMainLooper())) {
                @Override public void onChange(boolean self) { touch(r); }
            };
            r.registerContentObserver(Settings.System.getUriFor("auto_adjust_touch"), false, o, -1);
            r.registerContentObserver(Settings.Global.getUriFor("enhanced_processing"), false, new ContentObserver(new Handler(Looper.getMainLooper())) {
                @Override public void onChange(boolean self) { speed(r); }
            }, -1);
            speed(r);
            sWatching = true;
            Pad3Pen.start(c);
            Pad3Rate.start(c);
            clock(c);
            touch(r);
        } catch (Throwable e) { Slog.e(TAG, "touch watcher", e); }
    }

    static long number(String path) throws Exception {
        try (java.io.BufferedReader r = new java.io.BufferedReader(new java.io.FileReader(path))) { return Long.parseLong(r.readLine().trim()); }
    }

    /** The hardware clock only counts since it was powered. Its offset to real time is kept on the persist partition; without
        it a fresh system without internet starts weeks behind and secure connections fail. */
    static void clock(Context c) {
        try {
            byte[] b = java.nio.file.Files.readAllBytes(java.nio.file.Paths.get("/mnt/vendor/persist/time/ats_1"));
            if (b.length != 8) return;
            long real = java.nio.ByteBuffer.wrap(b).order(java.nio.ByteOrder.LITTLE_ENDIAN).getLong() + number("/sys/class/rtc/rtc0/since_epoch") * 1000;
            long now = System.currentTimeMillis();
            Slog.i(TAG, "clock is off by " + (real - now) / 1000 + " s");
            AlarmManager m = c.getSystemService(AlarmManager.class);
            // only ever forward and only when plausible: network time stays in charge
            if (real - now > 60000 && real < now + 5L * 365 * 86400000) m.setTime(real);
            String z = android.os.SystemProperties.get("persist.sys.timezone", "");
            if (z.isEmpty() || z.equals("GMT")) m.setTimeZone("Asia/Seoul");
        } catch (Throwable e) { Slog.e(TAG, "clock", e); }
    }

    /** Device care "processing speed": 0 optimised = the tablet's normal behaviour, 1 high and 2 maximum keep CPU and GPU from idling at their
     *  slowest steps. Upper limits and heat control are never touched. */
    static void speed(ContentResolver r) {
        try {
            int m = Settings.Global.getInt(r, "enhanced_processing", 0);
            put("/sys/devices/system/cpu/cpufreq/policy0/scaling_min_freq", m == 2 ? "1785600" : m == 1 ? "1152000" : "556800");
            put("/sys/devices/system/cpu/cpufreq/policy6/scaling_min_freq", m == 2 ? "2438400" : m == 1 ? "1401600" : "1017600");
            put("/sys/class/kgsl/kgsl-3d0/min_pwrlevel", m == 2 ? "7" : m == 1 ? "10" : "12");
            Slog.i(TAG, "processing speed " + m);
        } catch (Throwable e) { Slog.e(TAG, "speed", e); }
    }

    static void touch(ContentResolver r) {
        try {
            boolean on = Settings.System.getIntForUser(r, "auto_adjust_touch", 0, -2) == 1;
            Slog.i(TAG, "touch sensitivity " + on);
            put("/proc/touchpanel/sensitive_level", on ? "3" : "0");
        } catch (Throwable e) { Slog.e(TAG, "touch", e); }
    }

    /** Battery protection: BatteryService writes e.g. "80 OPTION" or "100" here. */
    public static boolean batteryNode(String path, String v) {
        if (!"/sys/class/power_supply/battery/batt_full_capacity".equals(path)) return false;
        try {
            synchronized (Pad3Hw.class) { sLimit = Integer.parseInt(v.trim().split(" ")[0]); }
            Slog.i(TAG, "charge limit " + v);
            level(sLevel);
        } catch (Throwable e) { Slog.e(TAG, "limit " + v, e); }
        return true;
    }

    public static synchronized void level(int level) {
        sLevel = level;
        if (level < 0) return;
        int want = sLimit >= 100 ? 1 : level >= sLimit ? 0 : level <= sLimit - 2 ? 1 : sCharge;
        if (want != sCharge && put(CHG, want == 1 ? "1" : "0")) {
            Slog.i(TAG, "level " + level + " limit " + sLimit + " charging " + want);
            sCharge = want;
        }
    }

    /** Samsung key attestation needs a secure-hardware part this tablet lacks, and one call aborts all of keystore2.
     *  Answer "not supported" instead; callers handle that, but not a missing service. */
    static final class NoAttest extends android.os.Binder {
        NoAttest(String d) { attachInterface(null, d); }
        @Override protected boolean onTransact(int code, android.os.Parcel data, android.os.Parcel reply, int flags) throws android.os.RemoteException {
            if (code < 1 || code > 0xffffff) return super.onTransact(code, data, reply, flags);
            if (reply != null) reply.writeException(new android.os.ServiceSpecificException(-100, "not supported on this tablet"));
            return true;
        }
    }
    public static void noAttest() {
        try {
            android.os.ServiceManager.addService("android.security.samsungattestation", new NoAttest("android.security.samsungattestation.ISamsungAttestation"));
            android.os.ServiceManager.addService("android.security.securekeygeneration", new NoAttest("android.security.securekeygeneration.ISecureKeyGeneration"));
            Slog.i(TAG, "attestation answers: not supported");
        } catch (Throwable t) { Slog.e(TAG, "noAttest " + t); }
    }
}
