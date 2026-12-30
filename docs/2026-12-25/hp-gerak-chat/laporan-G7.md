# Laporan G7: Intip

26 Desember 2026, cabang `fitur/hp-gerak-chat-20261225`. Belum di-push. Tidak ada SQL, tidak ada paket baru.

## Selesai

- **IT1.** Tahan 320 ms, batal bila jari bergerak lebih dari 8 px (`tahan_intip.dart`). Melepas jari sesudah Intip terbuka tidak membuka Detail. Berlaku di kartu watchlist, baris Saring saham, per kategori, jenuh bawah, baris daftar analisa, dan kotak Peta panas.
- **IT2.** Lingkaran mekar dari titik sentuh ke sudut terjauh, pegas `halaman`, kartu 16 px dari kiri dan kanan, radius 32, tirai `0,62 q`. Fungsi murni `jariIntip`.
- **IT3.** Isi `IsiIntip` tidak diubah.
- **IT4.** Tutup lewat tirai, tombol Tutup, atau tombol kembali. "Buka Detail" memakai mekar dari kotak Intip.
- **GD5, GD6.** Satu getar `jadi` saat terbuka (dari prototipe). Versi diam langsung tampil dan hilang.
- Ketukan di atas kartu kini menutup Intip. Sebelumnya tertelan area gulir.

## Tes

- Tambahan di `intip_istilah_test.dart`: 310 dan 330 ms, gerak 9 px, lepas jari, lingkaran dari pojok, versi diam, tirai di atas kartu. Lima tes pertama dilihat gagal saat kuncinya belum ada; tes tirai dilihat gagal dengan perbaikannya dicabut.
- `test/features/seluler`, `test/core/seluler`, `test/kebijakan`, empat berkas golden HP: 973 lulus.
- `flutter analyze` belum dijalankan sejak G5; digabung di akhir G10.

## Beda dari gambar

- Tidak ada tombol × di pojok kartu (artboard 42). Tombol Tutup dan Buka Detail dipertahankan (IT3).
- Nama emiten tidak ditulis (belum ada di kontrak data).
- Tulisan "tahan untuk intip" di judul Peta panas tidak ditambahkan (tidak diminta IT1 sampai IT4).

## PERLU DICEK

- Intip bergetar saat terbuka lewat sakelar "Getar". Getar bawaan `InkWell` untuk tekan lama ikut hilang.
- Lingkaran mekar belum dicoba di HP sungguhan.
