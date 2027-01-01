import java.util.*;
// RoleTest <strategy id> <type|0>: what setCommunicationDevice does in the policy: prefer a device for call sounds, 0 = give it up
public class RoleTest {
    public static void main(String[] a) throws Exception {
        Class<?> s = Class.forName("android.media.AudioSystem"), d = Class.forName("android.media.AudioDeviceAttributes");
        int id = Integer.parseInt(a[0]), t = Integer.decode(a[1]); Object r;
        if (t == 0) r = s.getMethod("clearDevicesRoleForStrategy", int.class, int.class).invoke(null, id, 1);
        else r = s.getMethod("setDevicesRoleForStrategy", int.class, int.class, List.class).invoke(null, id, 1,
            Collections.singletonList(d.getConstructor(int.class, String.class, String.class).newInstance(t, a[2], "test")));
        System.out.println("role " + a[1] + " -> " + r); System.exit(0);
    }
}