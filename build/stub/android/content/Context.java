package android.content;
public abstract class Context { public abstract ContentResolver getContentResolver(); public android.content.pm.PackageManager getPackageManager() { return null; } public <T> T getSystemService(Class<T> c) { return null; } public Object getSystemService(String n) { return null; }
 public String getPackageName() { return null; } public String getOpPackageName() { return null; } public AttributionSource getAttributionSource() { return null; } public Context getApplicationContext() { return null; }
 public Intent registerReceiver(BroadcastReceiver r, IntentFilter f, String p, android.os.Handler h, int flags) { return null; } }
