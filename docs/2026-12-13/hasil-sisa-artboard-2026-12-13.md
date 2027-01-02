# Hasil sisa artboard Android, 13 Desember 2026

Dasar: `prompt-cli-android-sisa-artboard-2026-12-13.md`. Cabang: `fitur/android-ux-20261211`.

## SA1. Tes 200%, angka ringkas, glif dimatikan, teks prob_up

**Status: selesai.** Commit `062e568` "SA1: tes 200%, angka ringkas, glif dimatikan HP, teks prob_up". Tidak ada push.

### Hasil analyze dan test

| Kapan | `flutter analyze` | `flutter test` |
|---|---|---|
| Titik awal (HEAD `b973cd9`) | bersih | 1 gagal: `kesegaran_batas_test.dart`, "kesegaran yang tidak pernah selesai tidak menahan ringkasan IHSG". Lulus saat berkasnya dijalankan sendiri (tes berbasis waktu, gagal saat mesin sibuk). |
| Sesudah SA1 | bersih | 2.714 lulus, 0 gagal, 0 dilewati |

### Berkas yang diubah

Kode (hanya HP):
- `lib/core/seluler/istilah.dart`: teks prob_up.
- `lib/ui/tema_seluler/komponen_seluler.dart`: ⊘ di `BentukStatus`; bentuk `ChipPil`.
- `lib/features/seluler/ringkasan_jurnal_hp.dart`: skala Wilson pada teks besar.

Tes:
- `test/features/seluler/bentuk_status_test.dart` (baru)
- `test/features/seluler/jurnal_teks_besar_test.dart` (baru)
- `test/features/seluler/layar_masuk_test.dart`
- `test/features/seluler/jurnal_seluler_test.dart`
- `test/features/seluler/intip_istilah_test.dart`
- `test/core/seluler/intip_istilah_test.dart`
- `test/golden/goldens/seluler_rincian_390.png` (dua baris dimatikan kini ⊘; tidak ada piksel lain yang berubah)

### Per butir

- **a.** Tes 2x dasar untuk Masuk dan Jurnal ternyata sudah ada (`layar_masuk_test.dart`, `jurnal_seluler_test.dart`), jadi rangkuman artboard 34 keliru di butir itu. Ditambah tes 2x per keadaan: empat galat login dan "Memproses…"; Jurnal basi, sebagian, kosong, dimatikan, galat. Tidak ada overflow.
- **a, tambahan.** Dua cacat 2x di Jurnal yang tidak memicu galat overflow, keduanya sudah ada sebelumnya, diperbaiki:
  - Chip "Batal / kedaluwarsa / ambigu" di lembar saring terpotong lengkung pil. Chip satu baris tampak sama seperti sebelumnya.
  - Skala Wilson: "79%" menimpa "100". Kini "0" atau "100" disembunyikan bila tidak ada tempat. Pada teks 1x tidak berubah.
- **b.** `teksRingkasHp` sudah bertes di `test/core/seluler/tab_ihsg_test.dart:34-43`. Tidak ada perubahan.
- **c.** HP tidak memakai getter `ikon` maupun `ZyStatusTag`; bentuknya digambar `BentukStatus`. Jadi yang diubah pelukis itu, tanpa fungsi `ikonStatusHp` baru. Tidak ada kode bersama desktop yang disentuh.
- **d.** Teks sesuai prompt. Frasa "bukan 0,5" ikut hilang dari lembar istilah.

### Temuan di luar SA1 (tidak diubah)

1. Tautan "Wilson 95%" di kartu lavender Jurnal hampir tak terbaca: `BarisIstilah` memakai `WarnaSeluler.teks2`, warna untuk latar gelap (`lembar_istilah.dart:130-141`).
2. Ubin Sinyal ML di tab IHSG membuka istilah prob_up yang menyebut pembanding 0,27, padahal ubin itu membandingkan dengan `base_up` pasar (`panel_pasar_ihsg.dart:302-310`). Dicek di kode, belum di data.
3. `panel_ml_hp.dart` menulis "base rate", lembar istilah menulis "base_rate".
4. `docs/android/README-prompt-cli-android.md` masih menulis ikon dimatikan TERBUKA.

### Belum diverifikasi

Tampilan di HP (tidak ada build). Kedua perbaikan 2x diperiksa lewat gambar hasil render tes dengan fonta HP asli.

## SA2. Logo Z naik di Masuk, dan keadaan pertama kali

**Status: selesai.** Commit `5e2e2b4` "SA2: logo Masuk, keadaan kosong watchlist". Tidak ada push.

### Hasil analyze dan test

`flutter analyze` bersih. `flutter test`: 2.722 lulus, 0 gagal, 0 dilewati. Satu lari penuh sebelumnya gagal 1 di `kesegaran_batas_test.dart` (tes berbasis waktu yang sama dengan titik awal SA1); lulus saat dijalankan sendiri dan pada lari penuh berikutnya.

### Berkas yang diubah

