package com.android.server.health;

import android.content.Context;
import android.hardware.display.DisplayManager;
import android.os.Handler;
import android.os.Looper;
import android.util.Slog;
import android.view.SurfaceControl;
import com.android.server.display.mode.DisplayModeDirector;
import java.util.Arrays;
import java.util.HashSet;

/** Two things OnePlus' own system does with the panel: 144 Hz in chosen apps, and telling the touch driver how the tablet is held. */
public final class Pad3Rate {
    static final String TAG = "Pad3Rate";
    /** Rate id 4 (144 Hz) in OnePlus' refresh_rate_config.xml for this tablet. */
    static final HashSet<String> FAST = new HashSet<>(Arrays.asList((""
            + "com.ChillyRoom.nearme.gamecenter "
            + "com.android.chrome "
            + "com.antutu.ABenchMark "
            + "com.bairimeng.snake.nearme.gamecenter "
            + "com.carrot.carrotfantasy "
            + "com.carrot.iceworld "
            + "com.denachina.g13002010.nearme.gamecenter "
            + "com.diyibo.nnz.nearme.gamecenter "
            + "com.feiyu.luobo4.nearme.gamecenter "
            + "com.finalwire.aida64 "
            + "com.fingersoft.hrc2.cn.noncmcc.nearme.gamecenter "
            + "com.gzhj.qsjq2.nearme.gamecenter "
            + "com.happyelements.AndroidClover.nearme.gamecenter "
            + "com.hortor.fejsf.nearme.gamecenter "
            + "com.huochairentjxd.nearme.gamecenter "
            + "com.hy.hcrdj.nearme.gamecenter "
            + "com.imangi.templerun2 "
            + "com.invictus.giveitup2.oppo "
            + "com.joym.xiongdakuaipao "
            + "com.kiloo.subwaysurf "
            + "com.lanse.chinachess.nearme.gamecenter "
            + "com.liuliuwan.dfw.nearme.gamecenter "
            + "com.mfp.jelly.oppo "
            + "com.mgss.mihuan.nearme.gamecenter "
            + "com.netease.jddsaef "
            + "com.netease.jddsaef.nearme.gamecenter "
            + "com.netease.mc.nearme.gamecenter "
            + "com.netease.pm02.nearme.gamecenter "
            + "com.netease.x19 "
            + "com.outfit7.herodash.nearme.gamecenter "
            + "com.popcap.pvz2cthdop "
            + "com.primatelabs.geekbench3 "
            + "com.sgshd.nearme.gamecenter "
            + "com.shengsiqzjy.nearme.gamecenter "
            + "com.supercell.brawlstars "
            + "com.supercell.clashofclans "
            + "com.supercell.clashofclans.nearme.gamecenter "
            + "com.tencent.KiHan "
            + "com.tencent.af "
            + "com.tencent.mf.uam "
            + "com.tencent.tmgp.WePop "
            + "com.tencent.tmgp.cf "
            + "com.tencent.tmgp.cod "
            + "com.tencent.tmgp.jddsaef "
            + "com.tencent.tmgp.supercell.brawlstars "
            + "com.tencent.tmgp.supercell.clashofclans "
            + "com.tencent.tmgp.supercell.clashroyale "
            + "com.tencent.tmgp.yunbu.bounceballs "
            + "com.tfgco.games.sports.free.tennis.clash "
            + "com.tiancity.dom.nearme.gamecenter "
            + "com.turbochilli.rollingsky_cn.nearme.gamecenter "
            + "com.volvapps.ef5.x.nearme.gamecenter "
            + "com.wanmei.zhuxian.nearme.gamecenter "
            + "com.xsmdl.nearme.gamecenter "
            + "com.yingxiong.dftk.nearme.gamecenter "
            + "com.yingxiong.dfzj.nearme.gamecenter "
            + "com.yingxiong.heroo.nearme.gamecenter "
            + "com.yinhan.hunter.oppo.nearme.gamecenter "
            + "com.youzu.bs "
            + "com.youzu.bs.nearme.gamecenter "
            + "com.yunbu.archeryelite.nearme.gamecenter "
            + "com.zf.myds.nearme.gamecenter "
            + "com.zsyj.nearme.gamecenter "
            + "com.ztgame.bob "
            + "com.zy.game.painter.nearme.gamecenter "
            + "flar2.devcheck "
            + "ru.andr7e.deviceinfohw "
            + "softweg.hw.performance "
            ).trim().split(" ")));
    static volatile DisplayModeDirector sDirector;
    static volatile boolean sFast, sOn;
    static int sDirection = -1;

    /** Main display's mode director asks for the limits. */
    public static void director(DisplayModeDirector d, int display) { if (display == 0) sDirector = d; }

    /** Raise a limit of 120 Hz to 144. Lower limits (60 Hz setting, power saving, heat) stay as they are. */
    public static void specs(DisplayModeDirector.DesiredDisplayModeSpecs s) {
        if (!sOn || s == null) return;
        if (Math.abs(s.primary.physical.max - 120f) > 1f || Math.abs(s.primary.render.max - 120f) > 1f) return;
        s.primary.physical.max = s.primary.render.max = 144f;
        if (s.appRequest.physical.max < 144f) s.appRequest.physical.max = 144f;
        if (s.appRequest.render.max < 144f) s.appRequest.render.max = 144f;
    }

    /** App in front changed (called with the window manager lock held, so only a message is sent). */
    public static void focus(String pkg) { sFast = pkg != null && FAST.contains(pkg); update(); }

    /** OnePlus holds 120 Hz while the pen is connected, the panel samples the pen in step with it. */
    static void update() {
        boolean on = sFast && !Pad3Pen.linked();
        if (on == sOn) return;
        sOn = on;
        Slog.i(TAG, "144 Hz " + on);
        DisplayModeDirector d = sDirector;
        if (d != null) d.notifyDesiredDisplayModeSpecsChangedLocked();
    }

    /** Values of OnePlus' edge touch service: 1 = turned by 90, 2 = by 270, 0 = the others. */
    static void direction(DisplayManager m) {
        try {
            int r = m.getDisplay(0).getRotation(), v = r == 1 ? 1 : r == 3 ? 2 : 0;
            if (v == sDirection) return;
            if (Pad3Hw.put("/proc/touchpanel/oplus_tp_direction", Integer.toString(v))) { sDirection = v; Slog.i(TAG, "touch direction " + v); }
        } catch (Throwable e) { Slog.e(TAG, "direction", e); }
    }

    static void start(Context c) {
        final DisplayManager m = c.getSystemService(DisplayManager.class);
        m.registerDisplayListener(new DisplayManager.DisplayListener() {
            @Override public void onDisplayAdded(int i) {}
            @Override public void onDisplayRemoved(int i) {}
            @Override public void onDisplayChanged(int i) { if (i == 0) direction(m); }
        }, new Handler(Looper.getMainLooper()));
        direction(m);
    }
}
