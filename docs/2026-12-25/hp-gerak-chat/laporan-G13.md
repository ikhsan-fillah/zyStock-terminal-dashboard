# Laporan G13: progres analisa naik tinggi

26 Desember 2026, cabang `fitur/hp-gerak-chat-20261225`. Belum di-push. Tidak ada SQL, tidak ada paket baru.

## Selesai

- **AL6.** Kartu "Analisa naik tinggi" di tab Analisa: antre, menyaring, pilih saham (kunyit), Claude menganalisa, pilih hasil (kunyit), selesai. `menunggu_pilihan` dibedakan lewat tahapnya.
- **AL8.** "Batalkan" hanya saat antre dan saat menunggu pilihan saham. Sesudahnya daftar dibaca ulang dari server.
- **AL9.** Gagal: kartu "Gagal" dengan alasan; "tidak ada kandidat" punya judul dan kalimat sendiri; tombol kartu menjadi "Coba lagi". Kedaluwarsa dan batal memakai teks lama.
- **AL10.** Waktu berjalan dihitung dari saat permintaan dibuat; tahap tidak mundur bila laporan datang terlambat.
- Selesai: "2 analisa baru disimpan, dari 3 yang lolos." Nol ditulis "0", yang tidak ada ditulis "-".
- Kartu progresnya sama dengan G12 (satu widget, dua daftar tahap).

## Keputusan yang perlu diketahui

- Jumlah kandidat di langkah "Pilih saham" diambil dari kalimat kemajuan yang dikirim laptop; bila tidak ada: "kandidat menunggu".

## Tes

- `naik_laptop_hp_test.dart`, tambahan di `proses_laptop_test.dart`.
- `kartu_laptop_test.dart` dihapus karena kartu lamanya sudah tidak ada: bagian satu saham digantikan `proses_laptop_hp_test.dart` (G12), bagian naik tinggi dan `dariJson` dipindah ke `naik_laptop_hp_test.dart`.
- `flutter analyze` bersih; tes tab Analisa, golden Analisa dan ukuran, serta tes kebijakan: 147 lulus. Seluruh suite dijalankan di akhir G15.

## Beda dari gambar

- Catatan bawah gambar ("Bagian lain di tab ini tidak berubah...") adalah keterangan kanvas, tidak dipasang.
- Saat gagal, tombol kartunya "Coba lagi" (batasan AL9), bukan "Mulai".

## PERLU DICEK

- Belum dicoba bersama app desktop di laptop.
