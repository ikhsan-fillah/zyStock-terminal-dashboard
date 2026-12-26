# Laporan G6: kartu mekar, mundur, geser saham

26 Desember 2026, cabang `fitur/hp-gerak-chat-20261225`. Belum di-push. Tidak ada SQL, tidak ada paket baru.

## Selesai

- **G6a.** `StatefulShellRoute.indexedStack` diganti `navigatorContainerBuilder` (`wadah_tab.dart`), perilaku sama. Commit terpisah.
- **KM1.** Mekar dari kartu watchlist, baris Saring saham (termasuk jenuh bawah dan per kategori), kotak Peta panas, dan "Buka Detail" di Intip (`SumberMekar`).
- **KM2.** Selama mekar atau mundur, cabang asal digambar di belakang Detail. Sesudahnya hanya cabang aktif.
- **KM3.** Fungsi murni `lib/core/seluler/mekar.dart`, sama dengan `contoh/gerak.json`.
- **KM4.** Kartu asal disembunyikan selama Detail terbuka dan muncul lagi lewat jalan apa pun (tombol, isyarat, dock). Bila kartunya sudah tidak ada atau di luar layar, mundur ke tengah bawah.
- **KM5.** Tombol Kembali hanya ada bila Detail dibuka lewat kartu, di puncak halaman dan di kepala kecil. Ambang 33% atau 700 px per detik.
- **KM6.** Isyarat kembali Android lewat `handleStartBackGesture` dan kawan-kawannya, zona seret 26 px untuk navigasi tiga tombol, dan `android:enableOnBackInvokedCallback="true"` di manifest. Perlu untuk Android 13 sampai 15; di targetSdk 36 pada Android 16 sudah bawaan.
- **KM7.** Halaman belakang tidak menerima sentuhan dan tidak dibacakan. Ketuk dua kartu cepat hanya membuka yang pertama.
- **KM8.** Kepala saham mengikuti jari, jadi bila lebih dari 110 px atau 700 px per detik, karet di ujung daftar. `arahGeser` diganti.
- **GD6.** Versi diam: langsung pindah, tanpa bayangan, tanpa geseran.
- Sentuhan yang dibatalkan sistem tidak dianggap dilepas (tepi dan geser saham).

## Tes

- `mekar_test.dart` (fungsi murni), `mekar_hp_test.dart` (mekar, mundur, isyarat, tepi 32% dan 34%, dock, ketuk dua kartu, versi diam, empat sumber), `wadah_tab_test.dart`, tambahan di `navigasi_detail_test.dart`.
- Isyarat, tepi, geser, dan pembatalan sentuhan dilihat gagal dulu. Tes mekar pertama ditulis bersama kodenya; KM4 dan KM7 diperiksa dengan mutasi (keduanya tertangkap).
- Tes lama yang disesuaikan: `saring_seluler_test` dan `peta_panas_test` kini memompa dalam `ProviderScope`; tes "Kembali di kepala kecil ke IHSG" diganti (dari dock tidak ada tombolnya); `arahGeser` mengikuti KM8.
- Golden diperbarui: `seluler_pilih_broker_390` (tombol Kembali hilang di belakang lembar).
- `test/features/seluler`, `test/core/seluler`, `test/kebijakan`, empat berkas golden HP: 968 lulus.
- `flutter analyze` dan tes penuh belum dijalankan sejak G5; digabung di akhir G10.

## Beda dari gambar

- Geser saham tidak menampilkan isi saham tetangga di sebelah (gambar 15). Hanya pil "Lepas untuk pindah ke KODE" (butuh data tetangga dimuat lebih dulu).
- Geser tidak aktif di area chart (mengikuti KM8, walau gambar menyebut "kepala dan chart").
- Bila Detail dibuka dari dock, tempat tombol Kembali di kepala kecil dibiarkan kosong supaya posisi judul tetap (JS1).
- Detail yang mekar selalu dimulai dari puncak halaman.

## PERLU DICEK

- Karet geser saham memakai m = 48 (USULAN, tidak ada di dokumen).
- Isyarat kembali Android, zona tepi, dan kelancaran mekar belum dicoba di HP sungguhan.
- Intip "Buka Detail": kartu Intip sudah tertutup saat mundur, jadi Detail mengecil ke tengah bawah.
