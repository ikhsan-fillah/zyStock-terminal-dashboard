# Laporan D13: Orbit

Tanggal: 29 Desember 2026. DD93 sampai DD98.

## Selesai

- Lima panel pada posisi kanvas (DD93): Orbit pasar 360 (tinggi maksimal 464) kiri atas, kartu pilihan kiri bawah, Cara membaca 360 kanan atas, Kondisi pasar kanan bawah, kontrol 640 tengah bawah. Jarak 14 px, 11 px dari kepala.
- Legenda diganti "Cara membaca" versi pendek (DD95), saham B ditulis "B" (DD96).
- Kartu IHSG menulis tanggal penutupan dan tombol "Buka halaman IHSG". Kondisi pasar: tag jumlah saham dan naik, tetap, turun terpisah.
- Jendela pendek: kolom digulir, tidak saling menimpa (DD97).
- Gerak, warna planet, dan performa tidak diubah (DD98).

## Tabel cocok (1440×900)

| Elemen | Kanvas | App | Hasil |
|---|---|---|---|
| Lebar panel samping | 360 | 360 | sama |
| Jarak sisi | 14 | 14 | sama |
| Kontrol tengah | 640 | 640 | sama |
| Kartu IHSG | 239 | sekitar 305 px pada gambar (tinggi mengikuti isi) | beda |

Diuji di `test/desain/orbit_test.dart` (termasuk tinggi 640 dan 768) dan tes Orbit lama. Gambar: `hasil/D13/`.

## Beda dari kanvas

- Bar "DATA AKHIR HARI · tanggal · status" di atas tengah tetap ada (fitur app).
- "Cara membaca" tanpa butir panah ↗ ↘ dan ▲ ▼ dari legenda lama; artinya ada di Arti label.
- "(kelompok contoh)" hanya ditulis di mode contoh.

## PERLU DICEK

1. Tombol chat melayang menutupi sebagian angka di kanan bawah Kondisi pasar.
2. Sektor di data live masih kosong sampai tabel sektor diisi.
