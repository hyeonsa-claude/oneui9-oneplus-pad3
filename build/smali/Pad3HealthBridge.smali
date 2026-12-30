.class public final Lcom/android/server/health/Pad3HealthBridge;
.super Landroid/os/Binder;
.implements Landroid/os/IInterface;

# Feeds the standard IHealth HAL into Samsung's BatteryService when ISehHealth does not exist.
.field static sBridge:Lcom/android/server/health/Pad3HealthBridge;
.field final mCb:Lcom/android/server/BatteryService$$ExternalSyntheticLambda11;

.method public constructor <init>(Lcom/android/server/BatteryService$$ExternalSyntheticLambda11;)V
    .registers 3
    invoke-direct {p0}, Landroid/os/Binder;-><init>()V
    iput-object p1, p0, Lcom/android/server/health/Pad3HealthBridge;->mCb:Lcom/android/server/BatteryService$$ExternalSyntheticLambda11;
    invoke-virtual {p0}, Landroid/os/Binder;->markVintfStability()V
    const-string v0, "android.hardware.health.IHealthInfoCallback"
    invoke-virtual {p0, p0, v0}, Landroid/os/Binder;->attachInterface(Landroid/os/IInterface;Ljava/lang/String;)V
    return-void
.end method

.method public asBinder()Landroid/os/IBinder;
    .registers 1
    return-object p0
.end method

.method public static start(Lcom/android/server/BatteryService$$ExternalSyntheticLambda11;)V
    .registers 8
    const-string v0, "Pad3HealthBridge"
    :try_start
    const-string v1, "android.hardware.health.IHealth/default"
    invoke-static {v1}, Landroid/os/ServiceManager;->waitForDeclaredService(Ljava/lang/String;)Landroid/os/IBinder;
    move-result-object v1
    if-nez v1, :have
    const-string v2, "no IHealth service"
    invoke-static {v0, v2}, Landroid/util/Slog;->e(Ljava/lang/String;Ljava/lang/String;)I
    return-void
    :have
    invoke-static {v1}, Landroid/os/Binder;->allowBlocking(Landroid/os/IBinder;)Landroid/os/IBinder;
    move-result-object v1
    new-instance v2, Lcom/android/server/health/Pad3HealthBridge;
    invoke-direct {v2, p0}, Lcom/android/server/health/Pad3HealthBridge;-><init>(Lcom/android/server/BatteryService$$ExternalSyntheticLambda11;)V
    sput-object v2, Lcom/android/server/health/Pad3HealthBridge;->sBridge:Lcom/android/server/health/Pad3HealthBridge;
    const-string v3, "android.hardware.health.IHealth"
    invoke-static {v1}, Landroid/os/Parcel;->obtain(Landroid/os/IBinder;)Landroid/os/Parcel;
    move-result-object v4
    invoke-static {}, Landroid/os/Parcel;->obtain()Landroid/os/Parcel;
    move-result-object v5
    invoke-virtual {v4, v3}, Landroid/os/Parcel;->writeInterfaceToken(Ljava/lang/String;)V
    invoke-virtual {v4, v2}, Landroid/os/Parcel;->writeStrongBinder(Landroid/os/IBinder;)V
    const/4 v2, 0x1
    const/4 v6, 0x0
    invoke-interface {v1, v2, v4, v5, v6}, Landroid/os/IBinder;->transact(ILandroid/os/Parcel;Landroid/os/Parcel;I)Z
    invoke-virtual {v5}, Landroid/os/Parcel;->readException()V
    invoke-static {v1}, Landroid/os/Parcel;->obtain(Landroid/os/IBinder;)Landroid/os/Parcel;
    move-result-object v4
    invoke-static {}, Landroid/os/Parcel;->obtain()Landroid/os/Parcel;
    move-result-object v5
    invoke-virtual {v4, v3}, Landroid/os/Parcel;->writeInterfaceToken(Ljava/lang/String;)V
    const/4 v2, 0x3
    invoke-interface {v1, v2, v4, v5, v6}, Landroid/os/IBinder;->transact(ILandroid/os/Parcel;Landroid/os/Parcel;I)Z
    invoke-virtual {v5}, Landroid/os/Parcel;->readException()V
    const-string v2, "registered with IHealth"
    invoke-static {v0, v2}, Landroid/util/Slog;->i(Ljava/lang/String;Ljava/lang/String;)I
    :try_end
    .catch Ljava/lang/Exception; {:try_start .. :try_end} :err
    return-void
    :err
    move-exception v1
    const-string v2, "cannot register"
    invoke-static {v0, v2, v1}, Landroid/util/Slog;->e(Ljava/lang/String;Ljava/lang/String;Ljava/lang/Throwable;)I
    return-void
