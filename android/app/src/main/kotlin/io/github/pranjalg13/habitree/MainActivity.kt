package io.github.pranjalg13.habitree

import android.app.NotificationManager
import android.content.Context
import android.media.AudioManager
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

/** Tells the app whether the phone wants quiet, so that the tree page keeps quiet too. */
class MainActivity : FlutterActivity() {
    private var sound: MethodChannel? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val audio = getSystemService(Context.AUDIO_SERVICE) as AudioManager
        sound = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "habitree/sound").apply {
            setMethodCallHandler { call, result ->
                if (call.method == "state") {
                    result.success(
                        mapOf(
                            "silent" to (ringerMode(audio) != AudioManager.RINGER_MODE_NORMAL),
                            "blocked" to mediaBlocked(),
                            "volumeOff" to (audio.getStreamVolume(AudioManager.STREAM_MUSIC) == 0),
                        ),
                    )
                } else {
                    result.notImplemented()
                }
            }
        }
    }

    /**
     * How the person set the ringer. During Do Not Disturb, AudioManager reports silent
     * whatever the ringer is, so this reads the setting itself.
     */
    private fun ringerMode(audio: AudioManager) =
        Settings.Global.getInt(contentResolver, Settings.Global.MODE_RINGER, audio.ringerMode)

    /** Whether Do Not Disturb is at a level that lets no media through. */
    private fun mediaBlocked(): Boolean {
        val notifications =
            getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        return when (notifications.currentInterruptionFilter) {
            NotificationManager.INTERRUPTION_FILTER_NONE,
            NotificationManager.INTERRUPTION_FILTER_ALARMS -> true
            else -> false
        }
    }

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        sound?.setMethodCallHandler(null)
        sound = null
        super.cleanUpFlutterEngine(flutterEngine)
    }
}
