package ai.skypilot.mobile

import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.content.pm.PackageManager
import android.hardware.camera2.CameraCharacteristics
import android.hardware.camera2.CameraManager
import android.media.AudioManager
import android.net.Uri
import android.os.BatteryManager
import android.os.Build
import android.provider.AlarmClock
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val channelName = "ai.skypilot.mobile/device"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
            .setMethodCallHandler { call, result ->
                try {
                    when (call.method) {
                        "listInstalledApps" -> result.success(listInstalledApps())
                        "openApp" -> {
                            val name = call.argument<String>("name") ?: ""
                            result.success(openApp(name))
                        }
                        "openWhatsAppChat" -> {
                            val phone = call.argument<String>("phone") ?: ""
                            val message = call.argument<String>("message") ?: ""
                            result.success(openWhatsAppChat(phone, message))
                        }
                        "dialNumber" -> {
                            val phone = call.argument<String>("phone") ?: ""
                            result.success(dialNumber(phone))
                        }
                        "sendSmsDraft" -> {
                            val phone = call.argument<String>("phone") ?: ""
                            val body = call.argument<String>("body") ?: ""
                            result.success(sendSmsDraft(phone, body))
                        }
                        "sendEmailDraft" -> {
                            val to = call.argument<String>("to") ?: ""
                            val subject = call.argument<String>("subject") ?: ""
                            val body = call.argument<String>("body") ?: ""
                            result.success(sendEmailDraft(to, subject, body))
                        }
                        "setAlarm" -> {
                            val hour = call.argument<Int>("hour") ?: 7
                            val minute = call.argument<Int>("minute") ?: 0
                            val label = call.argument<String>("label") ?: "SKYPILOT Alarm"
                            result.success(setAlarm(hour, minute, label))
                        }
                        "setTimer" -> {
                            val seconds = call.argument<Int>("seconds") ?: 60
                            val label = call.argument<String>("label") ?: "SKYPILOT Timer"
                            result.success(setTimer(seconds, label))
                        }
                        "openMaps" -> {
                            val query = call.argument<String>("query") ?: ""
                            result.success(openMaps(query))
                        }
                        "openSystemPanel" -> {
                            val panel = call.argument<String>("panel") ?: "settings"
                            result.success(openSystemPanel(panel))
                        }
                        "adjustVolume" -> {
                            val action = call.argument<String>("action") ?: "up"
                            result.success(adjustVolume(action))
                        }
                        "setFlashlight" -> {
                            val enabled = call.argument<Boolean>("enabled") ?: false
                            result.success(setFlashlight(enabled))
                        }
                        "getBatteryInfo" -> result.success(getBatteryInfo())

                        // Level 2 — Opt-in Accessibility Service
                        "isAccessibilityEnabled" -> result.success(SkyPilotAccessibilityService.isEnabled)
                        "openAccessibilitySettings" -> {
                            val intent = Intent(Settings.ACTION_ACCESSIBILITY_SETTINGS).apply {
                                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                            }
                            startActivity(intent)
                            result.success(true)
                        }
                        "accessibilityPerformGlobal" -> {
                            val svc = SkyPilotAccessibilityService.instance
                            val action = call.argument<String>("action") ?: ""
                            result.success(svc?.performGlobal(action) ?: false)
                        }
                        "accessibilityScroll" -> {
                            val svc = SkyPilotAccessibilityService.instance
                            val dir = call.argument<String>("direction") ?: "down"
                            result.success(svc?.scroll(dir) ?: false)
                        }
                        "accessibilityGetScreenElements" -> {
                            val svc = SkyPilotAccessibilityService.instance
                            result.success(svc?.readScreenElements() ?: emptyList<Map<String, Any>>())
                        }
                        "accessibilityClickText" -> {
                            val svc = SkyPilotAccessibilityService.instance
                            val text = call.argument<String>("text") ?: ""
                            result.success(svc?.clickByText(text) ?: false)
                        }
                        "accessibilityTypeText" -> {
                            val svc = SkyPilotAccessibilityService.instance
                            val text = call.argument<String>("text") ?: ""
                            result.success(svc?.typeIntoFocused(text) ?: false)
                        }
                        else -> result.notImplemented()
                    }
                } catch (e: Exception) {
                    result.error("DEVICE_ERROR", e.message ?: "Unknown device error", null)
                }
            }
    }

    private fun getLaunchableApps(): List<Triple<String, String, Intent?>> {
        val pm = packageManager
        val mainIntent = Intent(Intent.ACTION_MAIN, null).apply {
            addCategory(Intent.CATEGORY_LAUNCHER)
        }
        val infos = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            pm.queryIntentActivities(mainIntent, PackageManager.ResolveInfoFlags.of(0))
        } else {
            @Suppress("DEPRECATION")
            pm.queryIntentActivities(mainIntent, 0)
        }
        return infos.map { ri ->
            val label = ri.loadLabel(pm).toString()
            val pkg = ri.activityInfo.packageName
            val launch = pm.getLaunchIntentForPackage(pkg)
            Triple(label, pkg, launch)
        }.sortedBy { it.first.lowercase() }
    }

    private fun listInstalledApps(): List<Map<String, String>> {
        return getLaunchableApps()
            .filter { it.second != packageName }
            .distinctBy { it.second }
            .map { mapOf("label" to it.first, "package" to it.second) }
    }

    private fun openApp(rawName: String): Map<String, Any> {
        val query = rawName.trim().lowercase()
        if (query.isEmpty()) return mapOf("ok" to false, "message" to "App name is empty.")

        val aliases = mapOf(
            "whatsapp" to "com.whatsapp",
            "whatsapp business" to "com.whatsapp.w4b",
            "youtube" to "com.google.android.youtube",
            "chrome" to "com.android.chrome",
            "instagram" to "com.instagram.android",
            "spotify" to "com.spotify.music",
            "telegram" to "org.telegram.messenger",
            "maps" to "com.google.android.apps.maps",
            "google maps" to "com.google.android.apps.maps",
            "gmail" to "com.google.android.gm",
            "play store" to "com.android.vending",
            "settings" to "com.android.settings",
            "files" to "com.google.android.apps.nbu.files",
        )

        val directPkg = aliases[query]
        if (directPkg != null) {
            val intent = packageManager.getLaunchIntentForPackage(directPkg)
            if (intent != null) {
                intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                startActivity(intent)
                return mapOf("ok" to true, "message" to "Opened $rawName.")
            }
        }

        if (query == "settings") {
            startActivity(Intent(Settings.ACTION_SETTINGS).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
            return mapOf("ok" to true, "message" to "Opened Settings.")
        }

        val apps = getLaunchableApps().filter { it.second != packageName }
        val match = apps.firstOrNull { it.first.lowercase() == query || it.second.lowercase() == query }
            ?: apps.firstOrNull { it.first.lowercase().contains(query) || it.second.lowercase().contains(query) }

        return if (match != null && match.third != null) {
            match.third!!.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            startActivity(match.third)
            mapOf("ok" to true, "message" to "Opened ${match.first}.")
        } else {
            mapOf("ok" to false, "message" to "Could not find an installed app matching '$rawName'.")
        }
    }

    private fun openWhatsAppChat(phone: String, message: String): Map<String, Any> {
        val cleanPhone = phone.replace(Regex("[^0-9+]"), "")
        val encoded = Uri.encode(message)
        val url = if (cleanPhone.isNotEmpty()) {
            "https://wa.me/$cleanPhone?text=$encoded"
        } else {
            "https://api.whatsapp.com/send?text=$encoded"
        }
        val intent = Intent(Intent.ACTION_VIEW, Uri.parse(url)).apply {
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        }
        startActivity(intent)
        return mapOf("ok" to true, "message" to "Opened WhatsApp draft. Tap Send to confirm.")
    }

    private fun dialNumber(phone: String): Map<String, Any> {
        val clean = phone.replace(Regex("[^0-9+*#]"), "")
        val intent = Intent(Intent.ACTION_DIAL, Uri.parse("tel:$clean")).apply {
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        }
        startActivity(intent)
        return mapOf("ok" to true, "message" to "Opened dialer for $clean.")
    }

    private fun sendSmsDraft(phone: String, body: String): Map<String, Any> {
        val intent = Intent(Intent.ACTION_SENDTO, Uri.parse("smsto:${Uri.encode(phone)}")).apply {
            putExtra("sms_body", body)
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        }
        startActivity(intent)
        return mapOf("ok" to true, "message" to "Opened SMS draft. Tap Send to confirm.")
    }

    private fun sendEmailDraft(to: String, subject: String, body: String): Map<String, Any> {
        val intent = Intent(Intent.ACTION_SENDTO, Uri.parse("mailto:${Uri.encode(to)}")).apply {
            putExtra(Intent.EXTRA_SUBJECT, subject)
            putExtra(Intent.EXTRA_TEXT, body)
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        }
        startActivity(intent)
        return mapOf("ok" to true, "message" to "Opened email draft.")
    }

    private fun setAlarm(hour: Int, minute: Int, label: String): Map<String, Any> {
        val intent = Intent(AlarmClock.ACTION_SET_ALARM).apply {
            putExtra(AlarmClock.EXTRA_HOUR, hour.coerceIn(0, 23))
            putExtra(AlarmClock.EXTRA_MINUTES, minute.coerceIn(0, 59))
            putExtra(AlarmClock.EXTRA_MESSAGE, label)
            putExtra(AlarmClock.EXTRA_SKIP_UI, false)
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        }
        startActivity(intent)
        return mapOf(
            "ok" to true,
            "message" to "Alarm set for %02d:%02d (%s).".format(hour.coerceIn(0, 23), minute.coerceIn(0, 59), label),
        )
    }

    private fun setTimer(seconds: Int, label: String): Map<String, Any> {
        val secs = seconds.coerceAtLeast(1)
        val intent = Intent(AlarmClock.ACTION_SET_TIMER).apply {
            putExtra(AlarmClock.EXTRA_LENGTH, secs)
            putExtra(AlarmClock.EXTRA_MESSAGE, label)
            putExtra(AlarmClock.EXTRA_SKIP_UI, false)
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        }
        startActivity(intent)
        return mapOf("ok" to true, "message" to "Timer set for $secs seconds.")
    }

    private fun openMaps(query: String): Map<String, Any> {
        val uri = Uri.parse("geo:0,0?q=${Uri.encode(query)}")
        val intent = Intent(Intent.ACTION_VIEW, uri).apply {
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        }
        startActivity(intent)
        return mapOf("ok" to true, "message" to "Opened Maps for '$query'.")
    }

    private fun openSystemPanel(panel: String): Map<String, Any> {
        val action = when (panel.lowercase().trim()) {
            "wifi" -> Settings.ACTION_WIFI_SETTINGS
            "bluetooth" -> Settings.ACTION_BLUETOOTH_SETTINGS
            "sound", "volume" -> Settings.ACTION_SOUND_SETTINGS
            "display", "brightness" -> Settings.ACTION_DISPLAY_SETTINGS
            "battery" -> Intent.ACTION_POWER_USAGE_SUMMARY
            "apps" -> Settings.ACTION_APPLICATION_SETTINGS
            "accessibility" -> Settings.ACTION_ACCESSIBILITY_SETTINGS
            "notifications" -> if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                Settings.ACTION_ALL_APPS_NOTIFICATION_SETTINGS
            } else {
                Settings.ACTION_SETTINGS
            }
            else -> Settings.ACTION_SETTINGS
        }
        startActivity(Intent(action).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
        return mapOf("ok" to true, "message" to "Opened Android $panel settings.")
    }

    private fun adjustVolume(action: String): Map<String, Any> {
        val am = getSystemService(Context.AUDIO_SERVICE) as AudioManager
        return when (action.lowercase().trim()) {
            "up", "increase" -> {
                repeat(2) {
                    am.adjustStreamVolume(
                        AudioManager.STREAM_MUSIC,
                        AudioManager.ADJUST_RAISE,
                        AudioManager.FLAG_SHOW_UI,
                    )
                }
                mapOf("ok" to true, "message" to "Media volume increased.")
            }
            "down", "decrease" -> {
                repeat(2) {
                    am.adjustStreamVolume(
                        AudioManager.STREAM_MUSIC,
                        AudioManager.ADJUST_LOWER,
                        AudioManager.FLAG_SHOW_UI,
                    )
                }
                mapOf("ok" to true, "message" to "Media volume decreased.")
            }
            "mute" -> {
                am.adjustStreamVolume(
                    AudioManager.STREAM_MUSIC,
                    AudioManager.ADJUST_MUTE,
                    AudioManager.FLAG_SHOW_UI,
                )
                mapOf("ok" to true, "message" to "Media volume muted.")
            }
            "unmute" -> {
                am.adjustStreamVolume(
                    AudioManager.STREAM_MUSIC,
                    AudioManager.ADJUST_UNMUTE,
                    AudioManager.FLAG_SHOW_UI,
                )
                mapOf("ok" to true, "message" to "Media volume unmuted.")
            }
            else -> mapOf("ok" to false, "message" to "Unsupported volume action: $action")
        }
    }

    private fun setFlashlight(enabled: Boolean): Map<String, Any> {
        val cm = getSystemService(Context.CAMERA_SERVICE) as CameraManager
        val camId = cm.cameraIdList.firstOrNull { id ->
            cm.getCameraCharacteristics(id).get(CameraCharacteristics.FLASH_INFO_AVAILABLE) == true
        } ?: return mapOf("ok" to false, "message" to "No flashlight available on this device.")
        cm.setTorchMode(camId, enabled)
        return mapOf("ok" to true, "message" to if (enabled) "Flashlight turned ON." else "Flashlight turned OFF.")
    }

    private fun getBatteryInfo(): Map<String, Any> {
        val intent = registerReceiver(null, IntentFilter(Intent.ACTION_BATTERY_CHANGED))
        val level = intent?.getIntExtra(BatteryManager.EXTRA_LEVEL, -1) ?: -1
        val scale = intent?.getIntExtra(BatteryManager.EXTRA_SCALE, 100) ?: 100
        val status = intent?.getIntExtra(BatteryManager.EXTRA_STATUS, -1) ?: -1
        val charging = status == BatteryManager.BATTERY_STATUS_CHARGING ||
            status == BatteryManager.BATTERY_STATUS_FULL
        val pct = if (level >= 0 && scale > 0) (level * 100) / scale else -1
        return mapOf("level" to pct, "charging" to charging)
    }
}