Kode (hanya HP):
- `lib/ui/tema_seluler/logo_seluler.dart` (baru)
- `lib/features/seluler/layar_masuk.dart`: logo di atas judul "Masuk".
- `lib/features/seluler/komponen_ihsg.dart`: `KartuKeadaan` bisa memuat tombol.
- `lib/features/seluler/panel_watchlist_ihsg.dart`: tombol "Buka Cari" dan "Buka Peta panas", teks petunjuk.
- `lib/features/seluler/lembar_cari.dart`: mengembalikan kode terpilih; perbaikan tutup ganda.

Tes:
- `test/features/seluler/watchlist_kosong_test.dart` (baru)
- `test/features/seluler/layar_masuk_test.dart`

### Per butir

- **a.** Digambar dari `pathData` aset. Latarnya ubin lavender bersudut bulat seperti ikon app, bukan garis saja.
- **b.** Keadaan kosongnya sudah ada; yang ditambah dua tombolnya. Memilih saham di lembar Cari membuka tab Detail.
- **b, teks.** Petunjuk lama ("ubah daftar lewat terminal desktop") tidak cukup: saham juga harus bertanda B (`broker_collect`). Teksnya kini menyebut tanda B.
- **Tambahan.** Lembar Cari yang ditutup saat server masih memeriksa kode ikut menutup halaman di bawahnya bila jawabannya datang selagi animasi tutup. Cacat lama, diperbaiki dan bertes.

### Catatan

- Kalau kartu Watchlist disembunyikan lewat "Atur kartu", keadaan kosongnya ikut tersembunyi.
- Di mode contoh (sample), HP selalu menampilkan keadaan kosong karena data contoh tidak mengisi `broker_collect`.

### Belum diverifikasi

Tampilan di HP (tidak ada build) dan TalkBack. Tampilan diperiksa lewat gambar hasil render tes.

## SA3. Sisa notifikasi artboard 29

**Status: selesai.** Commit `6c03fa0` "SA3: notifikasi artboard 29 (perhatian, waktu, deep link)". Tidak ada push.

### Hasil analyze dan test

`flutter analyze` bersih. `flutter test`: 2.735 lulus, 0 gagal.

### Berkas yang diubah

Kode (hanya HP):
- `lib/core/seluler/teks_ringkasan.dart`: potongan perhatian di teks singkat; judul saat saklar status mati.
- `lib/core/seluler/jadwal_ringkasan.dart`: 21.45 dan 22.15.
- `lib/data/seluler/pengirim_notifikasi.dart`, `lib/features/seluler/komponen_notifikasi.dart`, `lib/features/seluler/layar_pengaturan.dart`: teks "21.45-22.15 WIB".
- `lib/features/seluler/layar_ringkasan.dart`: "sesudah 21.45 WIB".
- `lib/core/seluler/ringkasan_malam.dart`, `lib/data/seluler/pemeriksa_malam.dart`: komentar.

Tes:
- `test/features/seluler/notifikasi_peluncuran_test.dart` (baru)
- `test/core/seluler/jadwal_ringkasan_test.dart`, `test/core/seluler/ringkasan_malam_test.dart`
- `test/features/seluler/layar_notifikasi_test.dart`, `test/features/seluler/pemeriksa_malam_test.dart`

### Per butir

- **a.** "KODE perhatian baru", satu per saham, sesudah potongan level, tetap maksimal tiga. Teks lengkap tidak berubah. Judul "tidak ada hal baru" bisa membantah isinya bila saklar status mati, jadi dalam keadaan itu judulnya "perhatian baru" (USULAN).
- **b.** Jam dan teks diubah. Pencarian jam lama: satu teks di luar tiga tempat yang disebut prompt (`layar_ringkasan.dart`, "21.30"), ikut diubah. Sisa "21.30" di komentar dan tes adalah jam evaluasi server. `pemeriksa_malam.dart:174` tidak memuat jam, jadi tidak diubah. Jadwal pg_cron tidak disentuh.
- **c.** Peluncuran dingin (badan, tombol "Buka ringkasan", tanpa sesi lalu masuk, dipakai sekali) dan app di latar (Detail, Analisa, Pengaturan). Memakai `PengirimNotifikasiAndroid` asli dengan plugin tiruan. Tes gagal bila sambungannya diputus.
- **d.** Status level yang berubah muncul di `singkat`. Ditambah satu tes eksplisit.

### Pertanyaan untuk Ikhsan

1. WorkManager berjalan tiap 1 jam tanpa disejajarkan ke jam. Pemeriksaan pertama sesudah 21.45 bisa jatuh di mana saja sampai sekitar 22.45 (lebih lambat bila penghemat baterai aktif), jadi teks "21.45-22.15 WIB" tidak selalu terpenuhi. Pilihan: ubah teksnya, atau perpendek jeda ke 15 menit (batas minimum Android).
2. Judul "N hal perlu dilihat" hanya menghitung soal level, sedangkan baris di bawahnya kini bisa memuat perhatian juga (mis. judul "2 hal", isi tiga). Apakah perhatian ikut dihitung?

### Catatan

