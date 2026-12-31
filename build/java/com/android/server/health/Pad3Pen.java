package com.android.server.health;

import android.bluetooth.BluetoothAdapter;
import android.bluetooth.BluetoothDevice;
import android.bluetooth.BluetoothGatt;
import android.bluetooth.BluetoothGattCallback;
import android.bluetooth.BluetoothGattCharacteristic;
import android.bluetooth.BluetoothGattDescriptor;
import android.bluetooth.BluetoothGattService;
import android.bluetooth.BluetoothManager;
import android.content.BroadcastReceiver;
import android.content.Context;
import android.content.Intent;
import android.content.IntentFilter;
import android.os.Binder;
import android.os.Handler;
import android.os.HandlerThread;
import android.os.IBinder;
import android.os.IInterface;
import android.os.Parcel;
import android.os.ServiceManager;
import android.os.UEventObserver;
import android.util.Slog;
import java.io.BufferedReader;
import java.io.FileReader;
import java.util.ArrayDeque;
import java.util.Arrays;
import java.util.Locale;
import java.util.UUID;

/**
 * OnePlus Stylo support that OxygenOS keeps in its own app: pairs the pen when it is put on the magnet, then relays pen
 * packets (pressure) and panel commands between Bluetooth and the touch HAL. Protocol as documented by the
 * LineageOS OplusPen app (Apache-2.0, android_hardware_oplus/packages/Pen).
 */
public final class Pad3Pen extends BluetoothGattCallback {
    static final String TAG = "Pad3Pen", PAIR = "android.bluetooth.device.action.PAIRING_REQUEST", DEV = "/devices/virtual/oplus_wireless/pencil", HAL = "vendor.oplus.hardware.touch.IOplusTouch";
    static final UUID SVC = UUID.fromString("0783b03e-8535-b5a0-7140-a304d2495cb7"), PRESS = UUID.fromString("0783b03e-8535-b5a0-7140-a304d2495cbb"),
            SPEED = UUID.fromString("0783b03e-8535-b5a0-7140-a304d2495cbc"), CCC = UUID.fromString("00002902-0000-1000-8000-00805f9b34fb"),
            BAT = UUID.fromString("0000180f-0000-1000-8000-00805f9b34fb"), LEVEL = UUID.fromString("00002a19-0000-1000-8000-00805f9b34fb"),
            ISVC = UUID.fromString("18092dbc-2a69-11ec-8d3d-0242ac130003"), ICHAR = UUID.fromString("18093046-2a69-11ec-8d3d-0242ac130003"),
            TSVC = UUID.fromString("18093398-2a69-11ec-8d3d-0242ac130003"), TAP = UUID.fromString("180938ac-2a69-11ec-8d3d-0242ac130003");
    static final byte[] KEEP = {(byte) 0xaa, 2, 0, 0}, STATUS = {0x2c, (byte) 0x90, 1, 1};
    static final int NODE_CONNECTED = 32, NODE_BT = 169;

    static Pad3Pen sPen;
    static String sBench; // address given by the bench program, which may not read sysfs
    static android.content.AttributionSource sWho; // bench program only
    static BluetoothDevice who(BluetoothDevice d) { if (sWho != null) d.setAttributionSource(sWho); return d; }
    final Context mContext;
    final Handler mHandler;
    final boolean mHalOn;
    BluetoothAdapter mAdapter;
    boolean mWasAttached, mWant, mLinked, mDiscovering;
    int mTries, mLevel = -1;
    String mAddress;
    // GATT session
    BluetoothGatt mGatt;
    BluetoothGattCharacteristic mPress, mSpeed, mIface, mTap;
    final ArrayDeque<BluetoothGattDescriptor> mCcc = new ArrayDeque<>();
    final ArrayDeque<Object[]> mWrites = new ArrayDeque<>();
    boolean mReady, mBusy;
    int mCount, mFails;
    long mPackets, mCommands;
    // touch HAL
    IBinder mHal;
    boolean mRegistered;
    final Callback mCallback = new Callback();

    Pad3Pen(Context c, boolean hal) {
        mContext = c;
        mHalOn = hal;
        HandlerThread t = new HandlerThread(TAG, -8);
        t.start();
        mHandler = new Handler(t.getLooper());
    }

