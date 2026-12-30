.class public LTone;
.super Ljava/lang/Object;
# Tone <stream> <ms> : continuous 425 Hz supervisory dial tone through the low latency output
.method public static main([Ljava/lang/String;)V
    .registers 6
    const/4 v0, 0x0
    aget-object v1, p0, v0
    invoke-static {v1}, Ljava/lang/Integer;->parseInt(Ljava/lang/String;)I
    move-result v1
    new-instance v2, Landroid/media/ToneGenerator;
    const/16 v3, 0x50
    invoke-direct {v2, v1, v3}, Landroid/media/ToneGenerator;-><init>(II)V
    const/16 v3, 0x10
    invoke-virtual {v2, v3}, Landroid/media/ToneGenerator;->startTone(I)Z
    move-result v1
    sget-object v3, Ljava/lang/System;->out:Ljava/io/PrintStream;
    invoke-virtual {v3, v1}, Ljava/io/PrintStream;->println(Z)V
    const/4 v0, 0x1
    aget-object v1, p0, v0
    invoke-static {v1}, Ljava/lang/Long;->parseLong(Ljava/lang/String;)J
    move-result-wide v0
    invoke-static {v0, v1}, Ljava/lang/Thread;->sleep(J)V
    invoke-virtual {v2}, Landroid/media/ToneGenerator;->release()V
    return-void
.end method
