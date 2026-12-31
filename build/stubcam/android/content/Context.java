package android.content;
public abstract class Context {
    public abstract String getPackageName();
    public abstract SharedPreferences getSharedPreferences(String name, int mode);
}
