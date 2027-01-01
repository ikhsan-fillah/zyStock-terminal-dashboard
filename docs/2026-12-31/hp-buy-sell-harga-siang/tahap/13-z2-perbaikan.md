# Z2. Perbaikan sampai hijau, lalu build

1. Perbaiki menurut urutan C, A, lalu B. Satu sebab yang membuat banyak tes gagal dikerjakan sekali. Sesudah tiap perbaikan jalankan ulang **hanya** berkas tes yang terkait.
2. Dilarang melewati, menghapus, atau melonggarkan tes supaya hijau. Tes lama hanya boleh diubah bila perilakunya memang diganti batasan; tulis nomor aturannya di komentar.
3. Bila satu tes masih gagal sesudah tiga cara berbeda, catat apa yang sudah dicoba di `hasil-uji.md` dan lanjut ke yang lain.
4. **Golden.** Lihat gambar bedanya dulu. Perbarui satu per satu hanya layar HP yang diubah paket ini dan sebutkan namanya. Golden desktop yang berubah berarti ada yang rusak: betulkan kodenya.
5. **Pemeriksaan sendiri**, dengan grep dan membaca diff dari `origin/main`:
   - tiap nomor aturan di batasan punya kode atau tes; yang tidak ada ditulis alasannya;
   - impor desktop di kode HP, juga lewat berkas lain;
   - warna di luar `lib/ui/tema_seluler/`, `print`, "Data contoh", ▲ ▼ di luar teks notifikasi, kata ajakan;
   - angka atau nama saham contoh yang ikut tertulis di kode;
   - kunci, token, atau `env/app.json` tidak ikut dikomit;
   - `select('*')`, `rpc`, atau penulisan baru ke Supabase tidak ada.
6. **Bandingkan dengan gambar.** Render tiap layar baru lewat golden, lalu lihat berdampingan dengan `potongan/`. Tulis yang masih berbeda.
7. Bila ada perubahan sesudah langkah 1: satu kali `flutter analyze` penuh dan satu kali tes penuh sebagai penutup. Harus bersih dan hijau, atau tulis apa adanya.
8. Build APK dan Windows dengan perintah di `docs/versi.md` (APK: `flutter build apk --debug -t lib/main_android.dart --dart-define-from-file=env/app.json`). Bila `zystock.exe` sedang terbuka sehingga build Windows gagal, jangan menutupnya sendiri; catat dan minta Ikhsan. Jangan mengubah penandatanganan APK.
9. Lengkapi `hasil-uji.md` dan `progres.md`, komit "z2: perbaikan, analyze, tes, build".
10. **Berhenti di sini** dengan laporan akhir: yang selesai, yang belum, jumlah tes, PERLU DICEK, letak APK, dan daftar periksa Z3. Jangan push.
