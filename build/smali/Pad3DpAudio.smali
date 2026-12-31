# sound to a USB-C / HDMI monitor: Samsung waits for its own kernel's switch, this kernel reports it as "extcon"; same rule and address as OnePlus' system
.class public final Lcom/android/server/Pad3DpAudio;
.super Landroid/os/UEventObserver;

.field private final am:Landroid/media/AudioManager;
.field private on:I

.method private constructor <init>(Landroid/media/AudioManager;)V
    .registers 2
    invoke-direct {p0}, Landroid/os/UEventObserver;-><init>()V
    iput-object p1, p0, Lcom/android/server/Pad3DpAudio;->am:Landroid/media/AudioManager;
    return-void
.end method

.method public static start(Landroid/media/AudioManager;)V
    .registers 8
    new-instance v0, Lcom/android/server/Pad3DpAudio;
    invoke-direct {v0, p0}, Lcom/android/server/Pad3DpAudio;-><init>(Landroid/media/AudioManager;)V
    const/4 v1, 0x0
    :next
    const/16 v2, 0x8
    if-ge v1, v2, :end
    invoke-static {v1}, Lcom/android/server/Pad3DpAudio;->path(I)Ljava/lang/String;
    move-result-object v2
    invoke-static {v2}, Lcom/android/server/Pad3DpAudio;->there(Ljava/lang/String;)Z
    move-result v3
    if-eqz v3, :skip
    const-string v3, "DEVPATH="
    invoke-virtual {v3, v2}, Ljava/lang/String;->concat(Ljava/lang/String;)Ljava/lang/String;
    move-result-object v3
    invoke-virtual {v0, v3}, Landroid/os/UEventObserver;->startObserving(Ljava/lang/String;)V
    const-string v4, "Pad3DpAudio"
    invoke-static {v4, v3}, Landroid/util/Slog;->i(Ljava/lang/String;Ljava/lang/String;)I
    :try_s
    new-instance v3, Ljava/io/File;
    const-string v4, "/sys"
    invoke-virtual {v4, v2}, Ljava/lang/String;->concat(Ljava/lang/String;)Ljava/lang/String;
    move-result-object v4
    const-string v5, "state"
    invoke-direct {v3, v4, v5}, Ljava/io/File;-><init>(Ljava/lang/String;Ljava/lang/String;)V
    const/16 v4, 0x80
    const/4 v5, 0x0
    invoke-static {v3, v4, v5}, Landroid/os/FileUtils;->readTextFile(Ljava/io/File;ILjava/lang/String;)Ljava/lang/String;
    move-result-object v3
    invoke-direct {v0, v1, v3}, Lcom/android/server/Pad3DpAudio;->set(ILjava/lang/String;)V
    :try_e
    .catch Ljava/io/IOException; {:try_s .. :try_e} :skipx
    :skip
    add-int/lit8 v1, v1, 0x1
    goto :next
    :skipx
    move-exception v3
    const-string v4, "Pad3DpAudio"
    const-string v5, "state not readable"
    invoke-static {v4, v5, v3}, Landroid/util/Slog;->w(Ljava/lang/String;Ljava/lang/String;Ljava/lang/Throwable;)I
    goto :skip
    :end
    return-void
.end method

.method private static path(I)Ljava/lang/String;
    .registers 3
    const-string v0, "/devices/platform/soc/soc:qcom,msm-ext-disp/extcon/extcon"
    invoke-static {p0}, Ljava/lang/String;->valueOf(I)Ljava/lang/String;
    move-result-object v1
    invoke-virtual {v0, v1}, Ljava/lang/String;->concat(Ljava/lang/String;)Ljava/lang/String;
    move-result-object v0
    return-object v0
.end method

.method private static there(Ljava/lang/String;)Z
    .registers 3
    new-instance v0, Ljava/io/File;
    const-string v1, "/sys"
    invoke-direct {v0, v1, p0}, Ljava/io/File;-><init>(Ljava/lang/String;Ljava/lang/String;)V
    invoke-virtual {v0}, Ljava/io/File;->exists()Z
    move-result v0
    return v0
.end method

