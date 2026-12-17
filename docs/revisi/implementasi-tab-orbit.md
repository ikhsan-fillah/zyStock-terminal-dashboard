# Implementasi tab Orbit (zyStock, Flutter desktop)
> Salinan repo (22 Nov 2026). Tahapan fitur tambahan selain Orbit: `docs/revisi/tahapan-fitur-tambahan.md`. Prompt awal: `docs/revisi/prompt-claude-code-fitur-tambahan.md`.


Dokumen ini untuk thread eksekusi (bukan thread desain). Sumber kebenaran desain: artboard `1c · Tab Orbit` (file `MainOrbit.dc.html`) di kanvas "Desain Terminal zyStock". Keputusan Ikhsan lain ada di `revisi-app-detail-saham-2026-11-22.md` (bagian 4g sampai 4p). Bila dokumen ini bertabrakan dengan kanvas, KANVAS yang menang; bila bertabrakan dengan bagian lama di rangkuman, dokumen INI yang menang.

Label: **PUTUSAN** = sudah disetujui Ikhsan. **USULAN** = usulan Claude, belum diputuskan. **TERBUKA** = butuh jawaban. **VERIFIKASI** = fakta teknis yang belum Claude cek (jangan dianggap benar sebelum dicek ke dokumentasi atau kode).

Status verifikasi desain: tampilan 3D di kanvas BELUM pernah dirender penuh oleh Claude; logika diuji lewat skrip saja. Semua angka di kanvas adalah CONTOH (seri harga acak-tetap). Jangan menyalin angka kanvas ke app.

---

## 0. Ringkasan satu paragraf

Tab Orbit adalah halaman pertama saat app dibuka (PUTUSAN). IHSG menjadi "matahari" di tengah, 100 saham (semua saham di database yang punya data teknikal 5 tahun) menjadi "planet" 3D yang dikelompokkan per sektor. Jarak dari matahari = |harga vs MA20|, warna = naik/turun hari itu, ukuran = volume terhadap rata-rata 20 hari, benang putus-putus mengalir = volume ≥ 2×. Pengguna dapat memutar, zoom, klik untuk terbang ke saham/sektor, memfilter (B, akumulasi, distribusi, perhatian, sinyal naik/turun), mencari kode, dan menggeser waktu 10 hari ke belakang. Tidak ada klaim prediksi; sinyal hanya deskripsi aturan dan belum di-backtest.

## 1. Persiapan (urutan kerja sebelum menulis UI)

### 1.1 Data yang harus ada lebih dulu

| Kebutuhan | Status | Tindakan |
|---|---|---|
| `price_history` (harga EOD Yahoo) | Ada (118 ticker per 18 Nov 2026, 5 tahun hanya untuk sebagian) | Pilih saham "punya data teknikal 5 tahun" lewat view (lihat 1.2). Saham tanpa data cukup TIDAK digambar. |
| **Sektor per saham** | **BELUM ADA** | Buat tabel sektor di Supabase (1.2). Prioritas Ikhsan: ini yang pertama (keputusan 22 Nov: "bikin di Supabase dulu"). Isi harus dari sumber terverifikasi; klasifikasi di kanvas hanya contoh. |
| MA20, MA50, Stoch RSI 14·14·3·3, MACD 12·26·9, volume rata-rata 20 hari | Belum ada sebagai kolom | Hitung di server (view atau fungsi), jangan di app (satu sumber angka untuk tab Orbit, IHSG, Detail). |
| Kategori big player dan ritel (7D/1M/3M) | Ada sebagian: fungsi `broker_range_*` dan tabel `broker_group` (35 dari 89 broker diklasifikasi, 4 ritel) | Sediakan view yang mengembalikan huruf `A/D/spasi` per rentang (lihat 3.4). Hanya saham watchlist broker yang punya data. |
| Sinyal arah | Belum ada | Tabel `sinyal_harian` (lihat 3.5). |
| Login | Wajib: semua tabel hanya punya policy `authenticated` (temuan 19 Nov) | App login email+password; Orbit membaca lewat sesi login. |

### 1.2 Usulan skema Supabase (USULAN; belum dijalankan, butuh persetujuan Ikhsan sebelum migrasi)

Hati-hati: ini perubahan database produksi. Jalankan di thread yang berwenang dan lewat migrasi, bukan dari app. App hanya memegang publishable key dan harus baca-saja (catatan: policy tabel milik pengguna saat ini ALL, bukan baca-saja; keputusan RLS masih menunggu Ikhsan).

```sql
-- USULAN, belum dijalankan
create table sektor_master (
  id text primary key,          -- 'keu','ene','tam',...
  nama text not null,
  urut int not null,
  warna text                    -- hex, opsional (warna juga bisa di app)
);
create table emiten_sektor (
  kode text primary key,        -- kode saham
  sektor_id text not null references sektor_master(id),
  sumber text not null,         -- mis. 'IDX-IC' atau 'manual'
  diverifikasi_pada date        -- null = belum diverifikasi
);
```

