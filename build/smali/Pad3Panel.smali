.class public final Lcom/android/server/display/Pad3Panel;
.super Ljava/lang/Object;

.field private static final T:[F

.method static constructor <clinit>()V
    .registers 1
    const/16 v0, 0x1c9
    new-array v0, v0, [F
    fill-array-data v0, :table
    sput-object v0, Lcom/android/server/display/Pad3Panel;->T:[F
    return-void
    :table
    .array-data 4
#TABLE#
    .end array-data
.end method

# brightness 0..1 in steps of 1/456 -> panel level 0..1; anything else (off = -1, NaN) is passed on
.method public static level(F)F
    .registers 6
    const/4 v0, 0x0
    cmpl-float v0, p0, v0
    if-ltz v0, :same
    const/high16 v0, 0x3f800000
    cmpl-float v0, p0, v0
    if-gtz v0, :same
    const/high16 v0, 0x43e40000
    mul-float/2addr v0, p0
    float-to-int v1, v0
    sget-object v2, Lcom/android/server/display/Pad3Panel;->T:[F
    const/16 v3, 0x1c8
    if-ge v1, v3, :top
    int-to-float v3, v1
    sub-float/2addr v0, v3
    aget v3, v2, v1
    add-int/lit8 v1, v1, 0x1
    aget v1, v2, v1
    sub-float/2addr v1, v3
    mul-float/2addr v1, v0
    add-float/2addr v3, v1
    return v3
    :top
    aget p0, v2, v3
    :same
    return p0
.end method
