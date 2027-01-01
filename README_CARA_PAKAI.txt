MEJA RESPON v3 - PERBAIKAN IZIN NOTIFIKASI
1. Upload SEMUA file zip ini ke repo, timpa yang lama. Paling penting:
   - android/app/src/main/AndroidManifest.xml
   - android/app/src/main/kotlin/com/mejadigital/wagratis/MainActivity.kt
   - android/app/src/main/kotlin/com/mejadigital/wagratis/WaNotificationListener.kt
   - lib/main.dart
   Kalau MainActivity.kt / WaNotificationListener.kt tidak ikut terupload, tombol tetap mati dan nama tidak muncul di Akses notifikasi.
2. Tunggu GitHub Actions selesai, download APK baru.
3. UNINSTALL aplikasi lama dulu, baru install APK v3.
4. Buka Meja Respon, ketuk tombol hijau Aktifkan Izin Baca Notifikasi.
5. Di daftar Akses notifikasi sekarang namanya: Meja Respon. ON-kan, Izinkan.
   Kalau muncul Setelan terbatas: Pengaturan > Aplikasi > Meja Respon > titik tiga > Izinkan setelan terbatas, lalu ulangi.