Sektor di kanvas (10 kelompok, CONTOH): Keuangan, Energi, Tambang & bahan baku, Konsumer primer, Konsumer siklikal, Kesehatan, Properti, Teknologi, Infrastruktur, Industri & logistik. TERBUKA: apakah memakai 11 sektor resmi IDX-IC atau 10 kelompok ini; klasifikasi resmi per kode **harus diverifikasi ke sumber IDX**, jangan dikarang. Saham tanpa sektor: jangan dihilangkan; masukkan ke gugus "Lainnya" atau sembunyikan dengan pesan (TERBUKA).

### 1.3 View/tabel hitungan harian yang dibaca Orbit (USULAN)

`v_orbit_harian(kode, tanggal, tutup, ubah_pct, vs_ma20_pct, vs_ma50_pct, stoch_k, stoch_d, macd, macd_sinyal, vol_rasio, perhatian_alasan, c20, m2050, kd, ms, m0, vc)` untuk 11 tanggal bursa terakhir (hari ke-0 sampai ke-10 ke belakang). Kolom `c20…vc` adalah komponen sinyal (-1/0/+1, lihat 4.9). Alternatif: tabel `sinyal_harian` yang sama dipakai tab IHSG dan Detail. Untuk IHSG (matahari): baris yang sama dengan kode `IHSG` ditambah MA20, MA50, Stoch RSI %K, support/resist pivot.

### 1.4 Prasyarat Flutter (VERIFIKASI semua versi paket)

- Flutter desktop, Windows dulu (macOS lewat GitHub Actions nanti). Stack yang sudah diputuskan: Riverpod (state + DI), arsitektur feature-first berlapis, hasil bertipe `Result/Failure`. Ikuti skill/aturan repo app yang sudah ada.
- Tidak perlu engine 3D dan tidak perlu paket 3D. Cukup `CustomPainter` + `AnimationController`/`Ticker` + `Listener`/`GestureDetector`/`MouseRegion`. Jangan menambah dependensi tanpa audit (aturan dependency hygiene proyek).
- Tidak ada API Supabase yang boleh dikarang: cek nama fungsi klien (`supabase_flutter`) ke dokumentasi saat menulis repositori.

### 1.5 Keputusan yang sudah final (jangan ditanyakan ulang)

- Nama tab "Orbit"; urutan navigasi: Orbit | IHSG | Detail saham | Analisa swing | Berita | Fundamental (ditunda). Tab pertama saat buka: Orbit.
- Jarak = |vs MA20| (bukan korelasi). Benang hanya penghubung visual, BUKAN korelasi; tulis ini di legenda.
- Neon dipertahankan seperti versi sekarang (glow sedang). Jangan menambah halo ekstra; Ikhsan menilai versi lebih terang "terlalu cerah".
- Akumulasi selalu hijau, distribusi selalu merah (BIG maupun RITEL). Kata "bagus"/"waspada" TIDAK ditampilkan di UI (arti hanya untuk pengembang: BIG akumulasi sinyal baik; ritel akumulasi sinyal buruk).
- Tanpa batang/keterangan "cakupan klasifikasi 35 dari 89" di UI.
- Tidak ada preview orbit di tab IHSG (dibatalkan).
- Layar utama lama (Main) dihapus; tidak ada watchlist di Orbit selain filter B.

## 2. Arsitektur

### 2.1 Struktur fitur (USULAN, sesuaikan dengan konvensi repo)

```
lib/features/orbit/
  domain/        # tipe murni, tanpa Flutter
    orbit_stock.dart          # OrbitStock, OrbitDay (11 hari), SectorInfo
    orbit_math.dart           # proyeksi, radius, posisi (fungsi murni, mudah diuji)
    orbit_signal.dart         # sinyalOf(), kategori big/ritel
    orbit_filters.dart        # predikat filter
  data/
    orbit_repository.dart     # baca view/tabel Supabase -> OrbitSnapshot (Result)
  state/
    orbit_view_state.dart     # kamera, filter, pilihan, waktu (immutable)
    orbit_notifier.dart       # satu Notifier; satu-satunya jalur tulis
  ui/
    orbit_screen.dart         # layout panel di atas kanvas
    orbit_canvas.dart         # CustomPaint + gestur (satu widget OrbitView)
    orbit_painter.dart        # painter bodoh: menerima Scene immutable
    panels/                   # orbit_market_panel, legend_panel, selection_card,
                              # market_condition_panel, time_controls
```

Prinsip: painter tidak menghitung bisnis; ia menerima `OrbitScene` (daftar planet sudah diproyeksikan, urut kedalaman) dan menggambar. Fungsi proyeksi dan hit-test memakai SATU transformasi yang sama (jangan menurunkan skala dua kali).

### 2.2 Widget bersama `OrbitView`

Satu widget dengan parameter mode: `full` (halaman Orbit) dan, bila nanti diperlukan, `compact`. Preview di tab IHSG dibatalkan, jadi hanya `full` yang dibuat sekarang; jangan membangun mode compact lebih awal.

## 3. Model data

### 3.1 Tipe inti