    /** Called once from system_server. */
    static boolean linked() { Pad3Pen p = sPen; return p != null && p.mLinked; }

    static synchronized void start(Context c) {
        if (sPen != null) return;
        final Pad3Pen p = sPen = new Pad3Pen(c, true);
        IntentFilter f = new IntentFilter();
        f.addAction("android.bluetooth.adapter.action.STATE_CHANGED");
        f.addAction("android.bluetooth.device.action.BOND_STATE_CHANGED");
        f.addAction("android.bluetooth.device.action.BATTERY_LEVEL_CHANGED");
        f.addAction(PAIR);
        c.registerReceiver(new BroadcastReceiver() {
            @Override public void onReceive(Context x, Intent i) {
                try { event(x, i); } catch (Throwable e) { Slog.e(TAG, "event", e); }
            }
            void event(Context x, Intent i) {
                if (PAIR.equals(i.getAction())) p.consent((BluetoothDevice) i.getParcelableExtra("android.bluetooth.device.extra.DEVICE"),
                        i.getIntExtra("android.bluetooth.device.extra.PAIRING_VARIANT", -1));
                else p.poke(500);
            }
        }, f, null, p.mHandler, 2 /* RECEIVER_EXPORTED: sent by the Bluetooth app */);
        new UEventObserver() {
            @Override public void onUEvent(UEvent e) { p.poke(300); }
        }.startObserving("DEVPATH=" + DEV);
        p.poke(10000);
    }

    final Runnable mTick = new Runnable() { @Override public void run() { try { tick(); } catch (Throwable e) { Slog.e(TAG, "tick", e); } } };

    void poke(long ms) { mHandler.removeCallbacks(mTick); mHandler.postDelayed(mTick, ms); }

    static String read(String node) {
        if (sBench != null) return node.equals("present") ? "1" : sBench;
        try (BufferedReader r = new BufferedReader(new FileReader("/sys" + DEV + "/" + node))) {
            String s = r.readLine();
            return s == null ? "" : s.trim();
        } catch (Exception e) { return ""; }
    }

    /** sysfs reports 0x<12 hex digits>_(Time:..) */
    static String address(String s) {
        int u = s.indexOf('_');
        if (u >= 0) s = s.substring(0, u);
        if (s.startsWith("0x")) s = s.substring(2);
        try {
            long v = Long.parseLong(s, 16);
            if (v == 0 || v >> 48 != 0) return null;
            StringBuilder b = new StringBuilder();
            for (int i = 40; i >= 0; i -= 8) b.append(String.format(Locale.ROOT, i > 0 ? "%02X:" : "%02X", (v >> i) & 255));
            return b.toString();
        } catch (NumberFormatException e) { return null; }
    }

    static boolean isPen(BluetoothDevice d) {
        String a = d.getAddress(), n = d.getName();
        return a != null && (a.startsWith("C0:87:06") || a.startsWith("F8:6F:DE")) && n != null && n.startsWith("OnePlus Stylo");
    }

    void tick() {
        if (mAdapter == null) mAdapter = mContext.getSystemService(BluetoothManager.class).getAdapter();
        if (mAdapter == null || !mAdapter.isEnabled()) { close("bluetooth off"); mWasAttached = false; mLevel = -1; return; }
        boolean attached = "1".equals(read("present"));
        String a = attached ? address(read("ble_mac_addr")) : null;
        if (attached && a == null) { poke(1000); return; } // the pen reports its address a moment after it is attached
        boolean fresh = attached && (!mWasAttached || !a.equals(mAddress));
        if (attached) mAddress = a;
        mWasAttached = attached;
        // only from a new attach on, so a pen the user unpairs stays unpaired until the next time
        BluetoothDevice d = null;
        if (mAddress != null) {
            d = who(mAdapter.getRemoteLeDevice(mAddress, 0));
            int b = d.getBondState();
            if (fresh) { mWant = b == 10; Slog.i(TAG, "pen attached, bond state " + b); }
            if (b == 12) mWant = false;
            if (fresh && mWant && !mLinked) {
                close("pairing");
                mAdapter.cancelDiscovery();
                Slog.i(TAG, "pairing: " + d.createBond(2));
                return; // the bond state broadcast continues from here
            }
            if (b == 11) return;
            if (b != 12 && !mWant) d = null;
        }
        if (d == null) for (BluetoothDevice x : mAdapter.getBondedDevices()) if (isPen(who(x))) { d = x; break; }
        if (d == null) { close("no paired pen"); return; }
        if (mGatt == null) {
            // the pen only advertises for a moment when it is moved, so wait for it instead of connecting with a timeout
            mGatt = d.connectGatt(mContext, true, this, 2, 1, mHandler);
            Slog.i(TAG, mGatt == null ? "connectGatt failed" : "waiting for the pen");
        } else if (mLinked) linked(mGatt);
        battery(d);
    }

