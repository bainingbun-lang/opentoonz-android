package org.kde.necessitas.ministro;

public interface IMinistro {
    void requestLoader(IMinistroCallback callback, android.os.Bundle params) throws android.os.RemoteException;

    abstract class Stub extends android.os.Binder implements IMinistro {
        public static IMinistro asInterface(android.os.IBinder binder) {
            return null;
        }
    }
}
