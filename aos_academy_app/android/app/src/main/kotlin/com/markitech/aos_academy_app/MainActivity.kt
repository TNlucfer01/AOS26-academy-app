package com.markitech.aos_academy_app

import android.app.NotificationManager
import android.content.Intent
import android.os.Bundle
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val savedFiles = SavedFiles(this)

    override fun onCreate(savedInstanceState: Bundle?) {
        // Android starts a closed app again with the old intent. If an alert opened it
        // the first time, Firebase would report that alert as pressed once more.
        val fromHistory = intent.flags and Intent.FLAG_ACTIVITY_LAUNCHED_FROM_HISTORY != 0
        if (fromHistory || savedInstanceState != null) intent.replaceExtras(null as Bundle?)
        super.onCreate(savedInstanceState)
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        // Called by lib/data/services/phone_alert_service.dart. Firebase can't do this.
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "aos26/alerts")
            .setMethodCallHandler { call, result ->
                if (call.method == "clearShown") {
                    getSystemService(NotificationManager::class.java).cancelAll()
                    result.success(null)
                } else {
                    result.notImplemented()
                }
            }
        // Called by lib/data/services/file_save_service.dart.
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "aos26/files")
            .setMethodCallHandler(savedFiles::onCall)
    }

    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        if (!savedFiles.onPlaceChosen(requestCode, resultCode, data)) {
            super.onActivityResult(requestCode, resultCode, data)
        }
    }
}
