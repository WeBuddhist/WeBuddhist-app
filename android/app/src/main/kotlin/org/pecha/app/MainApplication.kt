package org.pecha.app

import android.app.Application
import android.content.ComponentName
import android.content.pm.PackageManager
import android.util.Log
import co.ab180.airbridge.flutter.AirbridgeFlutter

class MainApplication : Application() {
    override fun onCreate() {
        super.onCreate()
        restoreLauncherIcon()
        AirbridgeFlutter.initializeSDK(this, BuildConfig.AIRBRIDGE_APP_NAME, BuildConfig.AIRBRIDGE_SDK_TOKEN)
    }

    /**
     * 2.49.0 test builds let ITCC members switch to the LBDFI icon, which
     * disabled the component named MainActivity. Android keeps that across
     * updates, so without this the app would have no launcher icon and could
     * not be opened. An update starts the process on its own: the local
     * notifications receiver in the manifest listens for MY_PACKAGE_REPLACED.
     */
    private fun restoreLauncherIcon() {
        try {
            val launcher = ComponentName(this, MainActivity::class.java)
            val state = packageManager.getComponentEnabledSetting(launcher)
            if (state == PackageManager.COMPONENT_ENABLED_STATE_DISABLED) {
                packageManager.setComponentEnabledSetting(
                    launcher,
                    PackageManager.COMPONENT_ENABLED_STATE_DEFAULT,
                    PackageManager.DONT_KILL_APP
                )
            }
        } catch (e: Exception) {
            Log.w("MainApplication", "Could not restore the launcher icon", e)
        }
    }
}