```dart
// ilustrasi bentuk; sesuaikan konvensi repo (immutable, value equality)
class OrbitDay {   // satu hari bursa untuk satu saham
  final double tutup, ubahPct, vsMa20Pct, vsMa50Pct, volRasio;
  final double? stochK, stochD;
  final String perhatianAlasan;         // '' jika tidak ada
  final SignalComponents sinyal;        // c20,m2050,kd,ms,m0,vc  (-1/0/+1)
}
class OrbitStock {
  final String kode;
  final bool isB;                       // saham B (watchlist broker)
  final String sektorId;
  final List<OrbitDay> hari;            // index 0 = hari terakhir, 1..10 = ke belakang
  final BrokerCategories? broker;       // null = tidak ada data broker
}
class BrokerCategories { final String big, ritel; }  // 3 huruf '7D','1M','3M': 'A','D',' '
```

Saham dengan `hari.length < 11` atau tanpa teknikal: tidak masuk Orbit (atau ditandai "data belum masuk" di daftar saja, TERBUKA).

### 3.2 Matahari (IHSG) pada hari ke-k

Tutup, ubah (nilai dan %), MA20, MA50, Stoch RSI %K, support dan resist pivot (zigzag/pivot 150 hari, jendela ±3, sama dengan chart IHSG). Tag tren: NAIK bila tutup > MA20 > MA50; TURUN bila tutup < MA20 < MA50; selain itu CAMPURAN.

### 3.3 Atribut yang harus ditulis "-" bila kosong

Tidak ada angka pengisi. Data kosong ditulis `-` atau `—`, bukan 0. Saham tanpa broker: kolom kategori `—`.

### 3.4 Kategori big player dan ritel

Per rentang 7D, 1M, 3M: net beli kelompok = A (akumulasi), net jual = D (distribusi), berapa pun kecilnya. BIG = broker berkelompok BIG; RITEL = broker berkelompok RITEL. Ritel TIDAK diturunkan dari BIG. Spasi = belum ada hari terisi pada rentang itu. String disimpan sebagai tiga karakter, mis. `ADD`.

Konsisten bila 7D dan 1M sama. Ditulis dengan menggabungkan rentang yang cocok: `▲ AKUM 7D·1M·3M`, `▲ AKUM 7D | ▼ DIST 1M·3M`. 3M opsional untuk aturan konsisten.

### 3.5 Sinyal arah (aturan awal, belum di-backtest, bukan prediksi)

Komponen -1/0/+1: (1) harga vs MA20; (2) MA20 vs MA50; (3) Stoch RSI %K vs %D; (4) MACD vs garis sinyal; (5) MACD vs 0; (6) volume ≥ rata-rata 20 hari searah ubah harian (+1 bila ubah>0, -1 bila ubah<0, 0 bila volume di bawah rata-rata). Broker (opsional, hanya bila ada): BIG konsisten akumulasi +1 / distribusi -1; RITEL konsisten akumulasi -1 / distribusi +1. `maks` = 6 atau 7 atau 8 (jumlah komponen yang ada). Rasio = skor/maks; ≥ +0,5 NAIK; ≤ -0,5 TURUN; selain itu NETRAL. Teks: `↗ NAIK +4/6`, `→ NETRAL +1/6`, `↘ TURUN −4/7`. Tooltip menyebut tiap komponen, "Tanpa broker" atau "Termasuk broker", dan "belum di-backtest, bukan prediksi". Pada time scrub, broker hanya dipakai untuk hari terakhir (hari ke-0). Hitung di server (`sinyal_harian`); app hanya menampilkan.

## 4. Rumus dan logika (angka di bawah adalah nilai kanvas; PUTUSAN kecuali dikatakan lain)

### 4.1 Koordinat dunia dan proyeksi

- Dunia 3D: sumbu x kanan, y BAWAH (positif ke bawah), z ke arah kamera. Matahari di (0,0,0).
- Kamera: yaw (putar horizontal) lalu pitch (miring). Default `yaw=0.6`, `pitch=0.35` (radian), `zoom=1`. Pitch dibatasi [-1.3, 1.3]. Zoom dibatasi [0.6, 2.6].
- Fokus kamera `focus=(fx,fy,fz)` (default 0,0,0). Titik dunia p diproyeksikan:
  1. `q = p - focus`
  2. putar yaw: `x1 = q.x*cos(yaw) + q.z*sin(yaw)`; `z1 = -q.x*sin(yaw) + q.z*cos(yaw)`
  3. putar pitch: `y2 = q.y*cos(pitch) - z1*sin(pitch)`; `z2 = q.y*sin(pitch) + z1*cos(pitch)`
  4. perspektif: `sc = F / (F - z2)` dengan `F = 1000`
  5. layar: `X = cx + x1*sc*zoom`, `Y = cy + y2*sc*zoom` (cx,cy = pusat area kanvas; di kanvas 720,430 dari area 1440×860).
- Matahari dirender di proyeksi titik (0,0,0) sehingga ikut bergeser saat kamera terbang.
- Depth untuk urutan gambar dan redupnya: `z2`. `depth = 0.45 + 0.55*clamp((z2+300)/600, 0, 1)`.
- Urutan gambar: urut `z2` naik (jauh dulu). Matahari digambar di atas benang tetapi di bawah planet yang lebih dekat (kanvas: z-index 1000 untuk matahari, planet 1000+z2).

