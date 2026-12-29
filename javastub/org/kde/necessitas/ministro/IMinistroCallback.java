package org.kde.necessitas.ministro;

public interface IMinistroCallback {
    void loaderReady(android.os.Bundle params) throws android.os.RemoteException;

    abstract class Stub extends android.os.Binder implements IMinistroCallback {
    }
}
