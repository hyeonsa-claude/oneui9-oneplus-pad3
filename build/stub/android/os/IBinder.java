package android.os; public interface IBinder { boolean isBinderAlive(); boolean transact(int c, Parcel d, Parcel r, int f) throws RemoteException; }
