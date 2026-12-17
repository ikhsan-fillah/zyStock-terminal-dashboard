# Uji nyata analisa B v2 (AB5), 17 Des 2026

Cabang `fitur/analisa-b-20261215`, kode di `1ccbd31` (prompt sistem v2, `rule_version` `swing-claude-cli-v2`).
Build rilis Windows dengan `env/app.json`, dijalankan Ikhsan. Isi baris dibaca baca-saja dari `swing_analisa`.

**Cakupan.** Spesifikasi AB5 meminta BBCA, CBRE, dan COCO. Atas keputusan Ikhsan yang diuji **MMIX**; sesudahnya Ikhsan menjalankan juga **DOOH** dan **PACK** (lihat bagian terakhir). Perbandingan dengan hasil uji4 v1 (BBCA, CBRE, COCO) tidak bisa dilakukan angka per angka karena sahamnya berbeda. Pembandingnya adalah satu-satunya hasil nyata v1 (PTRO, 16 Des 2026, 14.01 WIB).

## Hasil MMIX

| Butir | Nilai |
|---|---|
| Waktu simpan | 17 Des 2026 09.35 WIB (`created_at` 02:35:16 UTC) |
| Tanggal acuan | 16 Des 2026 |
| Durasi | 24 detik (dari panel app) |
| Lolos pemeriksaan sebelum disimpan | Ya: tick IDX, SL < zona < TP1 < TP2, keyakinan 1 sampai 5, arah dan sumber sah, analisa lama ditautkan |
| `rule_version` | `swing-claude-cli-v2` |
| `menggantikan_id` | terisi (analisa lama 23 Nov 2026) |
| Arah / bias | turun / menunggu_konfirmasi |
| Zona entry | 196 sampai 208 |
| SL / TP1 / TP2 | 188 / 242 / 260 |
| `level_batal` | 190 (di bawah `zona_bawah`, sesuai aturan) |
| Keyakinan | 2 dari 5 |
| R:R (TP1 / TP2) | 1:2,9 / 1:4,1 (dari panel) |
| Argumen | 5 butir: teknikal 2, ml 1, broker 1, konteks 1 |

Pemeriksaan data di app sebelum jalan: harga harian 16 Des segar, skor ML tersedia, broker lengkap dan dipakai, Berita "-" (sebagian), Teknikal saham "S/R 1+3 · Fibo ada · 5 pola".

### Yang disebut di argumen
- **Teknikal saham (bagian baru):** support swing 194 (1 sentuhan, −6,7%) untuk zona dan SL di bawahnya; resist swing 280 dan 314 sengaja tidak dipakai sebagai target karena jauh (+34,6% dan +51,0%); pola Downtrend (keyakinan tinggi) disebut sejalan dengan arah; candlestick Harami disebut "hanya konteks".
- **Arah:** menurut aturan MA20 (tutup 208 di bawah MA20 261,20; MA20 lebih rendah dari 5 bar sebelumnya, 305,30), sama dengan hasil model.
- **Berita:** "Berita MMIX: -. Data berita sebagian." Berita pasar IHSG 7 hari: positif 15, netral 12, negatif 67 (minimal), disebut sebagai konteks dan tidak menaikkan keyakinan.
- **Broker:** disebut kualitasnya "-" dan hanya konteks; tidak menaikkan keyakinan.
- TP1 dan TP2 diambil dari penutupan 10 Des (242) dan 9 Des (260), bukan dari level S/R.

## Perbandingan dengan v1 (PTRO, hasil nyata)
- Format sama: skema keluaran v1 tidak berubah, hasil lolos G14 pada percobaan pertama.
- v1 (PTRO) menulis "Data broker tidak tersedia" dan tidak menyebut level S/R atau Fibonacci tertentu; v2 (MMIX) menyebut level swing beserta jumlah sentuhannya dan menolak target yang jauh.
- v2 memakai berita (nol berita saham ditulis "-", hitungan IHSG disebut); v1 tidak punya bagian berita.
- Keyakinan keduanya rendah (2 dari 5) pada arah turun, wajar untuk rencana pantul melawan tren.

## Yang belum diketahui
- Hanya tiga saham, satu kali jalan tiap saham: belum menunjukkan apakah kalimat batas zona ±15% dan syarat `level_batal` di prompt benar-benar mengurangi penolakan. Zona dan `level_batal` hasil ini kebetulan sah.
- Angka harga dan volume di argumen belum dicocokkan dengan `price_history` (tidak ada izin kueri baca-saja untuk itu).
- BBCA, CBRE, dan COCO belum dijalankan dengan v2.
- G3 (saham yang sama ditolak) dan status sentuhan baris v2 oleh cron belum dikonfirmasi.
- Baris "Berita" tetap "-" untuk MMIX: server menyimpan berita 5 hari bursa, jadi saham tanpa berita sering tertulis "-".

## Tambahan: DOOH dan PACK (17 Des 2026, dijalankan Ikhsan)

Keduanya tersimpan sebagai `swing-claude-cli-v2`, tanggal acuan 16 Des, arah turun, bias menunggu_konfirmasi, keyakinan 2 dari 5. Durasi tidak dicatat.

| | MMIX | DOOH | PACK |
|---|---|---|---|
| Waktu simpan (WIB) | 09.35 | 09.38 | 09.40 |
| Tutup acuan | 208 | 158 | 294 |
| Zona entry | 196 sampai 208 | 150 sampai 154 | 288 sampai 292 |
| SL / TP1 / TP2 | 188 / 242 / 260 | 143 / 181 / 189 | 276 / 316 / 326 |
| `level_batal` | 190 | 145 | 280 |
| TP1 dari tutup | +16,3% | +14,6% | +7,5% |
| R:R (TP1 / TP2) | 1:2,9 / 1:4,1 | 1:3,2 / 1:4,1 | 1:1,9 / 1:2,6 |
| Dasar level | support swing 194; target dari penutupan 10 dan 9 Des | support swing 150; resist swing 181 dan 189 | support swing 292 dan 288; Fibonacci 38,2% dan resist 326 |
| Broker | ada, kualitas "-" | ada, kualitas perlu_cek | tidak ada (bukan watchlist broker); argumen menulis "tidak tersedia (-)" |
| Berita saham | "-" | "-" | 3 judul positif, hitungan minimal |

Temuan dari membaca argumen (bukan dari validator):
- DOOH: argumen menulis TP1 "+19% dari tutup", padahal +19% dihitung dari zona entry (152); dari tutup 158 jaraknya +14,6%. Persentase buatan model tidak diperiksa app.
- DOOH: berita saham "-" (tidak diketahui) ditulis model menjadi "tidak ada". Menurut aturan d, "-" bukan "0" atau "tidak ada".
- PACK: tanpa broker, model tidak mengarang data broker.
- Ketiganya adalah rencana pantul melawan tren dengan target 7 sampai 16% dari tutup untuk horizon 10 hari bursa. App hanya memeriksa struktur (tick, urutan, zona ±15%), bukan apakah target terjangkau; DOOH sendiri menulis "10 hari bursa mungkin tidak cukup".