.method public onUEvent(Landroid/os/UEventObserver$UEvent;)V
    .registers 5
    const-string v0, "DEVPATH"
    invoke-virtual {p1, v0}, Landroid/os/UEventObserver$UEvent;->get(Ljava/lang/String;)Ljava/lang/String;
    move-result-object v0
    const-string v1, "STATE"
    invoke-virtual {p1, v1}, Landroid/os/UEventObserver$UEvent;->get(Ljava/lang/String;)Ljava/lang/String;
    move-result-object v1
    if-eqz v0, :end
    if-eqz v1, :end
    invoke-virtual {v0}, Ljava/lang/String;->length()I
    move-result v2
    add-int/lit8 v2, v2, -0x1
    invoke-virtual {v0, v2}, Ljava/lang/String;->charAt(I)C
    move-result v0
    add-int/lit8 v0, v0, -0x30
    invoke-direct {p0, v0, v1}, Lcom/android/server/Pad3DpAudio;->set(ILjava/lang/String;)V
    :end
    return-void
.end method

# the last of the two ports is stream 0, the one before it stream 1; controller 0 = DisplayPort, 1 = HDMI
.method private declared-synchronized set(ILjava/lang/String;)V
    .registers 10
    monitor-enter p0
    :try_s
    const-string v0, "HDMI=1"
    invoke-virtual {p2, v0}, Ljava/lang/String;->contains(Ljava/lang/CharSequence;)Z
    move-result v1
    const/4 v2, 0x1
    if-nez v1, :state
    const-string v0, "DP=1"
    invoke-virtual {p2, v0}, Ljava/lang/String;->contains(Ljava/lang/CharSequence;)Z
    move-result v2
    :state
    iget v3, p0, Lcom/android/server/Pad3DpAudio;->on:I
    shr-int v4, v3, p1
    and-int/lit8 v4, v4, 0x1
    if-eq v4, v2, :end
    const/4 v5, 0x1
    shl-int/2addr v5, p1
    xor-int/2addr v3, v5
    iput v3, p0, Lcom/android/server/Pad3DpAudio;->on:I
    add-int/lit8 v3, p1, 0x1
    invoke-static {v3}, Lcom/android/server/Pad3DpAudio;->path(I)Ljava/lang/String;
    move-result-object v3
    invoke-static {v3}, Lcom/android/server/Pad3DpAudio;->there(Ljava/lang/String;)Z
    move-result v3
    new-instance v4, Ljava/lang/StringBuilder;
    const-string v5, "controller="
    invoke-direct {v4, v5}, Ljava/lang/StringBuilder;-><init>(Ljava/lang/String;)V
    invoke-virtual {v4, v1}, Ljava/lang/StringBuilder;->append(I)Ljava/lang/StringBuilder;
    const-string v5, ";stream="
    invoke-virtual {v4, v5}, Ljava/lang/StringBuilder;->append(Ljava/lang/String;)Ljava/lang/StringBuilder;
    invoke-virtual {v4, v3}, Ljava/lang/StringBuilder;->append(I)Ljava/lang/StringBuilder;
    invoke-virtual {v4}, Ljava/lang/StringBuilder;->toString()Ljava/lang/String;
    move-result-object v4
    const-string v5, "Pad3DpAudio"
    if-eqz v2, :off
    const-string v3, "monitor sound on "
    goto :log
    :off
    const-string v3, "monitor sound off "
    :log
    invoke-virtual {v3, v4}, Ljava/lang/String;->concat(Ljava/lang/String;)Ljava/lang/String;
    move-result-object v3
    invoke-static {v5, v3}, Landroid/util/Slog;->i(Ljava/lang/String;Ljava/lang/String;)I
    iget-object v3, p0, Lcom/android/server/Pad3DpAudio;->am:Landroid/media/AudioManager;
    const/16 v1, 0x400
    const-string v5, "hdmi"
    invoke-virtual {v3, v1, v2, v4, v5}, Landroid/media/AudioManager;->setWiredDeviceConnectionState(IILjava/lang/String;Ljava/lang/String;)V
    :end
    :try_e
    .catchall {:try_s .. :try_e} :all
    monitor-exit p0
    return-void
    :all
    move-exception v0
    monitor-exit p0
    throw v0
.end method
