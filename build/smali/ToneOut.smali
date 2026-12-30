.class public LToneOut;
.super Ljava/lang/Object;
# args: usage, performance mode, flags. Plays a 1 kHz, about -39 dBFS 16-bit stereo tone for 14 s; prints the chosen route facts
.method public static main([Ljava/lang/String;)V
    .registers 16
    invoke-static {}, Landroid/os/Looper;->prepareMainLooper()V
    const/4 v0, 0x0
    aget-object v1, p0, v0
    invoke-static {v1}, Ljava/lang/Integer;->parseInt(Ljava/lang/String;)I
    move-result v1
    const/4 v2, 0x1
    aget-object v2, p0, v2
    invoke-static {v2}, Ljava/lang/Integer;->parseInt(Ljava/lang/String;)I
    move-result v2
    const/4 v3, 0x2
    aget-object v3, p0, v3
    invoke-static {v3}, Ljava/lang/Integer;->parseInt(Ljava/lang/String;)I
    move-result v3
    new-instance v4, Landroid/media/AudioAttributes$Builder;
    invoke-direct {v4}, Landroid/media/AudioAttributes$Builder;-><init>()V
    invoke-virtual {v4, v1}, Landroid/media/AudioAttributes$Builder;->setUsage(I)Landroid/media/AudioAttributes$Builder;
    invoke-virtual {v4, v3}, Landroid/media/AudioAttributes$Builder;->setFlags(I)Landroid/media/AudioAttributes$Builder;
    invoke-virtual {v4}, Landroid/media/AudioAttributes$Builder;->build()Landroid/media/AudioAttributes;
    move-result-object v4
    new-instance v5, Landroid/media/AudioFormat$Builder;
    invoke-direct {v5}, Landroid/media/AudioFormat$Builder;-><init>()V
    const v6, 0xbb80
    invoke-virtual {v5, v6}, Landroid/media/AudioFormat$Builder;->setSampleRate(I)Landroid/media/AudioFormat$Builder;
    const/4 v7, 0x2
    invoke-virtual {v5, v7}, Landroid/media/AudioFormat$Builder;->setEncoding(I)Landroid/media/AudioFormat$Builder;
    const/16 v7, 0xc
    invoke-virtual {v5, v7}, Landroid/media/AudioFormat$Builder;->setChannelMask(I)Landroid/media/AudioFormat$Builder;
    invoke-virtual {v5}, Landroid/media/AudioFormat$Builder;->build()Landroid/media/AudioFormat;
    move-result-object v5
    new-instance v7, Landroid/media/AudioTrack$Builder;
    invoke-direct {v7}, Landroid/media/AudioTrack$Builder;-><init>()V
    invoke-virtual {v7, v4}, Landroid/media/AudioTrack$Builder;->setAudioAttributes(Landroid/media/AudioAttributes;)Landroid/media/AudioTrack$Builder;
    invoke-virtual {v7, v5}, Landroid/media/AudioTrack$Builder;->setAudioFormat(Landroid/media/AudioFormat;)Landroid/media/AudioTrack$Builder;
    invoke-virtual {v7, v2}, Landroid/media/AudioTrack$Builder;->setPerformanceMode(I)Landroid/media/AudioTrack$Builder;
    invoke-virtual {v7}, Landroid/media/AudioTrack$Builder;->build()Landroid/media/AudioTrack;
    move-result-object v7
    const/16 v8, 0x12c0
    new-array v9, v8, [S
    const/4 v1, 0x0
    :fill
    div-int/lit8 v2, v1, 0x2
    int-to-double v2, v2
    const-wide v10, 0x3fc0c152382d7365L
    mul-double/2addr v2, v10
    invoke-static {v2, v3}, Ljava/lang/Math;->sin(D)D
    move-result-wide v2
    const-wide v10, 0x4076f00000000000L
    mul-double/2addr v2, v10
    double-to-int v2, v2
    int-to-short v2, v2
    aput-short v2, v9, v1
    add-int/lit8 v1, v1, 0x1
    if-lt v1, v8, :fill
    invoke-virtual {v7}, Landroid/media/AudioTrack;->play()V
    const/4 v1, 0x0
    :loop
    invoke-virtual {v7, v9, v0, v8}, Landroid/media/AudioTrack;->write([SII)I
    move-result v2
    if-lez v2, :done
    add-int/lit8 v1, v1, 0x1
    const/16 v3, 0x118
    if-lt v1, v3, :loop
    :done
    invoke-virtual {v7}, Landroid/media/AudioTrack;->getPerformanceMode()I
    move-result v2
    sget-object v3, Ljava/lang/System;->out:Ljava/io/PrintStream;
    invoke-virtual {v3, v2}, Ljava/io/PrintStream;->println(I)V
    invoke-virtual {v3, v1}, Ljava/io/PrintStream;->println(I)V
    invoke-virtual {v7}, Landroid/media/AudioTrack;->release()V
    invoke-static {v0}, Ljava/lang/System;->exit(I)V
    return-void
.end method
