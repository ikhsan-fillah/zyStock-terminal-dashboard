# Aksi korporasi: logika v1 (USULAN, 2 Jan 2027)

Status: USULAN, belum disetujui Ikhsan. Dokumen ini hanya logika dan contoh hitung. Tidak ada SQL, tidak ada perubahan data, dan belum ada kode Dart yang dijalankan (Flutter tidak tersedia di sandbox ini).
Temuan dasar: /mnt/project-files/zystock/aksi-korporasi/2027-01-02/temuan-aksi-korporasi.md (di luar repo).

## 1. Fakta dari sumber (FAKTA)

- KOREKSI 2 Jan 2027 sore: versi pertama dokumen ini menulis Yahoo tidak menyesuaikan right issue. Itu salah. Yahoo menyesuaikannya langsung di `close`, tetapi hanya pada sebagian bar sebelum hari ex. Bar yang lebih lama tetap harga asli, sehingga muncul lompatan palsu di awal rentang yang disesuaikan.
  - COCO Jul 2026: bar 29 Jun sampai 8 Jul dikali 0,573741 (TERP 159,5 dibagi harga cum 278). Dibagi kembali, kedelapan bar menjadi harga bulat: 145, 128, 172, 232, 290, 328, 286, 278. Lompatan 170 ke 83,19 (−51%) palsu, gerak aslinya 170 ke 145 (−14,7%).
  - SINI Jul 2026: faktor 0,673973 (TERP 7.380 dibagi 10.950), harga asli 9.250, 9.075, 9.975, 10.950. Lompatan 9.375 ke 6.234 (−33,5%) palsu, gerak aslinya 9.375 ke 9.250 (−1,3%).
  - INET Jan 2026: bar 29 Des sampai 2 Jan disesuaikan, bar sampai 24 Des masih harga asli. Nilai 2 Jan 472,857 sama dengan TERP dari 770, 3:4, Rp250.
  - COCO 30 Sep sampai 7 Okt 2025: pola sama, faktor sekitar 0,369048. Jenis aksinya belum dicek sumbernya.
