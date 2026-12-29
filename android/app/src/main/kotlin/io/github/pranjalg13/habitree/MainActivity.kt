package io.github.pranjalg13.habitree

import android.app.Activity
import android.app.NotificationManager
import android.content.Context
import android.content.Intent
import android.media.AudioManager
import android.provider.DocumentsContract
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File

/** Tells the app whether the phone wants quiet, and saves an export where the person likes. */
class MainActivity : FlutterActivity() {
    private var sound: MethodChannel? = null
    private var files: MethodChannel? = null
    private var saving: MethodChannel.Result? = null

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
        files = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "habitree/files").apply {
            setMethodCallHandler { call, result ->
                if (call.method == "save") {
                    askWhereToSave(call.arguments as String, result)
                } else {
                    result.notImplemented()
                }
            }
        }
    }

    /** Opens Android's "save as" screen. What to save is waiting in [export]. */
    private fun askWhereToSave(name: String, result: MethodChannel.Result) {
        if (saving != null) return result.error("busy", "Already saving", null)
        val ask =
            Intent(Intent.ACTION_CREATE_DOCUMENT)
                .addCategory(Intent.CATEGORY_OPENABLE)
                .setType("application/json")
                .putExtra(Intent.EXTRA_TITLE, name)
        saving = result
        try {
            startActivityForResult(ask, SAVE)
        } catch (e: Exception) {
            saving = null
            result.error("save", e.toString(), null)
        }
    }

    private val export get() = File(cacheDir, "export.json")

    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode != SAVE) return
        // Null if Android closed the app behind that screen. The file is saved all the same.
        val answer = saving
        saving = null
        val place = data?.data
        if (resultCode != Activity.RESULT_OK || place == null) {
            export.delete()
            answer?.success(false)
            return
        }
        val main = android.os.Handler(mainLooper)
        Thread {
            val failure =
                runCatching {
                    contentResolver.openOutputStream(place, "wt")!!.use { to ->
                        export.inputStream().use { it.copyTo(to) }
                    }
                }.exceptionOrNull()
            // Half a file would look like a good one.
            if (failure != null) {
                runCatching { DocumentsContract.deleteDocument(contentResolver, place) }
            }
            export.delete()
            main.post {
                if (failure == null) answer?.success(true)
                else answer?.error("save", failure.toString(), null)
            }
        }.start()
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
        files?.setMethodCallHandler(null)
        files = null
        super.cleanUpFlutterEngine(flutterEngine)
    }

    private companion object {
        const val SAVE = 4301
    }
}