### 4.2 Sektor dan arah gugus

- 10 arah sektor di bola dengan spiral Fibonacci: untuk `i = 0..9`: `y = 1 - 2*(i+0.5)/10`, `r = sqrt(1-y²)`, `th = i*2.399963 + 0.4`, `dir_i = (cos(th)*r, y, sin(th)*r)`.
- Posisi dasar tiap saham: arah "jitter" di dalam kerucut (setengah sudut `0.52*sqrt(u)` rad, u acak 0..1, fase acak) di sekitar `dir` sektornya. Jitter harus **deterministik per kode saham** (hash stabil, mis. FNV-1a atas `'o'+kode`) agar posisi tidak berubah antar sesi. Hasil: `jd` (vektor satuan).
- Posisi dunia saham: `P = jd * R + dir_sektor * explode * 170`, dengan `R` dari 4.3 dan `explode` ∈ [0,1] (tombol "Pisahkan").

### 4.3 Jarak dari matahari (arti: |harga vs MA20|)

`R(pct) = 125 + (min(15, pct)/15)^0.7 * 180`, dengan `pct = |vsMa20Pct|` hari terpilih. Dipotong di 15%. Cincin putus-putus pada ±5%, ±10%, ±15% (`R(5)≈207`, `R(10)≈257`, `R(15)=305`) dengan label "±5%" dst. Jarak minimum 125 supaya planet tidak tertutup matahari (radius matahari ±66 px). Catatan: jarak kecil berarti harga dekat rata-rata 20 harinya, BUKAN kedekatan dengan IHSG; legenda harus mengatakan ini.

### 4.4 Tampilan planet

- Warna: hijau `#3DD68C` bila ubah > 0, merah `#FF6B6B` bila < 0, abu `#93A1B3` bila 0. Warna tidak boleh jadi satu-satunya penanda: ada panah di daftar saham dan di kartu.
- Diameter: `D = round((4 + min(8, volRasio*3.2)) * sc * min(1.35, zoom))` px.
- `mag = min(1, |ubahPct|/4)`; glow planet: `gl = 4 + mag*12`; bayangan `0 0 gl rgba(warna,.95), 0 0 2gl rgba(warna,.5)`.
- Cincin tipis (1,5 px, alpha ≈ 0,8) berwarna sektor di sekeliling planet. Selected: cincin biru `rgba(90,174,255,.9)` 3–4 px.
- Opasitas: `op = (aktifFilter ? 1 : 0.14) * (selected ? 1 : depth)`. Planet yang tidak lolos filter tidak boleh diklik.
- Target klik: area 30×30 px di sekitar planet (bukan hanya diameter titik).
- Label kode: tampil bila (a) dipilih, atau (b) mode "semua" dan lolos filter, atau (c) mode "penting" dan lolos filter dan (saham B, atau ada alasan Perhatian, atau ada sektor terpilih, atau ada pencarian, atau filter ≠ Semua, atau zoom ≥ 1,3), atau (d) saham berkategori big player. Saham B diberi prefiks `★`. Saham dengan kategori BIG konsisten diberi sufiks ` ▲` atau ` ▼`. Ukuran font label ≈ `max(9, round(9.5*sc*min(1.25,zoom)))`, dipilih 12 px bold.

### 4.5 Benang

- Dari tepi matahari (titik awal digeser keluar sejauh `radiusMatahariPx + 3`, atau 0,8× panjang bila lebih pendek) ke planet.
- Lebar `0.7 + mag*1.6` px; opasitas `(0.16 + mag*0.5) * depth * (aktif ? 1 : 0.25) * (selected ? 1.6 : 1)`; warna sama dengan planet; ujung bulat.
- Satu lapis garis dengan blur ringan (kanvas: Gaussian stdDeviation 2.4). Tidak ada lapisan halo kedua (sudah dicoba dan ditolak).
- Volume ≥ 2× rata-rata 20 hari: garis putus-putus `7 7` yang mengalir (offset dash bergerak sekitar 28 px per detik, siklus 1 detik). Hormati reduce-motion: matikan aliran (garis putus-putus statis).
- Benang BUKAN korelasi; legenda wajib berkata demikian.

### 4.6 Matahari

Diameter `132 * min(1.25, zoom)` px. Isi: "IHSG", tutup (`fmtDec 2`), ubah % dengan panah. Border dan glow mengikuti warna ubah IHSG (hijau/merah/abu): bayangan `0 0 28px a=.55`, `0 0 80px a=.35`, `0 0 160px a=.18`, inset `0 0 24px a=.25`. Berdenyut pelan (skala 1 → 1,045, siklus 3,2 detik); matikan saat reduce-motion. Klik matahari = pilih IHSG dan kembalikan kamera ke fokus (0,0,0), zoom 1.

### 4.7 Label sektor dan "Pisahkan"

