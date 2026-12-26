# Laporan C4 — riwayat dan hapus chat di HP

27 Des 2026. Cabang `fitur/chat-hp-20261227` (belum di-push).

## Selesai

- Layar Riwayat (tombol jam di kepala layar chat): urut kegiatan terakhir, saringan "Semua" dan kode yang ada, keterangan "23 Des 20.41, 4 pesan" atau "Menunggu laptop". Chat tanpa pertanyaan atau yang hanya dibatalkan tidak tampil (CP23). Mengetuk baris membuka chatnya.
- Hapus satu: geser ke kiri (GB1, GB2; baris keluar lalu menutup) atau ikon hapus (GB5), pesan "Chat dihapus" dengan "Urungkan". Server baru dihapus sesudah 5 detik. App atau sesi berakhir sebelum itu: chat tidak jadi terhapus. Gagal: chat muncul lagi dengan "Chat tidak terhapus. Coba lagi." (CP24)
- Hapus semua dengan konfirmasi; menghapus semua, bukan hanya yang tersaring (CP25).
- Kaki layar memuat kalimat penghapusan otomatis 30 hari (CP26).
- Offline: chat yang tersimpan di HP tetap terbaca (CP27); simpanannya dibuang saat keluar akun seperti cache lain.

Berkas baru: `lib/features/seluler/layar_riwayat_chat_hp.dart`. Diubah: `geser_baris_hp.dart` (opsi `keluar`; daftar "Perlu keputusan" tidak berubah), `ChipPil` (warna terpilih bisa diganti), ikon baru riwayat dan sampah.

## Tes

- `test/features/seluler/riwayat_chat_hp_test.dart`: semua kasus di daftar tahap C4.
- Tangkapan layar dibandingkan dengan acuan 40.
- `flutter analyze` bersih; `flutter test` penuh lulus.

## Tidak dikerjakan

- Lampiran gambar (C5, menunggu SQL 027).
- Menu busur (B1).
- Belum dicoba di HP sungguhan dengan Supabase. Penghapusan di server sungguhan belum pernah dijalankan dari kode ini.

## Beda dari gambar

- Konfirmasi "Hapus semua" memakai lembar bawah yang sudah ada (LB), bukan kartu mengambang.
- Tautan "Lihat geraknya" milik prototipe tidak dipakai.
- Urutan chip mengikuti urutan kemunculan di daftar.
- Kalimat kaki: "Chat di HP dihapus otomatis 30 hari sejak pertanyaan terakhirnya." ("sejak pertanyaan terakhir" USULAN, CP26).
- Kartu "HP sedang offline" juga tampil di Riwayat (USULAN).

## PERLU DICEK

- "Urungkan" hanya ada untuk hapus yang paling akhir: pesan bawah hanya satu, jadi hapus kedua menggantikan yang pertama, dan yang pertama tetap terhapus.
- Bila app pindah ke latar (bukan ditutup) dalam 5 detik, penghapusan tetap jalan.
