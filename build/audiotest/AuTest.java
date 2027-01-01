import android.media.*;
import java.lang.reflect.*;

// zero <usage> <performance mode> <ms> [rate]   play only zeros and report route and timing
// short <usage> <ms of zeros> <gap ms> <count>  short static sounds with gaps, like key clicks (zeros only)
// conn <type> <1|0> <format> <address>          register a made-up device with the audio policy (no link, no sound)
public class AuTest {
    static AudioTrack.Builder make(int usage, int mode, int rate) {
        return new AudioTrack.Builder()
            .setAudioAttributes(new AudioAttributes.Builder().setUsage(usage).build())
            .setAudioFormat(new AudioFormat.Builder().setSampleRate(rate).setEncoding(AudioFormat.ENCODING_PCM_16BIT).setChannelMask(AudioFormat.CHANNEL_OUT_STEREO).build())
            .setPerformanceMode(mode);
    }
    static String dev(AudioTrack t) { AudioDeviceInfo d = t.getRoutedDevice(); return d == null ? "none" : "type" + d.getType(); }
    static long now() { return System.nanoTime() / 1000000; }

    public static void main(String[] a) throws Exception {
        android.os.Looper.prepareMainLooper();
        if (a[0].equals("conn")) {
            Class<?> da = Class.forName("android.media.AudioDeviceAttributes");
            Object d = da.getConstructor(int.class, String.class, String.class).newInstance(Integer.decode(a[1]), a[4], "test");
            Object r = Class.forName("android.media.AudioSystem").getMethod("setDeviceConnectionState", da, int.class, int.class, boolean.class)
                .invoke(null, d, Integer.parseInt(a[2]), Integer.decode(a[3]), false);
            System.out.println("conn " + a[2] + " -> " + r);
        } else if (a[0].equals("zero")) {
            int ms = Integer.parseInt(a[3]), rate = a.length > 4 ? Integer.parseInt(a[4]) : 48000;
            AudioTrack t = make(Integer.parseInt(a[1]), Integer.parseInt(a[2]), rate).setBufferSizeInBytes(rate / 25 * 4).build();
            short[] z = new short[rate / 200 * 2]; long s = now(), lastW = s, gap = 0, firstHead = -1; int w = 0;
            t.play(); long playRet = now() - s;
            while (now() - s < ms) {
                int n = t.write(z, 0, z.length, AudioTrack.WRITE_BLOCKING); if (n < 0) { System.out.println("write error " + n); break; }
                w += n / 2; if (firstHead < 0 && t.getPlaybackHeadPosition() > 0) firstHead = now() - s;
            }
            AudioTimestamp ts = new AudioTimestamp(); boolean ok = t.getTimestamp(ts);
            System.out.println("usage " + a[1] + " mode " + a[2] + " rate " + rate + " got mode " + t.getPerformanceMode() + " route " + dev(t) + " play() " + playRet + "ms first progress " + firstHead
                + "ms head " + t.getPlaybackHeadPosition() + " of " + (long) ms * rate / 1000 + " presented " + (ok ? ts.framePosition : -1) + " underruns " + t.getUnderrunCount());
            t.release();
        } else if (a[0].equals("short")) {
            int len = Integer.parseInt(a[2]) * 48, gapMs = Integer.parseInt(a[3]), cnt = Integer.parseInt(a[4]); short[] z = new short[len * 2];
            AudioTrack t = make(Integer.parseInt(a[1]), 1, 48000).setTransferMode(AudioTrack.MODE_STATIC).setBufferSizeInBytes(z.length * 2).build();
            t.write(z, 0, z.length);
            for (int i = 0; i < cnt; i++) {
                if (i > 0) { t.stop(); t.reloadStaticData(); }
                long s = now(); t.play(); long end = -1;
                while (now() - s < gapMs) { if (end < 0 && t.getPlaybackHeadPosition() >= len) end = now() - s; Thread.sleep(2); }
                System.out.println("  sound " + (i + 1) + ": consumed after " + end + " ms");
            }
            t.release();
        }
        System.exit(0);
    }
}
