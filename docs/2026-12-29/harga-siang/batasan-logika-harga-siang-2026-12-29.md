# Batasan logika: harga siang di IHSG, Saham bergerak, dan Fundamental

29 Des 2026. Tanda **(U)** = USULAN. Data, lima status, umur harga, dan syarat pemakaian bar hari ini: SG1 sampai SG10 di batasan `docs/2026-12-29/buy-sell/`. Berkas ini hanya memuat layarnya. Gambar di `acuan/`, ukuran di `ukuran/`.

## Tab IHSG (acuan 01, 01b, 01c, 01d)

**LS1. Yang berubah siang hari**: harga dan Ubah saham, jumlah naik dan turun, peta panas, dan IHSG sendiri (LS2). **Yang tetap dari penutupan**: Sinyal, MA, Stoch RSI, volume, S/R, Jenuh bawah, Perhatian, dan semua label. `barisPemindaiProvider` tidak diubah isinya; tab IHSG menggabungkannya dengan `harga_siang` di lapisan sendiri.

**LS2. IHSG** ada di `harga_siang` sebagai `^JKSE` sejak SQL 035 diterapkan (29 Des 2026, putaran pertama 16.15 WIB berhasil). Bukan saham, jadi tidak ikut hitungan LS3, LS4, LS7, dan LS9 (SG4a di batasan buy-sell). Ada: angka besar, Ubah, jam harga, candle hari ini tanpa isi dengan tulisan "29 Des, belum tutup" di chart, dan panel Teknikal IHSG bertulisan "sementara 13.38" dengan "Harga vs MA20". Tidak ada: semuanya "Penutupan 28 Des", walaupun saham lain sudah siang. Volume IHSG dari Yahoo tidak dipakai; hari ini tanpa batang volume. "Tren IHSG" tetap dari penutupan.

**LS3. Strip.** Sel Naik, Tetap, Turun dihitung dari Ubah siang. Persis nol = tetap. Saham tanpa transaksi hari ini tidak dihitung di ketiganya, tetapi disebut di Kondisi pasar: "Belum ada transaksi hari ini". Jumlah keempatnya = jumlah saham. Teratas dan terbawah tidak memuat saham tanpa transaksi.

**LS4. Sel baru "Watchlist bergerak 3%"** di ujung kanan strip: "▲ 0 ▼ 20 Lihat", yaitu jumlah yang **sekarang** melewati 3%. Klik membuka Saham bergerak. `kosong` dan `dimatikan`: "▲ - ▼ -", tetap bisa diklik.

**LS5. Pemindai.** Kolom "Harga 13.38" (jam terbaru) atau "Tutup"; Ubah dari `persen`. Keterangan: "Harga dan Ubah pukul 13.38, kolom lain dari penutupan 28 Des". Saham tanpa transaksi: "-" dan paling bawah saat diurutkan menurut harga atau Ubah, di kedua arah. `sebagian`: saham yang belum terambil lagi diberi "◐" dan warna redup, keterangannya ditambah "◐ belum terambil lagi". `basi`: diredupkan. `kosong` dan `dimatikan`: "Semua kolom dari penutupan 28 Des".

**LS6. Peta panas** memakai Ubah siang dan skala warna yang sudah ada. Tanpa transaksi: ubin netral dan "-". Keterangan saat disentuh menyebut "belum ada transaksi hari ini".

**LS7. Panel Status data**: baris pertama "Harga siang", misalnya "harga 13.38, putaran 13.50"; `sebagian` "128 dari 147 terambil, 13.50"; `basi` "harga 11.12, belum bertambah"; `kosong` "belum ada harga hari ini"; `dimatikan` "memakai penutupan 28 Des".

## Saham bergerak (HS17, acuan 02, 02b, 02c, 02d)

**LS8. Tempat.** Halaman di bawah tab IHSG dengan jejak "IHSG / Saham bergerak"; bukan tab utama. Rute `/ihsg/bergerak` (U). Tab IHSG tetap menyala. Esc dan jejak kembali ke IHSG.

**LS9. Isi**: saham Watchlist (`watchlist.pilihan`) yang punya bar hari ini menurut SG4. `janggal` dan `tutup_kemarin` null tidak ikut. Batas 2%, 3% (bawaan, PUTUSAN 29 Des 13.38), 5%, 10%, dengan jumlah ▲ dan ▼ di tiap tombol. Tepat di batas ikut. Batas terakhir tersimpan. Tulisan "batas notifikasi HP" pada 3% **tidak dibuat** sampai notifikasi HP ada; tulis "atau lebih".

