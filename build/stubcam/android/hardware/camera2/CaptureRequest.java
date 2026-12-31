package android.hardware.camera2;
public final class CaptureRequest {
    public static final class Key<T> { public Key(String n, Class<T> c) {} public String getName() { return null; } }
    public static final class Builder { public <T> void set(Key<T> k, T v) {} public <T> T get(Key<T> k) { return null; } public CaptureRequest build() { return null; } }
    public static final Key<Integer> CONTROL_AWB_MODE = null, CONTROL_AE_MODE = null, COLOR_CORRECTION_MODE = null, CONTROL_CAPTURE_INTENT = null, SENSOR_SENSITIVITY = null, CONTROL_POST_RAW_SENSITIVITY_BOOST = null;
    public static final Key<Long> SENSOR_EXPOSURE_TIME = null;
    public static final Key<android.hardware.camera2.params.ColorSpaceTransform> COLOR_CORRECTION_TRANSFORM = null;
    public static final Key<android.hardware.camera2.params.RggbChannelVector> COLOR_CORRECTION_GAINS = null;
    public static final Key<Boolean> CONTROL_ENABLE_ZSL = null;
}
