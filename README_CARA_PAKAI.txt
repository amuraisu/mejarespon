WA AUTO RESPONDER & AUTO SEND - JALUR GRATIS TOTAL
==================================================

CARA KERJA (tanpa API berbayar, tanpa WA mod):
1. Auto Responder: aplikasi membaca notifikasi WhatsApp, lalu membalas
   lewat tombol Reply resmi yang ada di notifikasi itu sendiri.
   Jadi yang mengirim tetap WhatsApp resmi di HP kamu.
2. Auto Send: aplikasi membuka chat satu per satu lewat wa.me,
   kamu tekan tombol kirim. Jeda 8-15 detik antar kontak.

SYARAT AGAR AUTO REPLY JALAN:
- Notifikasi WhatsApp HARUS menyala (jangan dimute).
- Di WhatsApp: Setelan > Notifikasi > aktifkan notifikasi pesan,
  dan tampilkan pratinjau pesan (preview) harus ON.
- Setelah install APK, buka aplikasi > tekan tombol
  "Aktifkan Izin Baca Notifikasi" > izinkan WA Gratis.
- HP jangan mematikan aplikasi di background:
  Setelan HP > Baterai > WA Gratis > Tidak dibatasi.
- Chat yang diarsip / dimute tidak akan terbalas otomatis.

BATASAN JUJUR:
- Kalau HP mati / WA tidak ada notifikasi, tidak ada balasan.
- Broadcast tidak bisa 100% lepas tangan di jalur gratis.
  Yang memaksa kirim massal otomatis penuh (Accessibility/WA mod)
  adalah penyebab nomor kena banned.
- Balasan hanya untuk pesan yang masuk sebagai notifikasi baru.

BUILD APK:
Upload isi zip ini ke repo GitHub baru, tab Actions akan
membangun APK otomatis. Download artifact "wa-gratis-apk".


FITUR BARU v1.1:
- Jam operasional: atur jam buka/tutup, di luar jam dibalas pesan tutup.
- Sapa kontak baru: chat pertama dari nama baru dibalas sapaan hallo.
  Daftar yang sudah disapa tersimpan, jadi hanya 1x per kontak.
- {nama} otomatis terisi nama pengirim dari notifikasi.
  Juga bisa {jam} dan {tanggal} di semua balasan.
- Pesan bergambar: isi kolom Link Gambar di aturan keyword.
  WhatsApp menampilkan preview gambar dari link itu di chat.
  Catatan: Reply notifikasi hanya bisa teks, jadi gambar file
  dari galeri tidak bisa terkirim otomatis penuh di jalur gratis.
  Triknya: upload foto menu ke Google Drive / Imgur / website
  mejakasir, ambil link langsungnya, tempel di kolom itu.
- Urutan prioritas balasan: jam tutup > sapaan kontak baru > keyword > fallback.
