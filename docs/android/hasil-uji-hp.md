# Hasil uji APK Android

Status: **belum diuji di HP sungguhan.** A13 belum selesai sampai APK bertanda tangan kunci rilis terpasang dan daftar di bawah terisi.

## APK yang dibangun (9 Des 2026)

| Hal | Nilai |
|---|---|
| Berkas | `C:\Users\ichsa\zystock-apk\zystock-0.2.0-arm64-kunci-uji.apk` |
| Versi | 0.2.0, versionCode 2002, commit 86569cb |
| Ukuran, ABI | 20,0 MB, hanya `arm64-v8a` (Android 7.0 ke atas) |
| Tanda tangan | **kunci uji** (`debug.keystore` laptop). Belum kunci rilis |
| Simbol debug | `C:\Users\ichsa\zystock-simbol\0.2.0` |

Memasang APK kunci rilis nanti **harus mencopot APK uji ini lebih dulu** (tanda tangan beda), jadi perlu login ulang.

Perintah build (arm64 saja):

```
flutter build apk --release --split-per-abi --target-platform android-arm64 --obfuscate --split-debug-info=<folder di luar repo> -t lib/main_android.dart --dart-define-from-file=env/app.json --dart-define=GIT_COMMIT=<commit> --dart-define=TANGGAL_BUILD=<tahun-bulan-tanggal>
```

## Pemeriksaan sebelum dipasang

| Hal | Hasil |
|---|---|
| Hak tulis tingkat tabel di Supabase | Dicabut 8 Des (`sql/014`), kecuali `insert` dan `update` `watchlist` |
| RLS baca-saja (Q2) | Terpasang, diperiksa 8 Des |
| `env/app.json` tidak di git | Ya |
| Isi APK | Tidak ada `service_role`, JWT, kunci Google, atau kunci Anthropic. Satu teks `sb_secret_` tanpa isi kunci (awalan dari pustaka). Kunci yang tertanam hanya publishable |
| `allowBackup` di manifest gabungan | `false` |

## Diuji di emulator (API 35, bukan HP)

- APK arm64 di atas: terpasang, terbuka sampai layar Masuk, tanpa crash. **Login tidak dicoba** (tidak ada kata sandi).
- Ikon di laci aplikasi: bulat, tanda "Z yang naik" utuh, sesuai artboard 12.
- APK data contoh (build terpisah) pada teks 200%: dock hanya ikon, watchlist jadi satu kolom, tidak ada angka terpotong, sesuai artboard 17.

Beda dengan artboard 17: kepala tab IHSG tidak punya tombol cari (artboard menampilkannya).

## Belum diuji (isi setelah dicoba di HP)

| Uji | Hasil |
|---|---|
| Login dengan akun sungguhan, data live tampil | |
| Login bertahan setelah app ditutup dan HP dinyalakan ulang | |
| Sesi bertahan setelah pembaruan dipasang di atas versi lama | |
| Mode pesawat tetap menampilkan data terakhir | |
| Notifikasi sekitar pukul 22.00 (uji seminggu) | |
| Pemakaian baterai dan data seminggu | |
| Teks besar di HP | |
| TalkBack: arah dan tag terbaca | |
| Ikon bertema (Android 13 ke atas) | |
| Chart lancar, layar penuh, geser dan cubit | |
| Angka sama dengan desktop (broker 2 saham, jurnal, status analisa, jumlah saring) | |
| Tautan berita terbuka | |
| Desktop: tambah dan nonaktifkan watchlist setelah hak tulis dicabut | |

## Catatan build

- `workmanager_android` masih memakai Kotlin Gradle Plugin; versi Flutter mendatang akan menolaknya. Perlu pembaruan paket sebelum naik Flutter.
