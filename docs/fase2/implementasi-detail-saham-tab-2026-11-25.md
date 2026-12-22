# Implementasi perubahan halaman Detail saham: tab bar dan widget Fundamental ringkas

Tanggal: 25 Nov 2026. Status: **USULAN** untuk bagian yang belum diputuskan; tata letak tab dan isi widget sudah diminta dan disetujui Ikhsan di thread desain (25 Nov). Acuan visual: kanvas "Desain Terminal zyStock", artboard "2 · Detail saham". Bila dokumen bertabrakan dengan kanvas, kanvas yang menang. Semua angka di kanvas adalah **data contoh** (BBCA, CUAN, DOOH, MMIX).

Dokumen ini adalah pelengkap tiga dokumen lain:
- `broker-flow/implementasi-tab-broker-2026-11-25.md`: isi tab **Broker** (Broker flow, panel Big vs ritel dan Net per hari).
- `fundamental/implementasi-tab-fundamental.md`: tab atas **Fundamental** (artboard 6), data, dan rasio. **Bagian "Detail saham (baris 4)" di dokumen itu sudah usang**; yang berlaku ada di bagian 4 di bawah.
- Dokumen ini: kerangka tab di Detail, isi tab Analisa, dan widget ringkas di tab Fundamental.

## 1. Ringkasan perubahan (hanya ini yang berubah di app)

| # | Perubahan | Tempat |
|---|---|---|
| 1 | Baris 2 Detail yang dulu tiga panel tetap diganti **tab bar tiga tab** | Detail saham |
| 2 | Tab **Broker** (default): Big player vs ritel, Net per hari, Broker flow (BARU) | Detail saham |
| 3 | Tab **Analisa**: panel lama dikelompokkan (swing, ML, berita), isi tidak berubah | Detail saham |
| 4 | Tab **Fundamental**: dua widget ringkas "Fundamental · ringkas" dan "Profil · ringkas" (BARU) | Detail saham |
| 5 | Tab navigasi atas baru **Fundamental** (artboard 6) | seluruh app |
| 6 | Item "Fundamental" ditambahkan di bar navigasi halaman lain | nav |

Tidak ada perubahan pada Teknikal, Broker summary, chart harga, watchlist, Swing, Berita, Orbit, IHSG, dan Sistem selain item navigasi di nomor 6. Panel Fundamental tidak masuk skor atau rekomendasi dan tidak dipakai di Swing.

## 2. Kerangka halaman Detail (revisi dari P11)

| Bagian | Sebelumnya | Sekarang |
|---|---|---|
| Header 40, nav 30, footer 26 | sama | sama |
| Baris 1 (watchlist, chart, Teknikal + Broker summary) | tinggi 860 | **tinggi 830** |
| Bawah baris 1 | baris 2 tinggi 330 (Berita, ML, Broker net 10 hari) | **tab bar tinggi 30** + jarak 6 + **area tab tinggi 420** |
| Tinggi halaman | 1740 | **1400** |

- **Tab bar**: tiga tombol (`role=tab`, `aria-selected`): **Broker**, **Analisa**, **Fundamental**. Tab aktif diberi garis bawah 2 px warna aksen dan teks tebal. Di kanan ada teks petunjuk satu baris yang berubah menurut tab:
  - Broker: "Big player vs ritel, net per hari, dan broker flow net kumulatif"
  - Analisa: "Analisa swing Claude, riwayat ML, dan berita"
  - Fundamental: "Ringkasan fundamental dan profil pemegang saham"
- **Tab bawaan: Broker.** Mengganti saham di watchlist atau tab cepat TIDAK mengubah tab aktif (USULAN; kanvas tidak mengatur). Apakah tab terakhir diingat antar sesi belum diputuskan (**PERLU DICEK**).
- Keyboard (USULAN): panah kiri/kanan berpindah tab, sesuai pola ARIA tablist.
- Hanya satu area tab yang dibangun pada satu waktu; gulir di dalam panel, bukan di halaman. Scrollbar disembunyikan di semua halaman (aturan h).

## 3. Tab Analisa (isi lama, hanya dipindah)

Grid tiga kolom, tinggi 420, jarak 6: **Analisa swing Claude 480 px | ML · riwayat prediksi 420 px | Berita (fleksibel)**.

Panel dan perilakunya sama persis dengan yang sudah dibangun (tombol salin kalimat permintaan swing, riwayat ML, Berita dengan cakupan dan sentimen). Tidak ada logika baru. Yang berubah hanya letak: tidak lagi dalam baris 2 tetap. Uji dimensi lama untuk baris 2 harus diganti dengan uji tab (bagian 6).

