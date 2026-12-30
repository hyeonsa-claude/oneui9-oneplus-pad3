public class FxSet {
    public static void main(String[] a) throws Exception {
        Class<?> c = Class.forName("android.media.AudioSystem");
        if (a[0].equals("get")) { System.out.println(c.getMethod("getParameters", String.class).invoke(null, a[1])); return; }
        for (String s : a) System.out.println(s + " -> " + c.getMethod("setParameters", String.class).invoke(null, s));
    }
}
