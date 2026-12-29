package io.github.pranjalg13.habitree

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.media.AudioManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

/** Tells the app whether the phone is on silent, so that the tree page keeps quiet too. */
class MainActivity : FlutterActivity() {
    private var sound: MethodChannel? = null
    private var listening = false

    private val ringer = object : BroadcastReceiver() {
        override fun onReceive(context: Context, intent: Intent) {
            sound?.invokeMethod("changed", null)
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val audio = getSystemService(Context.AUDIO_SERVICE) as AudioManager
        sound = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "habitree/sound").apply {
            setMethodCallHandler { call, result ->
                if (call.method == "state") {
                    result.success(
                        mapOf(
                            "silent" to (audio.ringerMode != AudioManager.RINGER_MODE_NORMAL),
                            "music" to audio.isMusicActive,
                            "volumeOff" to (audio.getStreamVolume(AudioManager.STREAM_MUSIC) == 0),
                        ),
                    )
                } else {
                    result.notImplemented()
                }
            }
        }
    }

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        sound?.setMethodCallHandler(null)
        sound = null
        super.cleanUpFlutterEngine(flutterEngine)
    }

    override fun onStart() {
        super.onStart()
        // Only the system can send this one, so the receiver needs no export flag.
        registerReceiver(ringer, IntentFilter(AudioManager.RINGER_MODE_CHANGED_ACTION))
        listening = true
    }

    override fun onStop() {
        if (listening) unregisterReceiver(ringer)
        listening = false
        super.onStop()
    }
}