## 4. Tab Fundamental: dua widget ringkas

Grid dua kolom, tinggi 420: **"Fundamental · ringkas" (fleksibel) | "Profil · ringkas" 560 px**. Keduanya mengikuti saham terpilih di Detail dan masing-masing punya tombol **"Lihat lengkap ›"** ke tab atas Fundamental (membuka halaman itu dengan saham yang sama).

Detail hanya punya dua keadaan: **segar** (saham punya data) dan **kosong** (tidak punya data). Simulasi lima keadaan hanya ada di tab atas Fundamental. Saham tanpa data (mis. BBRI) menampilkan tag `○ KOSONG` dan "-", tanpa angka pengisi (aturan d).

### 4.1 Fundamental · ringkas

- **Header**: judul, tag status, "TTM Q3 2026" (periode), tombol Lihat lengkap.
- **Enam KPI** dalam grid 2 kolom x 3 baris (tinggi sekitar 400): PER (TTM), PBV, ROE (TTM), Kapitalisasi, Free float, Dividend yield. Tiap KPI punya nilai besar dan satu baris keterangan definisi ("harga ÷ EPS 12 bulan", "harga ÷ nilai buku", "laba 12 bulan ÷ ekuitas", "harga × saham beredar", "acuan Keystats", "dividen 12 bulan").
  - PER saat laba 12 bulan negatif: tulis "-" dengan keterangan "laba 12 bulan negatif" (bukan 0, bukan negatif).
  - Dividend yield 0 ditulis "0" bila datanya ada dan nol; "-" bila datanya tidak ada (catatan terbuka 1 di daftar field: DER dan dividen yang tampil "-" di terminal belum jelas nol atau kosong).
- **Bar pendapatan dan laba bersih 6 kuartal terakhir** (hanya 6 dari 8 kuartal yang tersedia di tab atas). Batang pendapatan dan batang laba berpasangan per kuartal; laba negatif digambar ke bawah garis nol dan berwarna merah, laba positif berwarna aksen. Angka batang ditulis di atas atau di bawah batang. Skala tinggi memakai nilai terbesar dari 6 kuartal; bila ada laba negatif, ruang ke bawah dicadangkan.
- **Teks YoY**: laba kuartal terbaru dibanding kuartal yang sama tahun lalu, dengan ▲/▼ dan +/−. Tidak dihitung bila kuartal pembanding nol (hindari pembagian dengan nol).
- Bila tidak ada laporan kuartalan: area batang diganti kotak putus-putus dengan teks "Belum ada laporan kuartalan untuk KODE. Tidak ada batang yang digambar dan tidak ada angka pengisi."

Rasio (PER, PBV, yield, market cap) dihitung **di app tiap hari** dari penutupan `price_history` dan empat angka per saham (`eps_ttm`, `nilai_buku_per_saham`, `dividen_ttm`, `saham_beredar`) sesuai putusan 25 Nov; lihat bagian 4.3 dan 4.4 di `implementasi-tab-fundamental.md`. Widget ringkas memakai fungsi murni yang sama dengan tab atas, jangan menulis ulang rumusnya.

### 4.2 Profil · ringkas (disusun vertikal, daftar bisa digulir)

Susunan atas ke bawah dalam panel 560 x 420 (permintaan Ikhsan 25 Nov: daftar yang panjang tidak boleh menambah tinggi layar):

1. **Strip atas tinggi 136**: donat 120 px (jari-jari 44, tebal 20, angka jumlah pemegang >1% di tengah dengan label "pemegang >1%") + tiga angka: **Jumlah pemegang saham** (dengan perubahan MoM, ▲/▼ dan +/−, dalam %), **Total pemegang >1%** (jumlah persentase), **Terbesar** (persentase pemegang pertama).
2. **Baris kepala tabel** (24 px): "Pemegang >1% · N", "Kepemilikan", "%", "Δ MoM".
3. **Daftar pemegang >1%**: wadah dengan tinggi mengikuti sisa panel (`flex:1`, `min-height:0`), **bisa digulir vertikal**, scrollbar disembunyikan. Baris 28 px: kotak warna, nama (satu baris, dipotong), batang tipis (panjang = persen / 60 dibatasi 100%), persen, Δ MoM dalam poin persentase ("pp"). Bila lebih dari 6 pemegang, ada pudar tipis (fade) di dasar daftar sebagai petunjuk ada baris di bawahnya.
4. **Baris "Publik lainnya (sisa 100%)"** terpaku di bawah daftar (tidak ikut tergulir): sisa dari 100% dikurangi jumlah pemegang >1%.
5. **Baris catatan** (22 px): "Profile · diperbarui 30 Okt 2026" di kiri dan, bila lebih dari 5 pemegang, "N pemegang · gulir daftar" di kanan.