Kapsul di posisi `dir * (345 + explode*170)` berisi titik warna sektor, nama sektor, dan rata-rata ubah sektor hari itu. Klik: pilih sektor (filter + daftar Saham + terbang ke `dir*(190+explode*170)` dengan zoom 1,3); klik lagi: batalkan dan reset kamera ke fokus 0, zoom 1. Sektor tidak terpilih diredupkan saat ada sektor terpilih. Tombol "Pisahkan" menggeser `explode` dari 0 ke 1 (dan sebaliknya) secara halus (lihat 4.8).

### 4.8 Animasi dan kamera (port dari timer 40 ms di kanvas ke Flutter)

Kanvas memakai tick 40 ms dengan interpolasi tetap; di Flutter pakai `Ticker`/`AnimationController` dan interpolasi berbasis dt supaya tidak bergantung frame rate:

| Gerakan | Kanvas | Padanan Flutter (USULAN) |
|---|---|---|
| Putar otomatis | yaw += 0,0035 tiap 40 ms (≈ 0,0875 rad/detik, ≈ 5°/detik) | `yaw += 0.0875 * dt` selama `auto` dan tidak sedang menyeret |
| Terbang (fokus dan zoom) | lerp 0,16 tiap 40 ms | `v += (target - v) * (1 - exp(-dt/0.23))` (τ ≈ 230 ms). Selesai bila jarak < 0,6 satuan dan Δzoom < 0,005 |
| Pisahkan | lerp 0,14 tiap 40 ms | τ ≈ 265 ms |
| Putar ulang waktu | maju satu hari tiap 15 tick (≈ 600 ms) | timer 600 ms |

Aturan: terbang mematikan `auto`; menyeret atau scroll membatalkan terbang yang sedang berjalan. Reduce-motion: matikan putar otomatis (default `auto=false`) dan aliran benang; terbang boleh dipercepat/langsung.

### 4.9 Interaksi

- Seret: `yaw = yaw0 + dx*0.008`; `pitch = clamp(pitch0 + dy*0.008, -1.3, 1.3)`. Klik setelah seret > 3 px (jumlah |dx|+|dy|) diabaikan.
- Scroll: zoom × 1,08 per notch (÷ 1,08 ke arah sebaliknya), dibatasi [0.6, 2.6], `preventDefault` agar halaman tidak menggulir.
- Klik planet: pilih saham + terbang ke posisinya (zoom 1,6). Klik di daftar Saham: sama. Mengetik kode persis (huruf, maks 6, otomatis kapital) di kotak cari: pilih dan terbang otomatis; pengetikan sebagian hanya meredupkan planet yang tidak cocok.
- Klik matahari: pilih IHSG, reset fokus dan zoom.
- Tombol kontrol: putar kiri/kanan (±0,3 rad dan mematikan putar otomatis), miring atas/bawah (±0,15), zoom −/+ (÷/× 1,15), Putar (auto on/off), Pisahkan, Label (siklus: penting → semua → mati), Atur ulang (yaw 0,6; pitch 0,35; zoom 1; fokus 0; pilih IHSG; hapus filter sektor dan cari; waktu hari ini; berhenti putar ulang; explode off; filter Semua; auto on).
- Deep link `#KODE` pada alamat (atau argumen navigasi di app): saat Orbit dibuka, pilih saham itu dan terbang ke sana (zoom 1,6).
- Hit-test: hitung dari hasil proyeksi (bukan widget per planet): ambil planet aktif terdekat dari kursor dalam radius 15 px; bila beberapa, yang `z2` terbesar (paling dekat kamera). Gunakan transformasi yang sama dengan painter.

### 4.10 Filter, pencarian, dan daftar

Filter chip (urutan PUTUSAN 22 Nov): `Semua`, `B`, `▲ Akum. N`, `▼ Dist. N`, `Perhatian N`, `↗ Sinyal naik N`, `↘ Sinyal turun N`. Hanya satu aktif. Definisi:

- B: saham watchlist broker.
- Akum./Dist.: BIG konsisten (7D dan 1M sama) akumulasi / distribusi. (Di kanvas contoh hanya saham watchlist yang punya data.)
- Perhatian (netral arah): Stoch RSI %K > 95, atau %K < 5, atau |ubah harian| ≥ 4%. Ambang ini TERBUKA untuk kalibrasi (di sampel mencakup ±22 dari 100).
- Sinyal naik/turun: lihat 3.5.

Pencarian dan sektor terpilih berlaku bersama filter (AND). Panel "Orbit pasar": tab **Sektor** (10 baris: titik warna, nama, jumlah saham, rata-rata ubah) dan tab **Saham (N)** (urut |ubah| menurun; kolom: titik sektor, kode (★ untuk B), nama sektor, penanda `≈` volume ≥ 2× + `★` + `▲/▼` big + `↗/↘` sinyal, ubah % dengan panah). Tinggi panel mengikuti isi: daftar `max-height` ≈ 300 px lalu menggulir; tidak boleh ada ruang kosong besar. Bila tidak ada hasil: teks "Tidak ada saham yang cocok dengan filter dan pencarian ini."

### 4.11 Kartu pilihan (kiri bawah)

