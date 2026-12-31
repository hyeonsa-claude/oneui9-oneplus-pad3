# BtConn <type> <state 1|0> <format> <address>: register a made-up Bluetooth, USB or other device with the audio policy. No link, no sound; prints the policy's answer (0 = accepted)
.class public LBtConn;
.super Ljava/lang/Object;
.method public static main([Ljava/lang/String;)V
    .registers 7
    const/4 v0, 0x0
    aget-object v1, p0, v0
    invoke-static {v1}, Ljava/lang/Integer;->decode(Ljava/lang/String;)Ljava/lang/Integer;
    move-result-object v1
    invoke-virtual {v1}, Ljava/lang/Integer;->intValue()I
    move-result v1
    const/4 v0, 0x1
    aget-object v2, p0, v0
    invoke-static {v2}, Ljava/lang/Integer;->parseInt(Ljava/lang/String;)I
    move-result v2
    const/4 v0, 0x2
    aget-object v3, p0, v0
    invoke-static {v3}, Ljava/lang/Integer;->decode(Ljava/lang/String;)Ljava/lang/Integer;
    move-result-object v3
    invoke-virtual {v3}, Ljava/lang/Integer;->intValue()I
    move-result v3
    new-instance v4, Landroid/media/AudioDeviceAttributes;
    const/4 v0, 0x3
    aget-object v0, p0, v0
    const-string v5, "test"
    invoke-direct {v4, v1, v0, v5}, Landroid/media/AudioDeviceAttributes;-><init>(ILjava/lang/String;Ljava/lang/String;)V
    const/4 v0, 0x0
    invoke-static {v4, v2, v3, v0}, Landroid/media/AudioSystem;->setDeviceConnectionState(Landroid/media/AudioDeviceAttributes;IIZ)I
    move-result v0
    sget-object v1, Ljava/lang/System;->out:Ljava/io/PrintStream;
    invoke-virtual {v1, v0}, Ljava/io/PrintStream;->println(I)V
    return-void
.end method
