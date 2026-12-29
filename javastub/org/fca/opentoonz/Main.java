package org.fca.opentoonz;

public class Main extends org.qtproject.qt5.android.bindings.QtActivity {
    @Override
    public void onCreate(android.os.Bundle state) {
        android.util.DisplayMetrics screen = new android.util.DisplayMetrics();
        getWindowManager().getDefaultDisplay().getRealMetrics(screen);
        // a desktop interface: lay it out as if the short side had at least 720 lines
        float scale = Math.min(screen.widthPixels, screen.heightPixels) / 720f / screen.density;
        ENVIRONMENT_VARIABLES += "\tQT_SCALE_FACTOR=" + scale;
        super.onCreate(state);
        askForFiles();
    }

    private void askForFiles() {
        if (getPreferences(0).getBoolean("asked", false)) return;
        getPreferences(0).edit().putBoolean("asked", true).apply();
        if (android.os.Build.VERSION.SDK_INT < 30)
            requestPermissions(new String[] {"android.permission.WRITE_EXTERNAL_STORAGE"}, 1);
        else if (!android.os.Environment.isExternalStorageManager())
            startActivity(new android.content.Intent("android.settings.MANAGE_APP_ALL_FILES_ACCESS_PERMISSION",
                    android.net.Uri.parse("package:" + getPackageName())));
    }
}