IHSG: tag tren, ubah %, baris Tutup, MA20/MA50, Stoch RSI %K, support terdekat (pivot), resist terdekat (pivot); ajakan "Buka chart IHSG lengkap →". Saham: judul kode, tag (SAHAM B / PERLU PERHATIAN / SAHAM), ubah %, subteks "Sektor X · alasan perhatian"; baris **Sinyal (belum di-backtest)**, Tutup, "Jarak dari matahari = |vs MA20|", vs MA50, Stoch RSI %K, Volume terhadap rata-rata 20 hari (tambah "(tinggi)" bila ≥ 2×), dan untuk saham B baris **Big player** dan **Ritel** (teks kategori per rentang, warna sesuai kategori, `—` bila belum ada data broker); ajakan "Buka KODE di Detail saham →" (menavigasi ke Detail).

### 4.12 Panel "Kondisi pasar" (kanan bawah)

Dari seluruh saham pada hari terpilih: batang naik/tetap/turun (jumlah), baris "Di atas MA20 N dari M", "Di atas MA50", "Volume ≥ 2× rata-rata 20 hari", "Perlu perhatian".

### 4.13 Time scrub

Slider 0..10 (kiri −10 hari, kanan hari ini) + tombol "▶ Putar ulang"/"⏸ Jeda". Semua angka (ubah, jarak, ukuran, benang, kartu, kondisi pasar, filter, sinyal, matahari) dihitung dari hari ke-k. Bar atas menampilkan tanggal penutupan hari terpilih; bila k>0 tampil tag **REPLAY**. Putar ulang mulai dari hari ke-10 menuju hari ini lalu berhenti. Memindahkan slider menghentikan putar ulang. Tidak ada data masa depan dan tidak ada ekstrapolasi.

### 4.14 Legenda (kanan atas, daftar PUTUSAN)

1. Matahari = IHSG; cahaya hijau/merah mengikuti ubah.
2. Planet hijau naik, merah turun; ukuran = volume terhadap rata-rata 20 hari.
3. Benang makin tebal dan terang = ubah harian makin besar; hanya penghubung visual, bukan korelasi.
4. Benang putus-putus mengalir = volume ≥ 2× rata-rata 20 hari.
5. Jarak dari matahari = |harga vs MA20|; dekat = harga dekat rata-rata 20 harinya; cincin ±5/10/15%.
6. Cincin tipis di planet dan gugus = sektor (nama sektor di kapsul).
7. ★ = saham B (watchlist).
8. ↗ / ↘ di daftar = Sinyal naik/turun (skor aturan, belum di-backtest, bukan prediksi); filter menyorot saham itu.
9. ▲ / ▼ di label = big player akumulasi / distribusi konsisten 7D dan 1M; kartu juga menampilkan ritel; hanya saham watchlist broker.
Petunjuk bawah: "Seret untuk memutar · scroll untuk zoom · klik saham, sektor, atau IHSG untuk terbang ke sana".

## 5. Tata letak layar (acuan 1440×900)

Bar atas 40 px (logo zyStock, tab Orbit | IHSG | Detail saham | Analisa swing | Berita, tag DATA AKHIR HARI, "Penutupan <tanggal>", tag DATA CONTOH hanya di mockup). Kanvas 3D mengisi sisa (1440×860). Panel melayang (kaca gelap `rgba(12,18,26,.82)`, batas `#222C38`, radius 6):

- Kiri atas (330 px): Orbit pasar (judul + "N / total", chip filter berbaris dan boleh membungkus, kotak cari, tab, daftar).
- Kanan atas (330 px): Legenda.
- Kiri bawah (360 px): Kartu pilihan.
- Kanan bawah (330 px): Kondisi pasar.
- Tengah bawah (640 px): baris waktu (tombol putar ulang, slider, tanggal) dan baris kontrol.

Responsif (USULAN, belum didesain): bila lebar < 1280, panel kiri dan kanan boleh dilipat; layar kecil belum dicakup desain.

Palet: latar `#05080C` dengan gradien radial `#0E1722`; teks `#DCE4EE`; aksen biru `#5AAEFF`; font IBM Plex Sans (teks) dan IBM Plex Mono (angka, `tabular-nums`). Bintang latar: 130 titik kecil, bergeser pelan mengikuti yaw (efek parallax) — dekoratif, boleh dihilangkan bila membebani performa.

## 6. Keadaan data (wajib ditangani)

Ikuti pola panel proyek: segar / sebagian / basi / kosong / dimatikan.

- **Segar:** normal.
- **Sebagian:** saham yang datanya belum masuk tidak digambar; panel menulis "N saham belum punya data teknikal 5 tahun" (daftar tidak boleh mengarang).
- **Basi:** tampilkan tanggal data terakhir dan tag berwarna di bar atas; planet tetap tampil tetapi diredupkan.
- **Kosong:** layar kosong dengan matahari IHSG bila ada; pesan jelas dan angka `-` (bukan 0).
- **Dimatikan:** pesan bahwa Orbit dimatikan.
- Sektor belum ada: lihat 1.2 (TERBUKA penanganannya).
- Broker belum ada: kategori `—`; sinyal "Tanpa broker".
- Kegagalan baca data: tipe `Failure` bertipe, pesan lokal ("Gagal memuat data orbit, coba lagi"), tombol coba lagi; jangan menampilkan layar kosong diam-diam.

