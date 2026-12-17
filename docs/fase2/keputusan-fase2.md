# Keputusan Fase 2 (Detail tab, Broker flow, Fundamental)

Dokumen spesifikasi di folder ini tidak diedit. Bila berbeda dengan berkas ini, yang berlaku berkas ini.

## PUTUSAN Ikhsan, 25 Nov 2026
- Cabang kerja `fase2/detail-tab`, bercabang dari `fase2/berita-live` (bukan `main`).
- Pesan commit tahap Fase 2: `D1`, `D2`, dan seterusnya (`p18` dan `p19` sudah terpakai 21 Nov). `D1` = P18 di panduan.
- Detail: baris 1 setinggi 830, bilah tab 30, area tab 420. Menggantikan susunan 900/340/380.
- Net per hari tetap empat grafik dan digulir di dalam panel.
- Pada lebar 1280, kolom tengah tab Broker sekitar 264 px diterima.
- Broker flow: titik pertama garis kumulatif = net hari pertama (bukan 0).
- Broker flow: broker yang tidak muncul pada hari tertangkap lengkap bernet 0. Bila hari itu tidak tertangkap atau `perlu_cek` karena barisnya kurang, garis diputus. Garis Big dan Ritel mengikuti aturan yang sama.
- Broker flow tahap D3 hanya mode sample; mode live menulis belum ada data. Membaca `broker_capture_batch` + `broker_summary_row` menjadi tahap terpisah sesudah isinya dicek.
- `bandar` tidak masuk Big (bertanda BELUM). Filter Asing tampil nonaktif sampai definisi broker asing ada.
- Bagian `fundamental_*` ditambahkan ke `docs/kontrak-data.md` tanpa kueri database, ditandai belum dicek (D4).
- Kueri snapshot fundamental hanya mengambil baris yang `source`-nya terisi.
- Yield dividen dua desimal; nol sungguhan "0,00%", tidak ada data "-".
- Tab navigasi Fundamental diaktifkan (mencabut penundaan K13). Urutan item nav tidak diubah.
- Halaman Fundamental disusun dari daftar panel di dokumen, tanpa artboard 6; dicocokkan sesudahnya.
- Rentang tampilan skala: PER 0-40, PBV 0-8, ROE 0-30%, DER 0-3; di luar rentang ditaruh di ujung, angka tetap ditulis.
- Donat: tiap pemegang di atas 1% ditambah satu "Publik lainnya" (sisa 100%); `persen_publik` ditulis terpisah.
- Perubahan jumlah pemegang ditulis sebagai jumlah dan persen.
- Widget ringkas di tab Fundamental Detail punya lima status, dengan logika yang sama dengan halaman penuh.
- "Lihat lengkap" nonaktif untuk saham tanpa penanda B, dengan keterangan "hanya saham ber-B".

## USULAN yang dipakai di kode (belum diputuskan)
- Mengganti saham mempertahankan tab. Tab tidak disimpan antar sesi aplikasi, tetapi diingat selama aplikasi terbuka.
- Panah kiri/kanan berpindah tab dan berputar di ujung.
- Tinggi area gambar chart Detail 670 (dulu 740), mengikuti turunnya baris 1.
- Broker flow: batch `janggal` dianggap tidak tertangkap. `perlu_cek` dengan baris lengkap dianggap lengkap.
- Broker flow: broker yang muncul pada hari tidak lengkap tetap dipakai angkanya; hanya garis kelompok yang putus.
- Broker flow: bila klasifikasi kelompok tidak terbaca sama sekali, garis Big/Ritel ditulis "-", bukan 0.
- Sumbu kiri diberi jarak 6% di kedua ujung (harfiah dari dokumen), jadi data yang semuanya positif mendapat satu tanda negatif di bawah nol.
- Langkah sumbu tidak pernah di bawah 1; tanpa nilai selain nol sumbu -1 sampai 1.
- Tanda sumbu harga belum dibulatkan ke tick IDX (Q11).
- Label ujung yang melewati dasar plot didorong ke atas.
- Rentang bawaan Broker flow 15H. Pilihan garis kembali ke bawaan saat saham diganti, dan seluruh pengaturan panel kembali ke awal saat berpindah tab bawah.
- Popup pilih broker setinggi area chart (292), bukan 346: di bawah baris chip tidak ada ruang 346.
- Status dimatikan memakai konstanta `brokerFlowDinyalakan`.
- Teks bukan watchlist menunjuk "tombol B di watchlist" (layar yang disebut dokumen sudah dihapus).
- Belum dibuat: tooltip hover, nama sekuritas di popup (`broker_master` belum dibaca).
- Fundamental: batas umur segar Keystats 14 hari dan Profile 40 hari, satu konstanta `batasUmurFundamental`.
- Fundamental: basi menang atas sebagian; baris tanpa `captured_at` tidak disebut segar; Profile sebagian hanya dari `kualitas`.
- Fundamental: harga basi hanya bila `v_price_freshness.status = 'basi'` (panel Harga juga menganggap `terlambat` basi).
- Chip Fundamental mengubah saham terpilih global; bila saham terpilih bukan ber-B, chip pertama yang ditampilkan.
- Donat tidak digambar bila ada persen pemegang yang tidak diketahui.
- Catatan terbuka 1-4 diringkas dari dokumen implementasi Detail bagian 8; berkas daftar field aslinya belum ada.
- Halaman Fundamental belum ikut diperbarui otomatis lewat Realtime.
- Fundamental ringkas: KPI 2 x 3 di kiri, batang 6 kuartal di kanan.
- Perubahan laba setahun = (kini - lalu) / |lalu|; pembanding rugi diberi keterangan.
- Profil ringkas: pudar dan "gulir daftar" muncul bila lebih dari 6 pemegang (dokumen menulis 5 untuk keterangan, padahal 6 baris muat). Δ MoM tidak ditulis "pp" karena satuannya belum dipastikan.
- Kapitalisasi di bawah satu triliun ditulis "Rp 850,0 B" (B = miliar, sama dengan angka ringkas broker).

