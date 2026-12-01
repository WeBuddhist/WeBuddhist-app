package org.pecha.app

import android.app.Activity
import android.app.ActivityOptions
import android.content.Intent
import android.os.Build
import android.os.Bundle
import android.window.SplashScreen

/**
 * What the home-screen icons open (issue #1203). Each icon is an
 * activity-alias of this activity; it hands the launch on to [AppActivity] and
 * closes without drawing anything.
 *
 * Android removes any task whose launch intent names a component that gets
 * disabled. If the icons opened [AppActivity] directly, the running app's task
 * would be named after the icon's alias, and switching icons (which disables
 * that alias) would close the app, even while it was only showing a share
 * sheet, a browser tab or the photo picker. Started from here, the app's task
 * is named after [AppActivity], which is never disabled, so switching icons
 * never touches it. This activity's own task has no affinity and is finished
 * at once, so there is nothing left for Android to remove.
 */
class LauncherActivity : Activity() {

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)

        // Keep everything the launch carried (action, data and extras, e.g. a
        // notification tap opened through the launch intent), but name the app
        // activity itself and start it in the app's own task.
        val launch = Intent(intent).apply {
            setClass(this@LauncherActivity, AppActivity::class.java)
            flags = Intent.FLAG_ACTIVITY_NEW_TASK
        }

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            // Show the icon splash for the app's task too, so the launch looks
            // the same as before this hop existed.
            val options = ActivityOptions.makeBasic()
                .setSplashScreenStyle(SplashScreen.SPLASH_SCREEN_STYLE_ICON)
            startActivity(launch, options.toBundle())
        } else {
            startActivity(launch)
        }
        finish()
        @Suppress("DEPRECATION")
        overridePendingTransition(0, 0)
    }
}
