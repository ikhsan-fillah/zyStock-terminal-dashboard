# Laporan G14: permintaan terbang

26 Desember 2026, cabang `fitur/hp-gerak-chat-20261225`. Belum di-push. Tidak ada SQL, tidak ada paket baru.

## Selesai

- **TG1.** Keping baru terbang sesudah permintaan diterima. Jalur server: sesudah lembar konfirmasi benar-benar tertutup, dari tombol "Di server". Gagal kirim atau lembar ditutup: tidak ada yang terbang, tombol tetap.
- **TG2.** Keping berisi kode saham, melengkung ke tab Analisa; rumusnya diuji dengan `contoh/gerak.json`.
- **TG3.** Saat tiba: getar `tangkap`, tab Analisa memantul, kartu progres tampil di Detail. Tab Analisa menampilkan kartu ringkas per permintaan yang berjalan (server dan laptop), lima segmen.
- **TG4.** Digambar di `Overlay`, tidak menerima sentuhan. Pindah tab, putar layar, atau app ke latar: keping dihapus dan keadaan akhir langsung tampil. Versi diam: tanpa keping.
- **TG5.** Getar `sukses` sekali per id permintaan, didengarkan di kerangka app sehingga tidak bergantung layar yang terbuka.

## Tes

- `terbang_hp_test.dart` (11 tes), `keping_terbang_test.dart`.
- Satu tes lama disesuaikan: `bukaLembarMinta` sekarang mengembalikan hasil.
- `flutter analyze` bersih. Seluruh tes HP, core, kebijakan, dan golden HP: 1.067 lulus. Seluruh suite dijalankan di akhir G15.

## Beda dari gambar

- Kartu progres di Detail memakai kartu lengkap dari G12 (artboard 26a), bukan kartu ringkas seperti di artboard 45.
- Kartu ringkas di tab Analisa diletakkan di bawah pilihan Analisa/Jurnal, di atas kartu naik tinggi.
- Segmen yang sedang dikerjakan terisi 60% dan tidak beranimasi.

## PERLU DICEK

- Rasa pegas terbang, pantulan tab, dan getarnya belum dicoba di HP sungguhan.