- Ketukan notifikasi saat ada lembar terbuka (mis. Cari) membuka Ringkasan di bawah lembar itu. Perilaku lama, tidak diubah.
- Bila hanya ada perhatian, baris singkat memuat perhatian, bukan peringatan "data belum lengkap"; peringatannya tetap ada di teks lengkap.
- `docs/android` masih menyebut "22.00".

### Belum diverifikasi

Di HP sungguhan: jam kirim, dan ketukan notifikasi dari sisi Android (intent ke plugin). Tidak ada build.

## SA4: layar penjelasan izin notifikasi

Status: **selesai**. Commit `24ad65b` "SA4: layar penjelasan izin notifikasi". Belum di-push.

`flutter analyze`: bersih. `flutter test --concurrency=4`: 2749 lulus, 0 gagal. Dengan paralelisme bawaan, 1 sampai 2 tes berbasis waktu gagal (`kesegaran_batas_test.dart`, yang lulus saat dijalankan sendirian, dan sekali patokan kecepatan scene 100 planet).

### Berkas

- `lib/features/seluler/layar_izin_notifikasi.dart` (baru)
- `lib/features/seluler/komponen_notifikasi.dart`: dialog lama diganti layar.
- `lib/features/seluler/keadaan_notifikasi.dart`: cek versi Android dan penjaga ketukan ganda.
- `lib/data/seluler/sistem_android.dart`, `android/app/src/main/kotlin/id/zystock/zystock/MainActivity.kt`: tingkat API lewat kanal yang sudah ada.
- `test/features/seluler/izin_notifikasi_test.dart` (baru)

### Perilaku

- Layar muncul sekali, saat saklar notifikasi pertama dinyalakan, lalu dialog sistem. Pemicu "setelah login pertama" tidak dipakai, sejalan dengan A3 (izin tidak diminta saat app pertama dibuka).
- Android 12 ke bawah: tanpa layar dan tanpa dialog, dan tidak dicatat "sudah ditanya". Banner "Notifikasi mati" muncul bila saklar ringkasan menyala sedang notifikasi dimatikan di Android.
- Versi Android tidak terbaca dianggap 13 ke atas.
- Tombol back sama dengan "Nanti saja". Layar yang terbuang karena pindah rute tidak dicatat dan tidak menyalakan saklar.
- Teks 2x di 360 dp: bantalan kartu menyempit supaya "Ringkasan" tidak terpotong.

### Pertanyaan untuk Ikhsan

1. Menyalakan saklar isi (mis. "Analisa baru tersimpan") selagi saklar "Ringkasan malam" mati tetap memunculkan layar ini dan memakai jatah sekali, padahal tidak ada notifikasi yang dijadwalkan. Perilaku ini sudah ada pada dialog lama. Apakah layar cukup muncul untuk saklar "Ringkasan malam"?

### Belum diverifikasi

Perubahan Kotlin belum dikompilasi (tidak ada build), dan alur ini belum dicoba di HP, baik Android 12 ke bawah maupun 13 ke atas.

## Jawaban pertanyaan SA3 dan SA4 (14 Des 2026)

Ikhsan menyerahkan pilihannya ke rekomendasi ("ikut saran terbaik"). Status: **selesai**, belum di-push. `flutter analyze` bersih, `flutter test --concurrency=4` 2749 lulus, 0 gagal.

1. **Layar izin hanya dari saklar "Ringkasan malam".** Saklar isi langsung tersimpan tanpa meminta izin, karena tanpa saklar induk tidak ada yang dikirim.
2. **Jeda pemeriksaan 15 menit** (batas minimum Android). Ditemukan juga: hasil "menunggu data" meminta WorkManager mengulang dengan jeda berlipat ganda, yang bisa melompati 22.15; kini menunggu pemeriksaan berkala berikutnya. Teks waktu menjadi "sekitar 21.45-22.15 WIB": saat data belum lengkap, kiriman bisa jatuh sampai sekitar 22.30, dan penghemat baterai bisa menundanya lagi.
3. **Perhatian ikut dihitung** di "N hal perlu dilihat", satu per saham, di notifikasi dan di layar Ringkasan. Akibatnya, bila satu-satunya hal adalah perhatian sedang data belum lengkap, judulnya menyebut jumlah hal; peringatan data tetap ada di teks lengkap.
4. **Judul khusus "perhatian baru" dihapus**, karena sudah tercakup butir 3.

Catatan: `docs/android/prompt-cli-android-a3-notifikasi.md` masih menyebut pemeriksaan tiap 1 jam (dan "22.00"); dokumennya belum saya ubah.

Belum diverifikasi di HP: jam kirim dengan jeda 15 menit dan pemakaian baterainya.

## Build APK uji (14 Des 2026)

`C:\Users\ichsa\zystock-apk\zystock-0.2.0-arm64-kunci-uji-7e17604.apk` (arm64, 20,2 MB, versionCode 2002, kunci debug laptop, sama dengan APK uji sebelumnya). Perubahan Kotlin SA4 kini terkompilasi. Isi APK diperiksa: tidak ada `service_role`, JWT, kunci Google, Anthropic, atau `sb_secret_` berisi kunci. Belum dipasang atau diuji di HP.
