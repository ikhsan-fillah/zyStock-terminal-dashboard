# Semua saham, Watchlist, dan Broker

Permintaan Ikhsan, 27 Des 2026 18.16 WIB: tabel dan app masih memakai "watchlist" untuk semua saham. Yang diinginkan tiga daftar yang jelas.

## Struktur

| Daftar | Arti | Di database | Jumlah 27 Des |
|---|---|---|---|
| Semua saham | Semua yang datanya diambil | `watchlist.is_active` (tidak berubah) | 154 |
| Watchlist | Saham pilihan sendiri | kolom baru `watchlist.pilihan` | 39 setelah diisi |
| Broker | Saham yang data brokernya dikumpulkan, paling banyak 10 | `watchlist.broker_collect` (sudah ada) | 7 |

Watchlist dan Broker sama-sama dipilih dari Semua saham dan tidak saling bergantung.

## Kenapa kolom baru, bukan tabel baru
Tabel `watchlist` dipakai pengambil harga, sinyal, berita, fundamental, backfill, Jenuh bawah, dan pengumpul data broker lewat `is_active`. Bila arti `is_active` diubah menjadi "saham pilihan", 115 saham lain berhenti diperbarui. Dengan kolom baru, semua itu tetap jalan tanpa disentuh. Kekurangannya, nama tabel `watchlist` tetap berarti semua saham di dalam database. Di app, pengguna tidak melihat nama itu.

## Status keputusan
- **PUTUSAN** (27 Des 18.16 WIB): ada tiga daftar; Broker paling banyak 10 dan bebas dari Semua saham atau Watchlist.
- **USULAN**: kolom `pilihan`; penjaga batas 10 di database; isi awal 39 saham dari tangkapan layar 27 Des; bintang ★ untuk Watchlist; daftar yang pertama terbuka adalah Watchlist; panel dilebarkan 256 menjadi 276 px.
- **PUTUSAN** (27 Des 21.33 WIB, "setuju semua dari ke 4"):
  1. SQL 028 disetujui dan **sudah diterapkan** 27 Des malam. Hasil periksa: 154, 39, 7.
  2. Teks CLAUDE.md di bawah.
  3. "Watchlist saya" di app HP sekarang berisi saham Broker. Diganti menjadi Watchlist yang baru, di tahap W4.

Catatan: CLAUDE.md aturan k menyebut skema baru berupa tabel atau view baru. SQL 028 menambah kolom pada tabel lama, sama seperti `broker_collect` 22 Nov 2026. Menyetujui SQL 028 berarti menyetujui pengecualian ini juga.

Usulan teks CLAUDE.md aturan b, ditambahkan sesudah kalimat tentang `broker_collect`:
> (PUTUSAN Ikhsan 27 Des 2026 21.33 WIB) App desktop juga boleh mengubah kolom `pilihan` baris `watchlist` milik sendiri. Semua saham = `is_active`, Watchlist = `is_active` dan `pilihan`, Broker = `is_active` dan `broker_collect` (paling banyak 10).

## Bentrokan yang ditemukan di kode
- **★ sudah dipakai Orbit untuk saham B.** Kalau ★ menjadi Watchlist, tanda B di Orbit harus diganti huruf "B" (`orbit_scene.dart`, `panel_orbit.dart`).
- **Kolom yang belum ada membuat seluruh watchlist gagal dibaca**, karena app menyebut nama kolomnya. App wajib mencoba lagi tanpa `pilihan` (WL2).

## Hasil uji SQL 028 (Postgres 16 percobaan, bukan Supabase)
- Setelah dijalankan: 154 semua, 39 Watchlist, 7 Broker.
- Broker ke-11 ditolak saat diubah satu per satu, dua sekaligus, lewat baris baru, lewat pengaktifan ulang, dan saat dua sesi menulis bersamaan.
- Mengubah kolom lain saat Broker sudah penuh tetap boleh.
- App versi lama tetap bisa menambah saham. Pengguna lain tidak bisa melihat atau mengubah baris ini.
- Ke-39 saham sudah ada dan aktif di Supabase (dicek baca-saja 27 Des).

## Belum diuji
Kode app (belum ditulis). Kode dibaca dari GitHub cabang `fitur/chat-hp-20261227` (a85034f), bukan dari laptop.
