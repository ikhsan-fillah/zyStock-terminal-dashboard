# Rangkuman kanvas mobile Android zyStock (6 Des 2026)

Kanvas: https://claude.ai/artifact/RCyifw9n2DmFG3QbHLk3N4 (21 artboard). Logo PNG/SVG: /mnt/project-files/zystock/android/logo/.
Status: desain disukai Ikhsan ("bagus banget"). Semua angka dan judul berita di kanvas adalah data contoh. Belum ada kode app.

## 1. Sistem visual (PUTUSAN Ikhsan, khusus HP, terpisah dari ZyColors/IBM Plex desktop)
- Tema gelap saja (K6). Dasar #0E1220, permukaan #171D31 / #20273F / #2A3250, garis #262D47.
- Teks #EEF0F8, teks 2 #A9B0C8, teks 3 #98A0BA (dinaikkan agar kontras cukup).
- Blok lavender #B8B2FF (hero, pilihan aktif), kunyit #F5C451 (perlu perhatian), naik #4BE3A0, turun #FF7A8A.
- Fonta: Bricolage Grotesque (judul, angka besar) + Plus Jakarta Sans (isi, tabular-nums). Tanpa label huruf kapital.
- Skala huruf 12/13/15/17/20/24/32/44/64/96/120. Radius hero 32, kartu 24, dalam 16. Jarak antarbagian 28. Target sentuh min 44 px.
- Navigasi: dock pil mengambang 3 tab (IHSG, Detail, Analisa).
- PUTUSAN 6 Des: SEMUA ▲▼ diganti ikon garis tren naik/turun (SVG), tanda +/− tetap; ◆ untuk netral tetap. Ini menyimpang dari aturan f CLAUDE.md, jadi aturan f perlu diperbarui untuk Android saat implementasi.
- Status data memakai ikon ● ◐ ○ ⊘ + tag teks (enum segar/sebagian/basi/kosong/dimatikan).

## 2. Logo (PUTUSAN K13)
Konsep A "Z yang naik": garis Z ink di squircle lavender, ujung bawah naik dengan panah, diperbesar (skala 1,36). Saat implementasi: adaptive icon Android butuh foreground terpisah dengan zona aman (padding), jangan pakai PNG 1:1 apa adanya.

## 3. Daftar artboard
1 Masuk | 2 Tab IHSG | 3 Tab Detail saham | 4 Analisa (segmen Analisa) | 5 Analisa (segmen Jurnal) | 6 Rincian analisa | 7 Lembar cari saham | 8 Chart layar penuh landscape | 9 Ringkasan malam | 10 Pengaturan | 11 Offline dan data basi | 12 Logo | 13 Detail, Teknikal saham | 14 Notifikasi di laci Android | 15 Izin notifikasi pertama kali | 16 Keadaan pertama kali | 17 Teks sistem 200% | 18 Saring saham lengkap | 19 Berita per saham | 20 Lembar tambah broker flow | 21 Lembar pilih sektor

## 4. Isi per layar (ringkas)
- IHSG: hero IHSG + chart + pilihan rentang, watchlist (baca saja), widget Saring saham, Teknikal IHSG (gauge Stoch RSI), status data, swing IHSG, ML IHSG, Berita pasar.
- Saring saham (widget di IHSG): satu baris chip geser horizontal Akum, Dist, Sinyal naik, Sinyal turun, Perhatian, masing-masing dengan jumlah saham. Daftar di bawahnya 5 saham, lalu "Lihat semua N saham" ke artboard 18 (tidak ada gulir di dalam gulir). Artboard 18: chip yang sama, filter Sektor, segmen BIG/RITEL, ringkasan, kelompok Akumulasi/Distribusi/Campur/Belum ada data dengan kolom 7D/1M/3M.
  - Aturan kategori sama dengan tab Orbit desktop: A = net beli, D = net jual; konsisten bila 7D = 1M; RITEL dihitung sendiri; hanya saham B; tanpa kata "bagus/waspada".
  - Sinyal naik/turun = 6 komponen teknikal, USULAN, belum di-backtest, bukan prediksi.
- Detail: harga + candle 60 bar (MA20, MA50, toggle indikator), strip analisa swing (kunyit), Teknikal ringkas, segmen "Lebih dalam" Broker / Teknikal saham.
  - Broker: Broker summary (rentang Latest/7D/1M/3M + Semua/Asing, top 5 beli/jual dalam lot), BIG dan RITEL 7D/1M/3M, Big player vs ritel (1M, saham B), Net broker per hari, Broker flow kumulatif (baru), Berita saham (baru), Sinyal ML (prob_up vs base_rate 0,27, pendukung minor, tetap tampil).
- Analisa: daftar analisa dengan status level; Jurnal: win rate = (TP1+TP2)/(TP1+TP2+SL) dengan Wilson 95%, ambang sampel 30 (PUTUSAN 4 Des); Rincian: keputusan Claude (Up/Down/Sideways trend), keyakinan 1-5 (menilai rencana, bukan arah), tangga level baca saja, "Mendekati level" 2%.
- Ringkasan malam + notifikasi: satu ringkasan ~22.00 WIB hari bursa (PUTUSAN).
- Pengaturan: notifikasi (yang mati bawaan: ML, berita, fundamental), hanya saham B.

## 5. Tambahan 6 Des malam (USULAN, desain sudah ada, menunggu persetujuan implementasi)
1. Berita per saham di Detail: bilah sentimen 7 hari, 3 judul berlabel Positif/Netral/Negatif, "Lihat semua" ke artboard 19 (filter sentimen, per tanggal). "0 berita" bila pengambilan berjalan tapi kosong, "-" bila belum terambil (aturan d). Label sentimen dari model, bisa keliru.
2. Broker flow kumulatif di tab Broker: garis Big, Ritel, beberapa broker; harga di atas; 7/15 hari; chip dengan x; tombol + membuka lembar tambah broker (artboard 20: cari, filter Semua/Big/Ritel/Asing, maks 8 garis). Nama broker dari broker_master.nama_sekuritas.
3. Rentang Latest/7D/1M/3M di Broker summary. PERLU DICEK: batch 7D/1M/3M ada di Supabase, tetapi per catatan 23 Nov view v_broker_kategori_rentang hanya membaca batch Latest.
4. Filter sektor IDX-IC di Saring saham (artboard 21, 11 sektor + "Belum ada sektor"). PERLU DICEK: tabel sektor belum ada di Supabase; filter aktif setelah tabel siap (lewat thread ML, aturan k).

Tetap fase 2 (keputusan 6 Des): Fundamental, Peta panas, Pemindai lengkap. Saring saham sudah mencakup sebagian fungsi Pemindai. Tidak ada fitur desktop lain yang disarankan masuk fase 1.

## 6. Catatan untuk implementasi
- Token warna/fonta Android terpisah dari ZyColors; fonta dibundel (bukan google_fonts runtime).
- Grafik broker flow dan net harian butuh net per broker per hari untuk banyak broker; sumbernya lewat permintaan-skema bila belum ada.
- Aturan b tetap: app hanya membaca Supabase; watchlist di Android baca saja.
