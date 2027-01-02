# A12: Broker flow kumulatif (menunggu keputusan K17)

---

Repo zyStock-terminal-dashboard, cabang `fitur/android`. Baca `CLAUDE.md`. A7 hijau. Commit `A12-android: ...`. Tidak push.

**Jangan mulai sebelum Ikhsan menjawab K17.** Rekomendasi: kerjakan setelah Broker summary jalan.

## Rancangan: baca dulu
Baca `docs/2026-12-07/rangkuman-implementasi-mobile-2026-12-07.md` bagian 4 (data) dan 5 (Tab Detail). Bila prompt ini berbeda dengan rangkuman, ikuti `CLAUDE.md` lalu rangkuman, dan laporkan bedanya.

## Desain: lihat dulu sebelum menulis UI
Sebelum membuat atau mengubah widget apa pun, buka SEMUA gambar ini dengan alat Read dan jelaskan singkat apa yang kamu lihat:
- `docs/android/desain/png/03-detail-bagian1.png`
- `docs/android/desain/png/03-detail-bagian2.png`
- `docs/android/desain/png/03-detail-bagian3.png`
- `docs/android/desain/png/03-detail-bagian4.png`
- `docs/android/desain/png/20-pilihbroker.png`
Ukuran, warna, dan jarak persisnya ada di HTML/CSS artboard yang sama di `docs/android/desain/sumber/`. Aturan bila berbeda ada di `docs/android/desain/README.md`.
Setelah layar jadi, ambil tangkapan layar app (`adb exec-out screencap -p`), bandingkan dengan gambar di atas, dan laporkan bedanya.

## Pemeriksaan
Grafik butuh net per broker per hari untuk banyak broker; sudah ada `netHarian(ticker, hari: 30)` di atas `v_broker_net_harian`, periksa apakah cakupan brokernya cukup. Baca `lib/features/detail/broker_flow/*`, `lib/core/broker/flow/*`, dan `broker_lanjutan_repository_live.dart`. Bila datanya tidak cukup, tulis kebutuhan di `docs/permintaan-skema.md` dan berhenti. Jangan membuat SQL di repo ini.

## Isi (artboard 20)
Harga di atas; garis Big, Ritel, dan broker terpilih; 7/15 hari; chip broker dengan tombol x; tombol + membuka lembar tambah broker (cari, filter Semua/Big/Ritel/Asing, maksimal 8 garis). Nama sekuritas: kontrak mencatat `broker_master` boleh dibaca, tetapi belum ada kode app yang membacanya; PERLU DICEK nama kolomnya di `docs/kontrak-data.md`. Bila tidak pasti, tampilkan kode broker saja. Garis dibedakan dengan pola/label, bukan warna saja. Fitur dimatikan bila `brokerFlowDinyalakan` false.

## Tes
Maksimal 8; broker tanpa data "-"; urutan kumulatif sama dengan fungsi `core/broker/flow`; lima status.

## Selesai bila
analyze bersih, tes hijau, angka cocok dengan panel Broker flow desktop.
