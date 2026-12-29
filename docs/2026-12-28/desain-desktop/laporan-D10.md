# Laporan D10: keadaan analisa laptop dan Jurnal

Tanggal: 29 Desember 2026. Cabang `fitur/desain-desktop-20261228`. DD80 sampai DD84, DD47.

Claude tidak dijalankan di tahap ini. Keadaan alur diuji dengan tiruan.

## Selesai

- Belum ada analisa (DD80): "Pemeriksaan data", "Kesiapan laptop", penjelasan tombol, lalu kalimat "Belum pernah ada analisa".
- Keadaan laptop (DD81): kolom kanan berisi "Permintaan hari ini" dan "Yang terjadi saat tombol ditekan". Dialog, baris "TERSIMPAN", kotak gagal, dan judul bagian mengikuti 07d sampai 07g. Baris daftar menulis BERJALAN atau GAGAL.
- Batas harian dan batas waktu tetap dari konstanta (DD82).
- Jurnal (DD83): peringatan sampel kotak amber, sembilan angka dalam satu panel 103 px, Per arah dan Per keyakinan 204 px, saringan dan Ekspor CSV satu baris, baris 33 px, panel "Yang perlu diingat", dan tombol "Buka penjelasan angka" yang membuka tab Angka (DD47).
- Hitungan jurnal, saringan, dan isi CSV tidak diubah (DD84).

## Tabel cocok (1440 px, zoom 100%)

| Elemen | Kanvas | App | Hasil |
|---|---|---|---|
| Kolom kiri, tengah, kanan (07c sampai 07g) | 280 · 796 · 340, kanan di 1094, 182 | sama | sama |
| Ringkasan jurnal | 1428, tinggi 103 | lebar sama | sama |
| Per arah · Per keyakinan | 711×204, 6 px di bawah ringkasan | sama | sama |
| Permintaan hari ini | 340×198,5 sampai 241,5 | lebih pendek | beda (lihat bawah) |

Diuji di `test/desain/jurnal_laptop_test.dart`, juga 1080 dan 1920 tanpa overflow. Gambar: `hasil/D10/`.

## Beda dari kanvas, dengan alasan

- "Permintaan hari ini" tidak punya tabel Jam, Kode, Status, Lama: app tidak punya riwayat permintaan (DD8).
- Waktu per tahap, "Kapan terdeteksi", "Lihat log proses", dan baris "Penyebab gagal (pilih untuk melihat)" tidak dibuat: datanya tidak ada, atau hanya alat coba di kanvas.
- "Kesiapan laptop" tanpa butir "Masuk akun langganan": app tidak bisa membaca status masuk.
- Catatan "Bias seleksi" tanpa kalimat "Tanda * berarti arah diisi ulang": app tidak menandai arah yang diisi ulang.
- Peringatan penutup dialog tetap memakai kalimat app yang memuat "bukan saran investasi".
- Keterangan "dihitung menang sementara" pada TP1 pindah ke tooltip supaya baris ringkasan tetap 103 px; tag BELUM FINAL tetap.
- Banner contoh ilustrasi, sumber data, dan HANYA BACA tetap ada (DD6).

## PERLU DICEK

1. Saat saham belum pernah dianalisa, donat hasil dan Riwayat tidak tampil karena kolom kanan mengikuti 07c. Saham yang pernah dianalisa tetap ada di daftar kiri.
2. Di ketiga keadaan laptop, "Permintaan hari ini" tampil juga saat 0.
3. Warna `suksesLatar`, `suksesGaris`, `batalBg` dipakai untuk baris tersimpan dan kotak gagal (USULAN).

## Tes

- Baru: `test/desain/jurnal_laptop_test.dart`.
- Diperbarui: `layar_swing_test` (susunan 07c), `layar_jurnal_test` dan `riwayat_jurnal_test` (label tidak lagi huruf kapital).
