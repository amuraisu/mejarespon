package com.mejadigital.wagratis

import android.app.Notification
import android.app.RemoteInput
import android.content.Intent
import android.os.Bundle
import android.service.notification.NotificationListenerService
import android.service.notification.StatusBarNotification
import java.text.SimpleDateFormat
import java.util.*

class WaNotificationListener : NotificationListenerService() {
    private val lastReply = mutableMapOf<String, Long>()

    override fun onNotificationPosted(sbn: StatusBarNotification) {
        if (sbn.packageName != "com.whatsapp" && sbn.packageName != "com.whatsapp.w4b") return

        // ANTI DOUBLE: abaikan notifikasi ringkasan grup WA
        // Ini yang judulnya "Anda" dan bikin balasan terkirim 2x
        if (sbn.notification.flags and Notification.FLAG_GROUP_SUMMARY != 0) return

        val prefs = getSharedPreferences("wa_gratis", MODE_PRIVATE)
        if (!prefs.getBoolean("on", true)) return

        val extras = sbn.notification.extras
        val title = extras.getString(Notification.EXTRA_TITLE) ?: return
        val text = extras.getCharSequence(Notification.EXTRA_TEXT)?.toString() ?: return

        // ANTI DOUBLE: judul ringkasan WA bahasa Indonesia / Inggris
        if (title.trim() == "Anda" || title.trim() == "You") return
        if (text.contains("pesan baru") || title.contains("WhatsApp")) return

        val nama = title.trim()

        // ANTI DOUBLE: pengirim + isi pesan yang sama dalam 15 detik hanya dibalas sekali
        val now = System.currentTimeMillis()
        val kunci = "$title|$text"
        if (now - (lastReply[kunci] ?: 0) < 15000) return
        lastReply[kunci] = now

        fun isiVariabel(s: String): String {
            val jam = SimpleDateFormat("HH:mm", Locale("id")).format(Date())
            val tgl = SimpleDateFormat("dd/MM/yyyy", Locale("id")).format(Date())
            return s.replace("{nama}", nama).replace("{jam}", jam).replace("{tanggal}", tgl)
        }

        var reply: String? = null

        // 1) JAM OPERASIONAL
        if (prefs.getBoolean("jam_aktif", false)) {
            val cal = Calendar.getInstance()
            val menitSekarang = cal.get(Calendar.HOUR_OF_DAY) * 60 + cal.get(Calendar.MINUTE)
            val buka = prefs.getInt("jam_buka", 9 * 60)
            val tutup = prefs.getInt("jam_tutup", 21 * 60)
            val diDalam = if (buka <= tutup) menitSekarang in buka until tutup
                          else menitSekarang >= buka || menitSekarang < tutup
            if (!diDalam) {
                reply = prefs.getString("pesan_tutup",
                    "Halo {nama}, terima kasih sudah chat. Saat ini kami tutup, buka lagi jam {jam_buka}. Pesan kakak kami balas saat buka ya.")
                    ?.replace("{jam_buka}", String.format("%02d:%02d", buka / 60, buka % 60))
            }
        }

        // 2) SAPAAN KONTAK BARU
        if (reply == null && prefs.getBoolean("sapa_aktif", true)) {
            val sudah = prefs.getStringSet("sudah_disapa", emptySet()) ?: emptySet()
            if (!sudah.contains(title)) {
                reply = prefs.getString("pesan_sapa",
                    "Halo {nama} 👋 Selamat datang! Ketik HARGA untuk pricelist, LOKASI untuk alamat, atau ORDER untuk pesan ya.")
                prefs.edit().putStringSet("sudah_disapa", sudah + title).apply()
            }
        }

        // 3) ATURAN KEYWORD (+ gambar via link preview)
        if (reply == null) {
            val lower = text.lowercase()
            try {
                val arr = org.json.JSONArray(prefs.getString("rules", "[]") ?: "[]")
                for (i in 0 until arr.length()) {
                    val o = arr.getJSONObject(i)
                    if (lower.contains(o.getString("k"))) {
                        reply = o.getString("r")
                        val gambar = o.optString("g", "")
                        if (gambar.isNotBlank()) reply = reply + "\n" + gambar
                        break
                    }
                }
            } catch (_: Exception) {}
        }
        if (reply == null) reply = prefs.getString("fallback", null)
        if (reply.isNullOrBlank()) return
        reply = isiVariabel(reply)

        val actions = sbn.notification.actions ?: return
        for (action in actions) {
            val inputs = action.remoteInputs ?: continue
            for (input in inputs) {
                val intent = Intent(); val bundle = Bundle()
                bundle.putCharSequence(input.resultKey, reply)
                RemoteInput.addResultsToIntent(arrayOf(input), intent, bundle)
                try { action.actionIntent.send(this, 0, intent) } catch (_: Exception) {}
                return
            }
        }
    }
}