## 7. State (Riverpod; satu Notifier, satu jalur tulis)

`OrbitViewState` (immutable): `yaw, pitch, zoom, focus(fx,fy,fz), auto, explode(target bool), explodeValue(0..1 animasi), selectedKode ('IHSG' atau kode), filter (enum), sektorTerpilih (id/null), query, tab (sektor/saham), modeLabel, hariKe (0..10), sedangPutarUlang`. Data bacaan: `AsyncValue<OrbitSnapshot>` dari repositori. Turunan (planet terproyeksi, daftar terfilter, agregat sektor, kondisi pasar) dihitung di fungsi murni dari (snapshot, state), bukan disimpan. Gestur diterjemahkan menjadi perintah bertipe ke Notifier (jangan memutasi state dari handler).

Animasi (putar otomatis, terbang, pisahkan) hidup di `Ticker` dan hanya memperbarui nilai kamera; `shouldRepaint` cukup membandingkan `OrbitScene` (satu perbandingan nilai), dan animasi memakai `repaint:` listenable agar tidak membangun ulang pohon widget tiap frame.

## 8. Tahapan implementasi

Setiap tahap harus lolos kriteria penerimaan sebelum lanjut; satu tahap = satu PR kecil.

**T0. Skema sektor di Supabase (prasyarat, prioritas Ikhsan).** Tabel `sektor_master` dan `emiten_sektor`, isi awal dari sumber yang diverifikasi, RLS baca (authenticated). Terima bila: setiap saham dengan data 5 tahun punya sektor atau tercatat tanpa sektor; sumber dan tanggal verifikasi tersimpan.

**T1. View/fungsi harian.** `v_orbit_harian` atau `sinyal_harian` untuk 11 hari. Terima bila: nilai MA20/MA50/Stoch RSI/MACD pada satu saham cocok dengan perhitungan referensi independen (Python user) dalam toleransi pembulatan; hari tanpa data memberi baris kosong bukan 0.

**T2. Domain murni + vektor uji.** `orbit_math` (proyeksi, radius, posisi, sektor), `orbit_signal`, kategori. Terima bila: uji unit dengan "vektor emas" (input tetap → output tetap) lulus: proyeksi di yaw=0,pitch=0 untuk titik (100,0,0) memberi X = cx + 100·sc·zoom; radius R(0)=125, R(15)=305, R(30)=305; jitter deterministik (dua kali hitung sama); sinyal pada kasus semua +1 memberi NAIK +6/6; broker ditambahkan memberi maks 8.

**T3. Repositori dan state.** `OrbitRepository` mengembalikan `Result<OrbitSnapshot, OrbitFailure>`; Notifier dengan perintah (pilih, filter, cari, kamera, waktu). Terima bila: uji dengan repositori palsu mencakup keadaan segar/sebagian/basi/kosong/gagal.

**T4. Painter statis.** Gambar latar, cincin, matahari, planet, benang, label dari `OrbitScene` tanpa interaksi. Terima bila: tangkapan golden dari data tetap menyerupai kanvas (tidak harus piksel-identik), 100 planet terbaca, tidak ada tumpang tindih label yang menutupi matahari.

**T5. Gestur dan kamera.** Seret, scroll, tombol kontrol, hit-test, putar otomatis (Ticker). Terima bila: klik setelah seret > 3 px tidak memilih; zoom terkunci [0,6; 2,6]; pitch terkunci ±1,3; klik planet memilih planet terdepan.

**T6. Terbang, sektor, pisahkan.** Interpolasi dt-based, label sektor, filter sektor, tombol Pisahkan. Terima bila: terbang selesai ≈ 1 detik tanpa lonjakan; seret saat terbang membatalkan terbang; reset mengembalikan keadaan awal.

**T7. Panel-panel.** Orbit pasar (filter, cari, tab Sektor/Saham), legenda, kartu pilihan, kondisi pasar. Terima bila: tinggi panel kiri mengikuti isi; filter dan pencarian bekerja bersama; semua teks sesuai bagian 4.10–4.14.

**T8. Time scrub dan putar ulang.** Slider, tombol, tag REPLAY, penghitungan ulang per hari. Terima bila: pada hari ke-k semua angka cocok dengan view hari ke-k; broker hanya hari ke-0.

**T9. Kategori dan sinyal di UI.** Label ▲/▼, filter akumulasi/distribusi, filter sinyal, baris kartu. Terima bila: warna akumulasi selalu hijau dan distribusi selalu merah; tidak ada kata "bagus/waspada" di UI; saham tanpa broker memakai `—`.

**T10. Aksesibilitas dan reduce-motion.** Semantik daftar saham sebagai alternatif non-visual (kanvas digambar tidak punya semantik otomatis), `MediaQuery` untuk animasi dikurangi, kontras. Terima bila: seluruh fungsi (pilih saham, filter, waktu) dapat dilakukan lewat daftar dan tombol tanpa menyentuh kanvas 3D; reduce-motion mematikan putar otomatis, aliran benang, denyut matahari.

