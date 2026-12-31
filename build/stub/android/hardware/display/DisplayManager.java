package android.hardware.display;
public final class DisplayManager {
    public interface DisplayListener { void onDisplayAdded(int i); void onDisplayRemoved(int i); void onDisplayChanged(int i); }
    public void registerDisplayListener(DisplayListener l, android.os.Handler h) {}
    public android.view.Display getDisplay(int i) { return null; }
}