    /** No question for the pen this tablet itself is pairing because it sits on the charger. Variant 3 = plain yes/no. */
    void consent(BluetoothDevice d, int variant) {
        if (d == null || variant != 3 || !mWant || !d.getAddress().equals(mAddress)) return;
        Slog.i(TAG, "pairing accepted: " + d.setPairingConfirmation(true));
    }

    void linked(BluetoothGatt g) {
        BluetoothDevice d = who(g.getDevice());
        int b = d.getBondState();
        if (b == 12) {
            if (mDiscovering) return;
            mDiscovering = true;
            if (!g.discoverServices()) fail("discoverServices refused");
        } else if (b == 10 && mWant && mTries++ < 5) Slog.i(TAG, "pen is awake, pairing: " + d.createBond(2));
    }

    /** The pen charger stops at 100, OxygenOS reports the level to it. */
    void battery(BluetoothDevice d) {
        level(d.getBatteryLevel());
    }

    void level(int l) {
        if (l < 0 || l > 100 || l == mLevel || !mHalOn) return;
        if (Pad3Hw.put("/sys" + DEV + "/rx_soc", Integer.toString(l))) { mLevel = l; Slog.i(TAG, "pen battery " + l); }
    }

    /** Samsung's own S Pen double tap action (SpenGestureManagerService$4 hands itself over); it checks lock screen, settings and blocked apps. */
    static volatile Runnable sTap;
    public static void tap(Runnable r) { sTap = r; }

    /** The barrel of the pen was tapped: 1 = twice (2, 3 and 4 are press, single tap and release of other pens). */
    void clicked(int code) {
        Slog.i(TAG, "pen tap " + code);
        Runnable r = sTap;
        if (code == 1 && r != null) try { r.run(); } catch (Throwable e) { Slog.e(TAG, "double tap", e); }
    }

    void close(String why) {
        if (mGatt == null) return;
        Slog.i(TAG, "closing: " + why + ", packets " + mPackets + ", commands " + mCommands);
        if (mReady && mPress != null) {
            hal(5, NODE_BT, "aa0101020000");
            register(false);
        }
        BluetoothGatt g = mGatt;
        mGatt = null;
        mPress = mSpeed = mIface = mTap = null;
        mCcc.clear();
        mWrites.clear();
        mReady = mBusy = mLinked = mDiscovering = false; Pad3Rate.update();
        mPackets = mCommands = 0;
        g.close();
    }

    void fail(String why) {
        close(why);
        poke(++mFails <= 5 ? 3000 : 60000);
    }

    @Override public void onConnectionStateChange(BluetoothGatt g, int status, int state) {
        if (g != mGatt) return;
        if (state == 2) { mLinked = true; Pad3Rate.update(); Slog.i(TAG, "link up"); linked(g); }
        else if (state == 0) { close("link down, status " + status); poke(2000); }
    }

    @Override public void onServicesDiscovered(BluetoothGatt g, int status) {
        if (g != mGatt) return;
        if (status != 0) { fail("discovery status " + status); return; }
        BluetoothGattService s = g.getService(SVC), t = g.getService(ISVC), u = g.getService(TSVC);
        mPress = s == null ? null : s.getCharacteristic(PRESS);
        mSpeed = s == null ? null : s.getCharacteristic(SPEED);
        mIface = t == null ? null : t.getCharacteristic(ICHAR);
        mTap = u == null ? null : u.getCharacteristic(TAP);
        for (BluetoothGattCharacteristic c : new BluetoothGattCharacteristic[] {mPress, mIface, mTap}) {
            BluetoothGattDescriptor d = c == null ? null : c.getDescriptor(CCC);
            if (d != null) { g.setCharacteristicNotification(c, true); mCcc.add(d); }
        }
        Slog.i(TAG, "services: pressure " + (mPress != null) + ", speed " + (mSpeed != null) + ", status " + (mIface != null) + ", double tap " + (mTap != null));
        if (mCcc.isEmpty()) { close("no pen services"); return; }
        nextCcc(g);
    }

