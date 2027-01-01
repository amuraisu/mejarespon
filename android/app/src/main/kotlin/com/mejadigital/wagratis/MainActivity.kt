
package com.mejadigital.wagratis

import android.content.Intent
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import org.json.JSONArray
import org.json.JSONObject

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "wa_gratis/native")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "openNotifSettings" -> {
                        try { startActivity(Intent(Settings.ACTION_NOTIFICATION_LISTENER_SETTINGS).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)) } catch (e: Exception) { startActivity(Intent(Settings.ACTION_SETTINGS).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)) }
                        result.success(true)
                    }
                    "setRules" -> {
                        val arr = JSONArray()
                        val rules = call.argument<List<Map<String, String>>>("rules") ?: emptyList()
                        for (r in rules) arr.put(JSONObject().put("k", r["k"]).put("r", r["r"]).put("g", r["g"] ?: ""))
                        getSharedPreferences("wa_gratis", MODE_PRIVATE).edit()
                            .putBoolean("on", call.argument<Boolean>("on") ?: true)
                            .putString("fallback", call.argument<String>("fallback") ?: "")
                            .putString("rules", arr.toString())
                            .putBoolean("jam_aktif", call.argument<Boolean>("jamAktif") ?: false)
                            .putInt("jam_buka", call.argument<Int>("jamBuka") ?: 540)
                            .putInt("jam_tutup", call.argument<Int>("jamTutup") ?: 1260)
                            .putString("pesan_tutup", call.argument<String>("pesanTutup") ?: "")
                            .putBoolean("sapa_aktif", call.argument<Boolean>("sapaAktif") ?: true)
                            .putString("pesan_sapa", call.argument<String>("pesanSapa") ?: "")
                            .apply()
                        result.success(true)
                    }
                    else -> result.notImplemented()
                }
            }
    }
}