Warna donat berputar di empat warna (biru, teal, ungu, kuning-jingga) dan sisa publik abu tua `#3B4B5E`. Warna bukan satu-satunya penanda: setiap baris punya nama dan persen. Contoh BBCA memakai 9 pemegang untuk menunjukkan gulir; saham dengan 1 sampai 3 pemegang tidak menggulir.

Keadaan kosong: cincin donat putus-putus abu, "-" di tengah dengan label "tidak ada data", semua angka "-", daftar diganti teks "Belum ada data pemegang saham untuk KODE. Tidak ada baris yang diisi."; baris Publik lainnya tidak ditampilkan.

Sumber: data Profile bulanan dari terminal Stockbit (tabel `fundamental_kepemilikan`, `fundamental_pemegang`, dibuat 24 Nov dan masih kosong). Nama pemegang tampil apa adanya dari sumber; di kanvas diganti "Pemegang A" dan seterusnya.

## 5. Navigasi (nomor 5 dan 6 di ringkasan)

- Urutan item bar navigasi atas: **Orbit, IHSG, Detail saham, Analisa swing, Berita, Fundamental, Sistem desain** (Sistem di kanan).
- Item **Fundamental** aktif di halaman Fundamental dan berupa tautan di Detail, Analisa swing, dan Berita.
- Di **Orbit** dan **IHSG** item itu hanya teks redup tanpa tautan (sama seperti item lain yang tidak berlaku di dua halaman tersebut di kanvas). Perilaku di app (apakah Orbit dan IHSG ikut menautkan semua tab) mengikuti pola nav yang sudah ada; **PERLU DICEK**.
- Halaman **Sistem desain** belum diperiksa untuk sebutan Fundamental.
- Di Swing, baris cek "Fundamental ditunda · dilewati" tetap ada; fundamental memang tidak dipakai di Swing.

## 6. Uji yang diminta

1. Tab bar: tiga tab; bawaan Broker; berpindah tab tidak membangun ulang chart harga di baris 1; mengganti saham mempertahankan tab; label petunjuk berubah menurut tab; panah kiri/kanan berpindah tab.
2. Dimensi: baris 1 tinggi 830, tab bar 30, area tab 420 pada lebar 1440 (ganti uji dimensi baris 2 lama).
3. Tab Fundamental: enam KPI; PER "-" bila laba negatif; "0" vs "-" untuk dividen; bar 6 kuartal dengan laba negatif; YoY tanpa pembagian nol; keadaan kosong (BBRI) tanpa angka pengisi.
4. Profil: daftar menggulir bila lebih dari 6 pemegang dan tidak menambah tinggi panel; baris Publik lainnya tetap terlihat; saham dengan 1 sampai 3 pemegang tanpa fade; keadaan kosong.
5. Tombol "Lihat lengkap" membuka tab atas Fundamental dengan saham yang sama.
6. Nav: urutan item, item Fundamental aktif/tautan/redup menurut halaman.

## 7. Urutan kerja yang disarankan (USULAN)

1. Kerangka tab bar dan pindahkan panel lama ke tab Analisa (tanpa logika baru), perbarui uji dimensi.
2. Tab Broker: pindahkan dua panel lama, lalu Broker flow (butuh data; lihat `implementasi-tab-broker-2026-11-25.md`, kerjakan dengan data contoh dulu).
3. Item navigasi Fundamental.
4. Tab atas Fundamental (`implementasi-tab-fundamental.md`).
5. Dua widget ringkas di tab Fundamental Detail, memakai fungsi murni dari langkah 4.

## 8. Hal terbuka

| # | Hal |
|---|---|
| 1 | Apakah tab terakhir diingat antar sesi dan apakah mengganti saham selalu mempertahankan tab (usulan: ya untuk ganti saham, tidak diingat antar sesi). |
| 2 | Catatan 1 sampai 4 di `fundamental/daftar-field-fundamental-2026-11-24.md` (DER/dividen "-", free float Keystats vs Profile, pembulatan terminal, prosedur pengambilan). |
| 3 | Batas umur data untuk status segar pada Fundamental dan Profil (Keystats mingguan, Profile bulanan). |
| 4 | Perilaku nav di Orbit dan IHSG, dan sebutan Fundamental di halaman Sistem desain. |
| 5 | Seluruh nama tabel `fundamental_*` bergantung pada migrasi yang sudah dibuat; app tidak menulis ke tabel itu (aturan b). |