    void nextCcc(BluetoothGatt g) {
        int r = g.writeDescriptor(mCcc.poll(), new byte[] {1, 0});
        if (r != 0) fail("notification request " + r);
    }

    @Override public void onDescriptorWrite(BluetoothGatt g, BluetoothGattDescriptor d, int status) {
        if (g != mGatt) return;
        if (status != 0) {
            if (d.getCharacteristic() == mTap && mTap != null) { Slog.w(TAG, "no double tap notifications: " + status); mTap = null; }
            else if (d.getCharacteristic() != mIface || mPress == null) { fail("notification status " + status); return; }
            else { Slog.w(TAG, "no pen status notifications: " + status); mIface = null; }
        }
        if (!mCcc.isEmpty()) nextCcc(g);
        else if (!g.requestMtu(100)) ready();
    }

    @Override public void onMtuChanged(BluetoothGatt g, int mtu, int status) { if (g == mGatt) ready(); }

    void ready() {
        if (mReady) return;
        mReady = true;
        mCount = mFails = mTries = 0;
        // Stylo 2 has no pressure service, its pressure comes through the panel. The panel scan is restarted for every pen.
        if (mPress != null) register(true);
        hal(4, NODE_CONNECTED, "0");
        hal(4, NODE_CONNECTED, "1");
        Slog.i(TAG, "pen ready");
        poke(5000);
        // right after the first pairing the system does not read the pen battery, so ask once here
        BluetoothGattService s = mGatt == null ? null : mGatt.getService(BAT);
        BluetoothGattCharacteristic c = s == null ? null : s.getCharacteristic(LEVEL);
        if (c != null && mGatt.readCharacteristic(c)) mBusy = true;
    }

    @Override public void onCharacteristicRead(BluetoothGatt g, BluetoothGattCharacteristic c, byte[] v, int status) {
        if (g != mGatt) return;
        mBusy = false;
        if (status == 0 && v.length > 0 && LEVEL.equals(c.getUuid())) level(v[0]);
        drain();
    }

    static String hex(byte[] v) {
        StringBuilder b = new StringBuilder(v.length * 2);
        for (byte x : v) b.append(Character.forDigit((x >> 4) & 15, 16)).append(Character.forDigit(x & 15, 16));
        return b.toString();
    }

    @Override public void onCharacteristicChanged(BluetoothGatt g, BluetoothGattCharacteristic c, byte[] v) {
        if (g != mGatt) return;
        if (ICHAR.equals(c.getUuid())) {
            if (v.length > 4 && Arrays.equals(Arrays.copyOf(v, 4), STATUS) && (v[4] == 0 || v[4] == 1)) {
                Slog.i(TAG, v[4] == 1 ? "pen active" : "pen idle");
                write(mIface, new byte[] {STATUS[0], STATUS[1], STATUS[2], STATUS[3], v[4]});
            } else if (!mHalOn) Slog.i(TAG, "status " + hex(v));
            return;
        }
        if (TAP.equals(c.getUuid())) { if (v.length > 0) clicked(v[0]); return; }
        if (!PRESS.equals(c.getUuid())) return;
        if (mPackets++ == 0 || !mHalOn) Slog.i(TAG, "pen data " + v.length + " bytes " + (mHalOn ? "" : hex(v)));
        // every sixth pressure packet is acknowledged
        if (v.length >= 4 && v[2] == 1 && v[3] == 2 && ++mCount > 5) { mCount = 0; write(mSpeed, KEEP); }
        hal(5, NODE_BT, hex(v));
    }

