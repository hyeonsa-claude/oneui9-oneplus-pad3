package android.hardware.camera2;
public class CaptureResult {
    public static final class Key<T> { }
    public <T> T get(Key<T> k) { return null; }
    public static final Key<Integer> SENSOR_SENSITIVITY = null, CONTROL_POST_RAW_SENSITIVITY_BOOST = null, CONTROL_AE_MODE = null, CONTROL_AWB_MODE = null;
    public static final Key<android.hardware.camera2.params.ColorSpaceTransform> COLOR_CORRECTION_TRANSFORM = null;
    public static final Key<Long> SENSOR_EXPOSURE_TIME = null;
    public static final Key<android.hardware.camera2.params.RggbChannelVector> COLOR_CORRECTION_GAINS = null;
}
