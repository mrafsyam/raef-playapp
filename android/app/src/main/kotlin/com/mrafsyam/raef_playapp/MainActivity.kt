package com.mrafsyam.raef_playapp

import android.content.Context
import android.media.AudioManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    // The book reader's volume buttons set the phone's media volume, so the
    // reading voice can be made louder without the side buttons.
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "raef/volume").setMethodCallHandler { call, result ->
            val am = getSystemService(Context.AUDIO_SERVICE) as AudioManager
            val max = am.getStreamMaxVolume(AudioManager.STREAM_MUSIC)
            when (call.method) {
                "get" -> result.success(listOf(am.getStreamVolume(AudioManager.STREAM_MUSIC), max))
                "set" -> {
                    val v = (call.arguments as Int).coerceIn(0, max)
                    try {
                        am.setStreamVolume(AudioManager.STREAM_MUSIC, v, 0)
                    } catch (e: SecurityException) {
                        // Do Not Disturb can refuse it; the level stays as it was.
                    }
                    result.success(listOf(am.getStreamVolume(AudioManager.STREAM_MUSIC), max))
                }
                else -> result.notImplemented()
            }
        }
    }
}
