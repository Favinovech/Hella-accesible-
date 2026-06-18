package com.example.huella_sonora

import android.view.KeyEvent
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel

class MainActivity: FlutterActivity() {
    private val volumeButtonChannel = "huella_sonora/volume_button"
    private var volumeEventSink: EventChannel.EventSink? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        EventChannel(flutterEngine.dartExecutor.binaryMessenger, volumeButtonChannel)
            .setStreamHandler(object : EventChannel.StreamHandler {
                override fun onListen(arguments: Any?, sink: EventChannel.EventSink?) {
                    volumeEventSink = sink
                }
                override fun onCancel(arguments: Any?) {
                    volumeEventSink = null
                }
            })
    }

    // Cada pulsación de bajar volumen se reenvía a Flutter en lugar de
    // bajar el volumen del sistema. El lado Dart (VolumeButtonService)
    // decide si dos pulsaciones seguidas activan el asistente de voz.
    override fun onKeyDown(keyCode: Int, event: KeyEvent): Boolean {
        if (keyCode == KeyEvent.KEYCODE_VOLUME_DOWN) {
            volumeEventSink?.success("volume_down")
            return true
        }
        return super.onKeyDown(keyCode, event)
    }
}