## Revisi tab Broker, 26 Nov 2026
Permintaan Ikhsan:
- Big player vs ritel membaca batch 7D, 1M, 3M (mencabut batasan "hanya Latest").
- Lebar tiga panel tab Broker disesuaikan supaya bar net per hari tidak berjauhan.
- Broker flow mode live dibuat sekarang (mencabut "D3 hanya sample").

USULAN yang dipakai di kode:
- Net per hari paling lebar 380 px; kelebihannya 30% ke Big player vs ritel (sampai 520) dan sisanya ke Broker flow. Lebar bar harian 60% kolom, 3 sampai 14 px.
- Broker flow live: batch Latest, investor semua, satu batch per tanggal (tangkapan terbaru). Hari lengkap bila jumlah baris beli dan jual tidak kurang dari `summary.buyer` dan `summary.seller`; tanpa angka itu hanya mutu `ok`. Lot tidak terbaca membuat hari tidak lengkap.
- Kolom yang dipakai sama dengan yang sudah dibaca panel lain. Hasilnya belum dicocokkan dengan isi database.

## Revisi kedua tab Broker, 26 Nov 2026
PUTUSAN Ikhsan:
- Baris kesimpulan BIG/RITEL di panel Big player vs ritel diambil dari net top 5 rentang terpilih (Latest, 7D, 1M, 3M). Menggantikan huruf server di panel ini; Orbit dan Pemindai tetap memakai huruf server.
- Garis Big dan Ritel tetap digambar pada hari yang barisnya kurang, dari anggota yang tertangkap. Mencabut bagian aturan 25 Nov yang memutus garis kelompok.
- Net per hari sedikit lebih lebar, Broker flow dipersempit, jarak antarbar dirapatkan.

USULAN: net per hari paling lebar 460, Big player vs ritel sampai 620 (tiga batangnya tetap dibatasi 360), sisanya Broker flow. Bar net per hari 70% kolom (3-22 px), badan candle 65% (5-28 px).

Hasil kueri baca-saja 26 Nov (izin Ikhsan: `broker_capture_batch`, `broker_summary_row`, `broker_group`):
- Batch Latest tersedia untuk 20, 23, 24, 25 Nov (lima saham).
- Tangkapan paling banyak 25 baris per sisi. Hari yang kedua sisinya lengkap: BBCA 0 dari 4, CUAN 0, DOOH 1, CBRE 4, MMIX 4.

## Revisi ketiga tab Broker, 26 Nov 2026
Keluhan Ikhsan: data harian memang baru 4 hari, tetapi net per hari dan Broker flow terlihat belum dihitung (batang kosong bergaris, garis tidak utuh).

USULAN yang dipakai di kode (menunggu penilaian Ikhsan):
- Net per hari: hari "perlu cek" digambar sebagai batang terisi dengan tanda "!" di garis nol. Menggantikan "batang kosong bergaris" (revisi 22 Nov).
- Net per hari dan Broker flow: hari sebelum data dimulai tidak digambar. Hari bolong sesudahnya tetap ditandai. Keterangan cakupan tetap menghitung seluruh rentang.
- Batang net per hari sampai 72 px, badan candle sampai 56 px.

Hasil kueri baca-saja 26 Nov (izin Ikhsan: tabel broker):
- `broker_daily` kosong. Data harian hanya dari batch Latest.
- BBCA: baris yang tersimpan mencakup minimal 98,5% lot tiap sisi pada 20, 23, 24, 25 Nov (dibanding `summary.net_volume`).

## Belum diputuskan (masih terbuka sesudah D7)
- Definisi broker "asing" untuk filter.
- Izin baca-saja Supabase untuk mencocokkan kolom fundamental.
- Lokasi dokumen `daftar-field-fundamental`, `permintaan-skema-fundamental`, `prosedur_fundamental`, dan draf SQL.
