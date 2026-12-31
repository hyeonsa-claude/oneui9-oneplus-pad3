package com.samsung.android.camera.core2;

import android.content.Context;
import android.content.SharedPreferences;
import android.hardware.camera2.CameraCharacteristics;
import android.hardware.camera2.CaptureRequest;
import android.hardware.camera2.CaptureResult;
import android.hardware.camera2.params.ColorSpaceTransform;
import android.hardware.camera2.params.RggbChannelVector;
import android.media.MediaRecorder;
import android.util.Log;
import android.util.Range;
import java.util.Arrays;
import java.util.List;
import java.util.WeakHashMap;

/** Samsung Camera speaks to Samsung's camera driver; the Pad 3 has Qualcomm's. Pass on the values that only Samsung's driver understands. */
public final class Pad3Cam {
    private static final String TAG = "Pad3Cam";
    private static final boolean DEBUG = false;

    private static final int AWB_KELVIN = 101;   // Samsung's own white balance mode "colour temperature"
    private static final int AUTO_SPEED = 10;

    private static volatile int sFactor = AUTO_SPEED;
    private static volatile int sPrepared;       // factor the waiting recorder was prepared with, 0 = none

    /** ISO chosen by hand, for each request being put together. */
    private static final WeakHashMap<CaptureRequest.Builder, Integer> sIso = new WeakHashMap<>();
    private static volatile double sLight;       // ISO x exposure time (ns) that automatic exposure last used
    private static int sFrames;

    /** Colour matrix that automatic white balance last used; a typical one until the first automatic frame. */
    private static volatile ColorSpaceTransform sColour = new ColorSpaceTransform(new int[] {
            215, 128, -47, 128, -40, 128, -18, 128, 168, 128, -22, 128, 7, 128, -105, 128, 226, 128});

    /** The rear camera's own calibration (android.sensor.colorTransform1/2 and calibrationTransform1, daylight and lamp light). */
    private static final float[] DAY = {195, -92, -30, -124, 240, 5, 5, -18, 94}, LAMP = {311, -215, -55, -137, 279, -1, 8, -18, 163}, UNIT = {123, 128, 127};

    /** Red, green and blue gain that make light of this colour temperature look white. */
    static RggbChannelVector gains(double k) {
        k = Math.max(2000, Math.min(k, 12000));
        double x = k < 4000 ? -0.2661239e9 / (k * k * k) - 0.2343589e6 / (k * k) + 0.8776956e3 / k + 0.179910
                : -3.0258469e9 / (k * k * k) + 2.1070379e6 / (k * k) + 0.2226347e3 / k + 0.240390;
        double y = k < 2222 ? -1.1063814 * x * x * x - 1.34811020 * x * x + 2.18555832 * x - 0.20219683
                : k < 4000 ? -0.9549476 * x * x * x - 1.37418593 * x * x + 2.09137015 * x - 0.16748867
                : 3.0817580 * x * x * x - 5.87338670 * x * x + 3.75112997 * x - 0.37001483;
        double[] white = {x / y, 1, (1 - x - y) / y}, n = new double[3];
        double w = Math.max(0, Math.min(1, (1 / k - 1 / 6504.0) / (1 / 2856.0 - 1 / 6504.0)));
        for (int r = 0; r < 3; r++) {
            for (int c = 0; c < 3; c++) n[r] += (DAY[3 * r + c] * (1 - w) + LAMP[3 * r + c] * w) * white[c];
            n[r] *= UNIT[r];
        }
        double top = Math.max(n[0], Math.max(n[1], n[2]));   // no gain below 1
        return new RggbChannelVector((float) (top / n[0]), (float) (top / n[1]), (float) (top / n[1]), (float) (top / n[2]));
    }

    /** Every preview frame: remember what automatic exposure found. */
    public static void frame(CaptureResult r) {
        Integer iso = r.get(CaptureResult.SENSOR_SENSITIVITY), boost = r.get(CaptureResult.CONTROL_POST_RAW_SENSITIVITY_BOOST), ae = r.get(CaptureResult.CONTROL_AE_MODE);
        Long t = r.get(CaptureResult.SENSOR_EXPOSURE_TIME);
        Integer awb = r.get(CaptureResult.CONTROL_AWB_MODE);
        if (awb != null && awb != 0) {
            ColorSpaceTransform m = r.get(CaptureResult.COLOR_CORRECTION_TRANSFORM);
            if (m != null) sColour = m;
        }
        if (iso != null && t != null && (ae == null || ae != 0)) sLight = (double) iso * t * (boost == null ? 100 : boost) / 100;
        if (DEBUG && ++sFrames % 30 == 0) Log.i(TAG, "frame awb " + awb + " ISO " + iso + " boost " + boost + " time " + t + " ae " + ae + " gains " + r.get(CaptureResult.COLOR_CORRECTION_GAINS) + " matrix " + r.get(CaptureResult.COLOR_CORRECTION_TRANSFORM));
    }