**T11. Performa.** Ukur di profile mode pada perangkat target. Terima bila: 100 planet dan 100 benang berputar halus (tujuan: tidak ada frame yang melampaui anggaran 16 ms pada mesin yang ada; angka target belum ditetapkan, TERBUKA). Bila glow blur membebani: gambar glow satu lapis, atau pra-render sprite glow per warna/ukuran, atau kurangi blur saat sedang menyeret. Jangan menambah lapisan visual untuk "lebih cantik" sebelum angka ini diukur.

**T12. Tautan dan penutup.** Deep link `KODE`, navigasi ke Detail, tab navigasi Orbit | IHSG | … , pengujian ujung ke ujung dengan data nyata sedikitnya satu hari, dokumentasi catatan (termasuk keterbatasan klasifikasi broker: kategori hanya mencerminkan broker yang sudah diklasifikasi, 35 dari 89).

## 9. Strategi pengujian

- **Unit murni (T2):** proyeksi, radius, posisi, sinyal, kategori, filter, agregat sektor. Vektor emas disimpan di repositori.
- **Determinisme:** posisi planet identik untuk kode yang sama di dua sesi (uji hash).
- **Widget/golden (T4, T7):** tangkapan pada ukuran 1440×900 untuk keadaan segar/kosong/basi; jangan gunakan `--update-goldens` di CI; golden hanya diverifikasi, bukan di-bless otomatis.
- **Performa (T11):** profile mode, perangkat target; catat angka sebelum dan sesudah.
- **Pengujian sinyal tanpa prediksi:** (a) hitung ulang sinyal pada tanggal lampau dengan data sampai tanggal itu saja; (b) laporan historis deskriptif (pergerakan 5/10/20 hari setelah label NAIK/TURUN dibanding semua saham), dengan peringatan bias (survivorship, data Yahoo, biaya transaksi diabaikan). Tidak ada klaim akurasi sebelum itu.

## 10. Risiko dan keterbatasan (tulis jujur di dokumentasi app)

1. Klasifikasi sektor di kanvas adalah contoh dan belum diverifikasi; sektor salah = gugus menyesatkan.
2. Hanya 35 dari 89 broker diklasifikasi (31 BIG, 4 ritel): kategori ritel lemah; kategori big/ritel hanya mencerminkan broker yang dikenal. Hanya saham watchlist broker punya data broker.
3. Data harga Yahoo, akhir hari, bisa terlambat atau bolong; data historis ≠ prediksi.
4. Sinyal adalah aturan buatan yang belum di-backtest; bobot sama rata dan ambang 0,5 hanya titik awal. Ini alat bantu identifikasi untuk edukasi, bukan saran investasi.
5. Benang dan kedekatan bukan korelasi; jangan dibaca sebagai hubungan antar saham.
6. Performa glow blur 100 benang per frame belum terbukti di Flutter (VERIFIKASI di profile mode).
7. Tampilan 3D belum pernah dirender penuh oleh Claude; ada kemungkinan kejutan visual (tumpang tindih label, kepadatan di zoom kecil).
8. Perbedaan seri harga contoh antar artboard membuat sinyal saham yang sama tidak identik antar halaman di kanvas; di app, satu sumber data menghilangkan perbedaan ini.

## 11. Daftar TERBUKA untuk Ikhsan (sebelum atau selama pengerjaan)

1. Sumber klasifikasi sektor dan jumlah kelompok (10 kelompok kanvas atau 11 sektor resmi); penanganan saham tanpa sektor.
2. Penanganan lebar layar kecil (< 1280).
3. Target performa (frame time) dan perangkat target.
4. Kalibrasi ambang Perhatian (saat ini Stoch RSI > 95 atau < 5, |ubah| ≥ 4%).
5. Bobot dan ambang sinyal; apakah zona jenuh Stoch RSI (> 80, < 20) jadi komponen sendiri.
6. Apakah Sinyal ikut menjadi alasan Perhatian (saat ini tidak; Perhatian tetap netral arah).
7. Perlu tidaknya pemilih rentang kategori di Orbit (saat ini 1M untuk label, semua rentang di kartu).
8. Keputusan RLS (policy ALL saat ini; app seharusnya baca-saja) di thread ML/database.

## 12. Acuan silang

- Kanvas: artboard `1c · Tab Orbit` (`MainOrbit.dc.html`), `1b · Tab IHSG` (`MainRevisi.dc.html`), `2 · Detail saham`.
- Rangkuman keputusan: `docs/revisi/revisi-app-detail-saham-2026-11-22.md` (4g, 4h, 4k, 4l, 4n, 4o, 4p).
- Keputusan implementasi umum: `docs/fase1/keputusan-implementasi.md` (data kosong "-", kunci hanya publishable key, dll.).
- Catatan Fase 1 build (login wajib, RLS): `docs/fase1/prompt-fase1-build.md`.