.end method

.method public final onTransact(ILandroid/os/Parcel;Landroid/os/Parcel;I)Z
    .registers 11
    const/4 v1, 0x1
    const v0, 0xffffff
    if-ne p1, v0, :not_ver
    invoke-virtual {p3}, Landroid/os/Parcel;->writeNoException()V
    const/4 v0, 0x3
    invoke-virtual {p3, v0}, Landroid/os/Parcel;->writeInt(I)V
    return v1
    :not_ver
    const v0, 0xfffffe
    if-ne p1, v0, :not_hash
    invoke-virtual {p3}, Landroid/os/Parcel;->writeNoException()V
    const-string v0, "notfrozen"
    invoke-virtual {p3, v0}, Landroid/os/Parcel;->writeString(Ljava/lang/String;)V
    return v1
    :not_hash
    if-eq p1, v1, :info
    invoke-super {p0, p1, p2, p3, p4}, Landroid/os/Binder;->onTransact(ILandroid/os/Parcel;Landroid/os/Parcel;I)Z
    move-result v0
    return v0
    :info
    const-string v0, "android.hardware.health.IHealthInfoCallback"
    invoke-virtual {p2, v0}, Landroid/os/Parcel;->enforceInterface(Ljava/lang/String;)V
    sget-object v0, Landroid/hardware/health/HealthInfo;->CREATOR:Landroid/os/Parcelable$Creator;
    invoke-virtual {p2, v0}, Landroid/os/Parcel;->readTypedObject(Landroid/os/Parcelable$Creator;)Ljava/lang/Object;
    move-result-object v0
    check-cast v0, Landroid/hardware/health/HealthInfo;
    if-nez v0, :ok
    return v1
    :ok
    new-instance v2, Lvendor/samsung/hardware/health/SehHealthInfo;
    invoke-direct {v2}, Lvendor/samsung/hardware/health/SehHealthInfo;-><init>()V
    iput-object v0, v2, Lvendor/samsung/hardware/health/SehHealthInfo;->aospHealthInfo:Landroid/hardware/health/HealthInfo;
    iget v3, v0, Landroid/hardware/health/HealthInfo;->batteryCurrentMicroamps:I
    div-int/lit16 v3, v3, 0x3e8
    iput v3, v2, Lvendor/samsung/hardware/health/SehHealthInfo;->batteryCurrentNow:I
    # Samsung cable types: 1 none, 3 mains, 4 usb, 10 wireless
    const/4 v3, 0x1
    iget-boolean v4, v0, Landroid/hardware/health/HealthInfo;->chargerWirelessOnline:Z
    if-eqz v4, :no_wl
    const/16 v3, 0xa
    :no_wl
    iget-boolean v4, v0, Landroid/hardware/health/HealthInfo;->chargerUsbOnline:Z
    if-eqz v4, :no_usb
    const/4 v3, 0x4
    :no_usb
    iget-boolean v4, v0, Landroid/hardware/health/HealthInfo;->chargerAcOnline:Z
    if-eqz v4, :no_ac
    const/4 v3, 0x3
    :no_ac
    iput v3, v2, Lvendor/samsung/hardware/health/SehHealthInfo;->batteryOnline:I
    iget-object v3, p0, Lcom/android/server/health/Pad3HealthBridge;->mCb:Lcom/android/server/BatteryService$$ExternalSyntheticLambda11;
    invoke-virtual {v3, v2}, Lcom/android/server/BatteryService$$ExternalSyntheticLambda11;->update(Lvendor/samsung/hardware/health/SehHealthInfo;)V
    return v1
.end method