- Yahoo `events` hanya mencatat split (dengan numerator dan denominator) dan dividen. Right issue, saham bonus, dan reverse split tidak tercatat (COCO dan SINI: events split kosong, dividen kosong pada rentang yang dicek).
- COCO right issue (PUT III, HMETD): 1 saham lama mendapat 3 HMETD; 1 HMETD membeli 1 saham baru seharga Rp120; ex date pasar spot 13 Jul 2026; pencatatan 14 Jul 2026. Sumber: pengumuman KSEI No. KSEI-17977/JKU/0726, 8 Juli 2026 (https://web.ksei.co.id/Announcement/Files/197021_ksei_17016_jku_0726_202607081819.pdf). Rencana dan dilusi hingga 75% dari Bareksa, 22 Apr 2026. Jumlah saham baru 10,67 miliar (Investortrust). Cum pasar reguler 8 Jul 2026, ex pasar reguler 9 Jul 2026.
- SINI rights issue (rencana): modal ditempatkan 481 juta saham; saham baru berpotensi 721,5 juta; harga pelaksanaan Rp5.000; 2 saham lama mendapat 3 HMETD. DPS 10 Jul 2026; perdagangan HMETD 14–20 Jul 2026 (Bareksa, 3 Jun 2026, https://www.bareksa.com/berita/saham/2026-06-03/sini-akan-rights-issue-7215-juta-saham-bidik-dana-rp36-t-untuk-akuisisi-pelunasan-utang). Ex date tidak disebut di berita itu. Data Yahoo cocok dengan cum 8 Jul 2026; pengumuman KSEI/BEI-nya belum saya baca.
- Rumus harga teoretis setelah right issue (TERP) sebagai rata-rata tertimbang: (N × P + M × Q) / (N + M). Contoh di halaman Wikipedia "Theoretical ex-rights price" (https://en.wikipedia.org/wiki/Theoretical_ex-rights_price): 4 saham lama pada 1.000 plus 1 saham baru pada 800 menghasilkan 960 (=(4×1000+800)/5). Halaman itu menyebut asumsi semua saham baru diambil pemegang lama. Halaman Wikipedia tidak menulis rumus dengan simbol secara eksplisit; bentuk di atas saya turunkan dari contohnya.
- BEI mengumumkan "harga teoretis" untuk setiap right issue (berita Kontan, Bisnis, 2021–2026). Rumus di atas cocok dengan dua angka BEI: INET 472,857 menjadi Rp472 (Bisnis, 5 Jan 2026) dan WIKA 203,913 menjadi Rp204 (Kontan, 2024). Naskah peraturan BEI belum saya baca.

## 2. Rumus usulan (USULAN)

Notasi: P = harga cum (penutupan pasar REGULER di hari cum, bukan pasar tunai), N = saham lama, M = saham baru, Q = harga pelaksanaan (0 bila gratis), D = dividen tunai per saham.

R1. Right issue: TERP = (N·P + M·Q) / (N + M). Faktor penyesuaian harga sebelum ex date: f = TERP / P.
R2. Saham bonus dan dividen saham (gratis, M saham baru per N saham lama): TERP = N·P / (N + M), Q = 0. Sama dengan R1 dengan Q = 0.
R3. Split maju 1 menjadi k (N = 1, M = k − 1, Q = 0): TERP = P / k. Ini menyamakan split dengan R2.
R4. Reverse split (k saham lama menjadi 1 saham baru): faktor harga = k. Rumus R1 tidak dipakai di sini karena dengan M = 0 hasilnya P, bukan kelipatan; ditulis terpisah.
R5. Dividen tunai: faktor f = (P − D) / P, sama dengan pola adjclose Yahoo (pembanding: BBCA 26 Jun 2024, close 9.500 dan adjclose 8.616; angka D belum saya cocokkan). PERLU DICEK: apakah faktor ini memakai P cum atau harga sesudah pasar.
R6. Pembulatan: harga hasil perhitungan dibulatkan ke fraksi harga IDX (lihat `lib/core/idx/tick_size.dart`). Dua contoh BEI (INET, WIKA) cocok dengan fraksi terdekat. Nilai tepat di tengah (mis. 159,5) belum diketahui arahnya; PERLU DICEK, kalkulator menampilkan dua kemungkinan.

## 3. Contoh hitung (ILUSTRASI, dihitung ulang)

- INET: P = 770 (2 Jan 2026), N = 3, M = 4, Q = 250. TERP = (2.310 + 1.000) / 7 = 472,857, menjadi 472. Sama dengan angka BEI.
- COCO: P = 278 (8 Jul 2026), N = 1, M = 3, Q = 120. TERP = (278 + 360) / 4 = 159,5. f = 0,573741.
- SINI: P = 10.950 (8 Jul 2026), N = 2, M = 3, Q = 5.000. TERP = (21.900 + 15.000) / 5 = 7.380. f = 0,673973.

## 4. Dampak untuk data (USULAN)

- Jangan ubah `price_history`. Simpan kejadian di tabel terpisah (lihat `docs/permintaan-skema.md` bagian V) dan hitung faktor saat membaca.
- Harga yang dipakai indikator: harga mentah dan harga tersesuaikan dipisah. Pilihan indikator (mentah atau tersesuaikan) adalah keputusan Ikhsan per indikator.
- Lompatan tanpa kejadian tercatat (mis. SINI 29 Jun 2026: 9.375 ke 6.234; COCO 30 Sep 2025: 500 ke 158,69) tetap ditandai "PERLU DICEK". Dua contoh itu sekarang diketahui berasal dari penyesuaian Yahoo yang hanya sebagian (bagian 1).
- Perbaikan data harus mengalikan faktor ke SEMUA bar sebelum hari ex, atau mengembalikan bar yang sudah disesuaikan ke harga asli. Jangan mengalikan faktor ke bar yang sudah disesuaikan Yahoo, karena jadi dua kali.

## 5. Tes yang harus ada sebelum kode dipakai

- T1. TERP dari (P, N, M, Q): INET (770, 3, 4, 250) = 472,857 dan 472 setelah fraksi; COCO (278, 1, 3, 120) = 159,5; SINI (10.950, 2, 3, 5.000) = 7.380; WIKA (240, 100, 521,98, 197) = 203,913 dan 204 setelah fraksi. T2. Reverse split k = 10 menghasilkan faktor 10. T3. Bonus 1:1 dengan P = 1.000 menghasilkan 500. T4. Dividen D = 50 dan P = 1.000 menghasilkan f = 0,95. T5. Pembulatan mengikuti fraksi. T6. Input tidak valid (N + M = 0, P ≤ 0) ditolak dengan pesan Indonesia. Tes belum dijalankan.

## 6. Kalkulator di app (USULAN)

- Input: jenis aksi, N, M, Q, P, D, rasio. Output: TERP, faktor, selisih harga, dan nilai teoretis per HMETD (TERP − Q, paling kecil 0) jika right issue. Tanpa tulis ke DB (aturan b).
- Desain desktop: artboard 2e di kanvas desktop (USULAN, 2 Jan 2027), sub tab Kalkulator di Detail saham.

## 7. Pertanyaan terbuka

1. Terjawab untuk INET dan WIKA: P = penutupan hari cum pasar reguler.
2. Arah pembulatan TERP yang tepat di tengah dua fraksi (PERLU DICEK ke peraturan BEI).
3. Realisasi SINI: ex date dan jumlah saham baru final (PERLU DICEK ke pengumuman BEI/KSEI).
4. Jenis aksi COCO sekitar 8 Okt 2025 dan penyebab PACK 9 ke 12 Jan 2026 (3.280 ke 272) (PERLU DICEK).
