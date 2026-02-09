package com.wisebite.app

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine

class MainActivity: FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        
        // Setup app monitoring service
        val appMonitoringService = AppMonitoringService(this)
        appMonitoringService.setupChannel(flutterEngine)
    }
}
