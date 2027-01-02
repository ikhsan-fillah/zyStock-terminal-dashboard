# A7: Detail, chip Broker

---

Repo zyStock-terminal-dashboard, cabang `fitur/android`. Baca `CLAUDE.md` dan `docs/fase2/implementasi-tab-broker-2026-11-25.md`. A6 hijau. Commit `A7-android: ...`. Tidak push.

## Rancangan: baca dulu
Baca `docs/2026-12-07/rangkuman-implementasi-mobile-2026-12-07.md` bagian 4 (data) dan 5 (Tab Detail). Bila prompt ini berbeda dengan rangkuman, ikuti `CLAUDE.md` lalu rangkuman, dan laporkan bedanya.

## Desain: lihat dulu sebelum menulis UI
Sebelum membuat atau mengubah widget apa pun, buka SEMUA gambar ini dengan alat Read dan jelaskan singkat apa yang kamu lihat:
- `docs/android/desain/png/03-detail-bagian1.png`
- `docs/android/desain/png/03-detail-bagian2.png`
- `docs/android/desain/png/03-detail-bagian3.png`
- `docs/android/desain/png/03-detail-bagian4.png`
Ukuran, warna, dan jarak persisnya ada di HTML/CSS artboard yang sama di `docs/android/desain/sumber/`. Aturan bila berbeda ada di `docs/android/desain/README.md`.
Setelah layar jadi, ambil tangkapan layar app (`adb exec-out screencap -p`), bandingkan dengan gambar di atas, dan laporkan bedanya.

## Baca dulu
`lib/features/detail/broker/*`, `lib/features/detail/broker_flow/data_broker_flow.dart`, `lib/core/broker/*`, `lib/data/repositories/broker_repository*.dart`, `broker_lanjutan_repository*.dart`, `kategori_broker_repository*.dart`.

## Isi (urut)
1. Broker summary: Semua/Asing, 5 beli dan 5 jual teratas dalam lot.
2. BIG dan RITEL 7D/1M/3M.
3. Big player vs ritel (1M, hanya saham B).
4. Net broker per hari, dengan penanda hari bolong/janggal/perlu cek yang sama dengan desktop.
5. Sinyal ML: `prob_up` dibanding `base_rate` 0,27, pendukung minor, tetap tampil.
Broker flow kumulatif dikerjakan di A12, berita di A11.

## Keputusan terbuka
K18 (rentang Latest/7D/1M/3M di Broker summary): tampilkan Latest saja; sembunyikan chip 7D/1M/3M sampai view diperbarui lewat thread ML, karena menurut dokumen kebutuhan `v_broker_kategori_rentang` hanya membaca batch Latest. Kode app tidak merujuk view itu (BIG dan RITEL memakai `v_broker_kategori`): PERLU DICEK di kontrak. Jangan membuat SQL di repo ini; tulis kebutuhan di `docs/permintaan-skema.md`.

## Aturan
Data broker 22 Nov hanya untuk beberapa saham dan sebagian `perlu_cek`; tampilkan status sebagian apa adanya. Data Stockbit hanya untuk riset pribadi: tidak ada bagikan atau ekspor.

## Tes
Toggle Semua/Asing; 5 teratas; saham bukan B tidak menampilkan Big player vs ritel; null "-", nol "0"; lima status; teks 2,0 tanpa potongan (tabel jadi kartu bila tidak muat).

## Selesai bila
analyze bersih, tes hijau, angka cocok dengan Detail desktop untuk saham dan tanggal yang sama (cocokkan 2 saham, laporkan).
