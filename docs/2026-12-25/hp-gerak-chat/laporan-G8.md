# Laporan G8: susur chart

26 Desember 2026, cabang `fitur/hp-gerak-chat-20261225`. Belum di-push. Tidak ada SQL, tidak ada paket baru.

## Selesai

- **SC1.** Di kartu chart Detail: satu jari mendatar menyusur per bar, dua jari menggeser dan memperbesar, jari tegak menggulir halaman. Jari kedua menghentikan susur, dan jari yang tertinggal tidak memulainya lagi. Chart layar penuh dan Rincian tidak berubah.
- **SC2.** Candle opasitas 0,5, garis tegak putus-putus (1,5; 3 jeda 4), titik radius 6. Harga besar, perubahan, "Tutup <tanggal>", dan baris B T R C mengikuti bar. Bar tanpa pendahulu ditulis "-".
- **SC3.** Saat dilepas, harga besar kembali dengan pegas `angka`, dibulatkan ke tick IDX (indeks tidak dibulatkan). Versi diam langsung.
- **SC4.** Satu getar `pilih` saat susur mulai.
- **SC5.** Tekan lama untuk silang dan ketuk dua kali tetap ada.
- **SC6.** Pembaca layar: aksi naik dan turun, nilai "23 Des 2026, tutup 5.950".
- Tiap bar hanya harga kepala, tanggal, dan lapisan chart yang dibangun ulang; halaman Detail tidak.

## Tes

- Baru: `susur_hp_test.dart` (seret, ujung jendela, tegak, dua jari, pembaca layar, riwayat tiga bar dan tick). Lima yang pertama dilihat gagal saat providernya belum ada; tes tick dilihat gagal dengan pembulatannya dicabut.
- Disesuaikan di `detail_seluler_test.dart`: geser satu jari kini diharapkan tidak menggeser chart (SC1); pompa `KepalaSaham` dibungkus `ProviderScope` (penyiapan saja).
- `test/features/seluler`, `test/core/seluler`, `test/kebijakan`, empat berkas golden HP: 979 lulus.
- `flutter analyze` belum dijalankan sejak G5; digabung di akhir G10.

## Beda dari gambar

- Judul kartu tidak memakai tulisan "geser di chart"; tempatnya dipakai tombol layar penuh yang sudah ada.
- Harga di kepala kecil (saat halaman digulir jauh) tidak mengikuti susur; yang diminta harga besar.

## PERLU DICEK

- **(U)** Satu jari tidak lagi menggeser chart di kartu. Geser sekarang dengan dua jari (SC1).
- Susur baru jalan sesudah jari bergerak sekitar 36 px mendatar (ambang bawaan Flutter), supaya gulir tegak tetap menang. Perlu dirasakan di HP.
- Arena isyarat antara susur, gulir, dan dua jari belum dicoba di HP sungguhan.
