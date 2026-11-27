package com.basira.basira_ai

import android.content.ComponentName
import android.content.Intent
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private var sound: SoundMonitor? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "basira/native").setMethodCallHandler { call, result ->
            when (call.method) {
                "soundStart" -> {
                    if (sound == null) sound = SoundMonitor(applicationContext)
                    result.success(sound!!.start())
                }
                "soundStop" -> {
                    sound?.stop()
                    result.success(true)
                }
                "soundLast" -> result.success(sound?.last ?: "")
                "notifications" -> result.success(BasiraNotifService.snapshot())
                "accEnabled" -> result.success(BasiraAccService.instance != null)
                "notifEnabled" -> {
                    val flat = Settings.Secure.getString(contentResolver, "enabled_notification_listeners") ?: ""
                    result.success(flat.contains(packageName))
                }
                "screenText" -> result.success(BasiraAccService.instance?.screenText())
                "clickText" -> result.success(BasiraAccService.instance?.clickText(call.argument<String>("text") ?: "") ?: false)
                "global" -> result.success(BasiraAccService.instance?.global(call.argument<String>("kind") ?: "") ?: false)
                "scroll" -> result.success(BasiraAccService.instance?.scroll(call.argument<Boolean>("forward") ?: true) ?: false)
                "openAccSettings" -> {
                    startActivity(Intent(Settings.ACTION_ACCESSIBILITY_SETTINGS).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
                    result.success(true)
                }
                "openNotifSettings" -> {
                    startActivity(Intent("android.settings.ACTION_NOTIFICATION_LISTENER_SETTINGS").addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
                    result.success(true)
                }
                else -> result.notImplemented()
            }
        }
    }
}
