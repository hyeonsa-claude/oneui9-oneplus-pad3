.class public LAudioLoop;
.super Landroid/content/ContextWrapper;
.method public constructor <init>(Landroid/content/Context;)V
    .registers 2
    invoke-direct {p0, p1}, Landroid/content/ContextWrapper;-><init>(Landroid/content/Context;)V
    return-void
.end method
.method public getOpPackageName()Ljava/lang/String;
    .registers 2
    const-string v0, "com.android.shell"
    return-object v0
.end method
.method public getAttributionSource()Landroid/content/AttributionSource;
    .registers 3
    new-instance v0, Landroid/content/AttributionSource$Builder;
    const/16 v1, 0x7d0
    invoke-direct {v0, v1}, Landroid/content/AttributionSource$Builder;-><init>(I)V
    const-string v1, "com.android.shell"
    invoke-virtual {v0, v1}, Landroid/content/AttributionSource$Builder;->setPackageName(Ljava/lang/String;)Landroid/content/AttributionSource$Builder;
    invoke-virtual {v0}, Landroid/content/AttributionSource$Builder;->build()Landroid/content/AttributionSource;
    move-result-object v0
    return-object v0
.end method
# args: wav to play, raw output file. Plays through the speaker while recording the microphone (48 kHz mono s16, 6 s).
.method public static main([Ljava/lang/String;)V
    .registers 14
    invoke-static {}, Landroid/os/Looper;->prepareMainLooper()V
    invoke-static {}, Landroid/app/ActivityThread;->systemMain()Landroid/app/ActivityThread;
    move-result-object v0
    invoke-virtual {v0}, Landroid/app/ActivityThread;->getSystemContext()Landroid/app/ContextImpl;
    move-result-object v0
    const-string v1, "com.android.shell"
    const/4 v2, 0x0
    invoke-virtual {v0, v1, v2}, Landroid/content/Context;->createPackageContext(Ljava/lang/String;I)Landroid/content/Context;
    move-result-object v0
    new-instance v3, LAudioLoop;
    invoke-direct {v3, v0}, LAudioLoop;-><init>(Landroid/content/Context;)V
    move-object v0, v3
    new-instance v3, Landroid/media/AudioRecord$Builder;
    invoke-direct {v3}, Landroid/media/AudioRecord$Builder;-><init>()V
    invoke-virtual {v3, v0}, Landroid/media/AudioRecord$Builder;->setContext(Landroid/content/Context;)Landroid/media/AudioRecord$Builder;
    const/16 v4, 0x1
    invoke-virtual {v3, v4}, Landroid/media/AudioRecord$Builder;->setAudioSource(I)Landroid/media/AudioRecord$Builder;
    new-instance v5, Landroid/media/AudioFormat$Builder;
    invoke-direct {v5}, Landroid/media/AudioFormat$Builder;-><init>()V
    const v6, 0xbb80
    invoke-virtual {v5, v6}, Landroid/media/AudioFormat$Builder;->setSampleRate(I)Landroid/media/AudioFormat$Builder;
    const/4 v6, 0x2
    invoke-virtual {v5, v6}, Landroid/media/AudioFormat$Builder;->setEncoding(I)Landroid/media/AudioFormat$Builder;
    const/16 v6, 0x10
    invoke-virtual {v5, v6}, Landroid/media/AudioFormat$Builder;->setChannelMask(I)Landroid/media/AudioFormat$Builder;
    invoke-virtual {v5}, Landroid/media/AudioFormat$Builder;->build()Landroid/media/AudioFormat;
    move-result-object v5
    invoke-virtual {v3, v5}, Landroid/media/AudioRecord$Builder;->setAudioFormat(Landroid/media/AudioFormat;)Landroid/media/AudioRecord$Builder;
    invoke-virtual {v3}, Landroid/media/AudioRecord$Builder;->build()Landroid/media/AudioRecord;
    move-result-object v3
    invoke-virtual {v3}, Landroid/media/AudioRecord;->startRecording()V
    new-instance v5, Ljava/io/FileOutputStream;
    const/4 v6, 0x1
    aget-object v6, p0, v6
    invoke-direct {v5, v6}, Ljava/io/FileOutputStream;-><init>(Ljava/lang/String;)V
    const/16 v6, 0x2580
    new-array v7, v6, [B
    const/4 v8, 0x0
    :loop
    invoke-virtual {v3, v7, v2, v6}, Landroid/media/AudioRecord;->read([BII)I
    move-result v9
    if-lez v9, :done
    invoke-virtual {v5, v7, v2, v9}, Ljava/io/FileOutputStream;->write([BII)V
    add-int/2addr v8, v9
    const v10, 0xafc80
    if-lt v8, v10, :loop
    :done
    invoke-virtual {v5}, Ljava/io/FileOutputStream;->close()V
    sget-object v0, Ljava/lang/System;->out:Ljava/io/PrintStream;
    invoke-virtual {v0, v8}, Ljava/io/PrintStream;->println(I)V
    invoke-static {v2}, Ljava/lang/System;->exit(I)V
    return-void
.end method