    /**
     * OnePlus' exposure program takes either everything or nothing by hand. The preview stays automatic; a still picture with a
     * chosen ISO gets that ISO and the exposure time that gives the same brightness (up to a quarter of a second).
     */
    public static CaptureRequest build(CaptureRequest.Builder b) {
        Integer iso;
        synchronized (sIso) { iso = sIso.get(b); }
        Integer intent = b.get(CaptureRequest.CONTROL_CAPTURE_INTENT);
        if (iso == null || sLight <= 0 || intent == null || intent != 2) return b.build();
        Integer ae = b.get(CaptureRequest.CONTROL_AE_MODE), sens = b.get(CaptureRequest.SENSOR_SENSITIVITY), boost = b.get(CaptureRequest.CONTROL_POST_RAW_SENSITIVITY_BOOST);
        Long time = b.get(CaptureRequest.SENSOR_EXPOSURE_TIME);
        Boolean zsl = b.get(CaptureRequest.CONTROL_ENABLE_ZSL);
        int s = Math.max(100, Math.min(iso, 1600));
        long t = (long) Math.max(20833, Math.min(sLight / iso, 250000000.0));
        try {
            b.set(CaptureRequest.CONTROL_AE_MODE, 0);
            b.set(CaptureRequest.SENSOR_SENSITIVITY, s);
            b.set(CaptureRequest.CONTROL_POST_RAW_SENSITIVITY_BOOST, Math.max(100, iso * 100 / s));
            b.set(CaptureRequest.SENSOR_EXPOSURE_TIME, t);
            b.set(CaptureRequest.CONTROL_ENABLE_ZSL, false);
            Log.i(TAG, "picture with ISO " + iso + " time " + t);
            return b.build();
        } finally {
            b.set(CaptureRequest.CONTROL_AE_MODE, ae);
            b.set(CaptureRequest.SENSOR_SENSITIVITY, sens);
            b.set(CaptureRequest.CONTROL_POST_RAW_SENSITIVITY_BOOST, boost);
            b.set(CaptureRequest.SENSOR_EXPOSURE_TIME, time);
            b.set(CaptureRequest.CONTROL_ENABLE_ZSL, zsl);
        }
    }

    /** Called for every value written into a camera request. True: handled here, do not send the original. */
    public static boolean set(CaptureRequest.Builder b, CaptureRequest.Key<?> key, Object value) {
        try {
            String n = key.getName();
            if ("android.sensor.sensitivity".equals(n)) {
                int iso = value instanceof Integer ? (Integer) value : 0;
                synchronized (sIso) {
                    if (iso > 0) sIso.put(b, iso); else sIso.remove(b);
                }
            } else if ("android.control.awbMode".equals(n)) {
                if (value instanceof Integer && (Integer) value == AWB_KELVIN) {
                    b.set(CaptureRequest.CONTROL_AWB_MODE, 0);
                    b.set(CaptureRequest.COLOR_CORRECTION_MODE, 0);
                    b.set(CaptureRequest.COLOR_CORRECTION_TRANSFORM, sColour);
                    return true;
                }
                b.set(CaptureRequest.COLOR_CORRECTION_MODE, 1);
            } else if ("samsung.android.control.colorTemperature".equals(n)) {
                if (value instanceof Integer && (Integer) value > 0) b.set(CaptureRequest.COLOR_CORRECTION_GAINS, gains((Integer) value));
                return true;
            }
        } catch (RuntimeException e) {
            Log.w(TAG, "set " + e);
        }
        return false;
    }

    /** Frame rates for filters: the widest range up to 30 a second that this camera has. Samsung's list has two entries. */
    public static List<Range<Integer>> rates(CameraCharacteristics c) {
        Range<Integer> best = null;
        Range<Integer>[] all = c == null ? null : c.get(CameraCharacteristics.CONTROL_AE_AVAILABLE_TARGET_FPS_RANGES);
        if (all != null) for (Range<Integer> r : all)
            if (r.getUpper() == 30 && (best == null || r.getLower() < best.getLower())) best = r;
        if (best == null) best = new Range<>(30, 30);
        return Arrays.asList(best, best);
    }

    /** Hyperlapse speed chosen in the app. True: a recorder is already waiting with another speed and has to be prepared again. */
    public static boolean speed(int code) {
        int f = factor(code);
        sFactor = f;
        return sPrepared != 0 && sPrepared != f;
    }

    private static int factor(int code) {
        switch (code) {
            case 1: return 4;
            case 2: return 8;
            case 3: return 16;
            case 4: return 32;
            case 5: return 64;
            case 11: return 5;
            case 12: return 10;
            case 13: return 15;
            case 14: return 30;
            case 15: return 60;
            case 99: return 15;
            case 100: return 45;
            case 101: return 300;
            default: return AUTO_SPEED;
        }
    }

    /** Samsung's driver thins out the frames of a hyperlapse; here the encoder does it. */
    public static void rate(MediaRecorder r, int mode, int fps) {
        Log.i(TAG, "recording mode " + mode + " fps " + fps);
        sPrepared = 0;
        if (mode != HYPERLAPSE) return;
        sPrepared = sFactor;
        r.setCaptureRate((double) fps / sFactor);
    }

    private static final int HYPERLAPSE = 5;

    /** Earlier versions of this port saved an 8 MP rear photo size that the size table no longer has; the app stopped when the ratio was changed. */
    public static void migrate(Context c) {
        try {
            SharedPreferences p = c.getSharedPreferences(c.getPackageName() + "_preferences", 0);
            String now;
            switch (String.valueOf(p.getString("back_camera_resolution", null))) {
                case "0": now = "32"; break;     // 3264x2448 -> 4160x3120
                case "20": now = "33"; break;    // 3264x1836 -> 4160x2340
                case "140": now = "79"; break;   // 2464x2464 -> 3120x3120
                default: return;
            }
            p.edit().putString("back_camera_resolution", now).commit();
            Log.i(TAG, "rear photo size updated");
        } catch (RuntimeException e) {
            Log.w(TAG, "rear photo size: " + e);
        }
    }
}