**LS10. Dua sisi terpisah**, Naik dan Turun. "Sekarang" = |Ubah| ≥ batas ke arah itu, terbesar di atas. "Sempat" = tinggi (atau rendah) hari ini melewati batas ke arah itu, tetapi sekarang tidak; diurutkan dari yang terjauh; judul "Sempat naik 3%, sudah kembali di bawah batas". Satu saham bisa ada di kedua sisi.

**LS11. Kolom**: Kode, Hari ini (jalur harga kecil dari potret dengan garis tutup kemarin, terputus saat istirahat), Harga, Ubah, Terjauh (persen dari tinggi atau rendah hari ini), "Lewat 3%" (jam potret pertama yang melewati batas; "-" bila tidak tertangkap), Jam harga, Tanda.

**LS12. Tanda** dari paket buy-sell: "▲ BUY sementara", "▼ SELL sementara", "✕ BUY gugur". Calon tadi malam yang masih berlaku tidak ditulis. Paling banyak satu, yang sementara didahulukan. `titik_siang` belum ada: hanya gugur dari `calon_harian`.

**LS13. Kalimat yang selalu terlihat**: "Daftar ini menunjukkan gerak, bukan sinyal beli atau jual. Pada uji, sesudah saham naik melewati batas alarm, harganya sampai tutup rata-rata turun 0,5% sampai 1%." Klik baris membuka Detail saham itu.

**LS14. Status.** `sebagian`: "◐ 9 saham belum terambil lagi sejak 11.58 WIB". `basi`: "◔ Harga 11.12 WIB, telat 2 jam 38 menit. Daftar ini mungkin sudah berubah." `kosong`: "Belum ada harga hari ini. Harga pertama masuk sekitar 09.10 WIB. Daftar ini terisi sesudahnya." `dimatikan`: "Harga siang sedang dimatikan. Daftar ini butuh harga siang. Halaman lain tetap memakai penutupan 28 Des." Tidak ada: "Sekarang tidak ada yang naik 3% atau lebih." atau "Hari ini belum ada yang naik 3% atau lebih." Sesudah `ref_date` = hari ini, daftar hari itu tetap tampil dengan "Sesi selesai" sampai besok (U).

## Fundamental (HS13f, acuan 03 dan 04)

**FS1. Yang ikut harga siang**: PER, PBV, kapitalisasi pasar, dan dividend yield. **Yang tetap**: ROE, DER, margin, EPS, BVPS, free float, laba, pendapatan, pemegang saham. Rumusnya yang sudah ada di `lib/core/fundamental`; hanya harganya yang berganti.

**FS2. Satu sumber harga** untuk halaman Fundamental dan sub tab Fundamental di Detail, supaya angkanya tidak pernah berbeda. `hargaAcuanProvider` lama tetap penutupan untuk HP, analisa B, chat, dan ML.

**FS3. Keterangan.** Kepala: "dihitung dari harga 13.38 WIB, sementara" atau "dihitung dari penutupan 28 Des". Di bawah KPI: "sementara, harga 13.38" atau "penutupan 28 Des". Pada skala: "sementara, harga 13.38. Penutupan 28 Des 12,42". ROE: "dari laporan, tidak ikut harga". `basi`: tag "◔ HARGA BASI" dan jamnya tetap ditulis.

**FS4. Saham tanpa transaksi hari ini, atau janggal**: memakai penutupan dan ditulis begitu, bukan "-", karena rasionya tetap ada.

**FS5. Alasan saat "-" (U)**: "laba 12 bulan belum lengkap"; laporan dolar "laporan USD, EPS dikosongkan"; yield "belum pasti: nol atau tidak ada data". Angka yang tidak ada tidak diisi dari sumber lain.

**FS6. Sumber dan skala.** Tetap menyebut Stockbit atau Yahoo; angka turunan Yahoo diberi tag PERKIRAAN; hanya kuartal yang ada yang digambar; laporan USD tanpa batang kuartal dengan alasannya; saham Yahoo tanpa daftar pemegang, dengan pesannya. Skala PER 0–40, PBV 0–8, ROE 0–30%, DER 0–3; lewat dari itu "di atas rentang". Tidak ada label murah atau mahal. Bila app sudah begini dari paket Fundamental sebelumnya, jangan diubah.

**FS7. Tampilan** halaman mengikuti acuan 03 dan sub tab mengikuti acuan 04. Perubahan letak hanya bila berbeda dari yang sudah dibuat paket desain desktop; sebutkan di laporan.
