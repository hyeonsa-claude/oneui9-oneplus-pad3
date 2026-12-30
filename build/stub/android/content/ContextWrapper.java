package android.content;
public class ContextWrapper extends Context { public ContextWrapper(Context c) {} public ContentResolver getContentResolver() { return null; } }