    /** Panel to pen. The HAL leaves the first byte blank, it has to become the 0xaa header. */
    void command(String s) {
        if (!mReady || s == null || s.length() < 8 || s.length() % 2 != 0) return;
        byte[] b = new byte[s.length() / 2];
        b[0] = (byte) 0xaa;
        for (int i = 1; i < b.length; i++) {
            int h = Character.digit(s.charAt(i * 2), 16), l = Character.digit(s.charAt(i * 2 + 1), 16);
            if (h < 0 || l < 0) return;
            b[i] = (byte) (h << 4 | l);
        }
        if (mCommands++ == 0) Slog.i(TAG, "first panel command " + hex(b));
        write(b[1] == 2 && b[2] == 3 ? mSpeed : mPress, b);
    }

    void write(BluetoothGattCharacteristic c, byte[] v) {
        if (c == null || mWrites.size() > 64) return;
        mWrites.add(new Object[] {c, v});
        drain();
    }

    void drain() {
        while (!mBusy && mGatt != null) {
            Object[] w = mWrites.poll();
            if (w == null) return;
            BluetoothGattCharacteristic c = (BluetoothGattCharacteristic) w[0];
            int r = mGatt.writeCharacteristic(c, (byte[]) w[1], (c.getProperties() & 4) != 0 ? 1 : 2);
            if (r == 0) mBusy = true; else Slog.w(TAG, "write dropped: " + r);
        }
    }

    @Override public void onCharacteristicWrite(BluetoothGatt g, BluetoothGattCharacteristic c, int status) {
        if (g != mGatt) return;
        if (status != 0) Slog.w(TAG, "write status " + status);
        mBusy = false;
        drain();
    }

    // ---- touch HAL (vendor.oplus.hardware.touch V2), spoken directly

    IBinder hal() {
        if (mHal != null && mHal.isBinderAlive()) return mHal;
        mRegistered = false;
        mHal = ServiceManager.checkService(HAL + "/default");
        if (mHal == null) Slog.e(TAG, "no touch HAL"); else mHal = Binder.allowBlocking(mHal);
        return mHal;
    }

    void hal(int code, int node, String value) {
        if (!mHalOn) return;
        boolean again = mRegistered;
        IBinder h = hal();
        if (h == null) return;
        if (again && !mRegistered) register(true); // the HAL restarted
        Parcel d = Parcel.obtain(h), r = Parcel.obtain();
        try {
            d.writeInterfaceToken(HAL);
            d.writeInt(0);
            d.writeInt(node);
            d.writeString(value);
            h.transact(code, d, r, 0);
            r.readException();
        } catch (Exception e) { Slog.e(TAG, "HAL call " + code + "/" + node + ": " + e); }
        finally { r.recycle(); d.recycle(); }
    }

    void register(boolean on) {
        if (!mHalOn || on == mRegistered) return;
        IBinder h = hal();
        if (h == null) return;
        Parcel d = Parcel.obtain(h), r = Parcel.obtain();
        try {
            d.writeInterfaceToken(HAL);
            d.writeStrongBinder(mCallback);
            h.transact(on ? 8 : 9, d, r, 0);
            r.readException();
            Slog.i(TAG, (on ? "panel callback registered, status " : "panel callback removed, status ") + r.readInt());
            mRegistered = on;
        } catch (Exception e) { Slog.e(TAG, "callback: " + e); }
        finally { r.recycle(); d.recycle(); }
    }

    final class Callback extends Binder implements IInterface {
        static final String D = HAL + "EventCallback";
        Callback() { markVintfStability(); attachInterface(this, D); }
        @Override public IBinder asBinder() { return this; }
        @Override protected boolean onTransact(int code, Parcel d, Parcel r, int flags) throws android.os.RemoteException {
            if (code == 0xffffff) { r.writeNoException(); r.writeInt(2); return true; }
            if (code == 0xfffffe) { r.writeNoException(); r.writeString("ef41c5fab372bb5ad6a417f606845c87cf0e9b17"); return true; }
            if (code != 1 && code != 2) return super.onTransact(code, d, r, flags);
            d.enforceInterface(D);
            int client = d.readInt();
            if (code == 2 && client == 0 && d.readInt() != 0) {
                d.readInt(); d.readLong(); d.readInt(); d.readInt(); d.readInt(); // size, time, device, node, data
                final String s = d.readString();
                mHandler.post(new Runnable() { @Override public void run() { command(s); } });
            }
            if (code == 1) r.writeNoException();
            return true;
        }
    }
}
