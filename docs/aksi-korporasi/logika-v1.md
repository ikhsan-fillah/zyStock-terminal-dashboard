# Aksi korporasi: logika v1 (USULAN, 2 Jan 2027)

Status: USULAN, belum disetujui Ikhsan. Dokumen ini hanya logika dan contoh hitung. Tidak ada SQL, tidak ada perubahan data, dan belum ada kode Dart yang dijalankan (Flutter tidak tersedia di sandbox ini).
Temuan dasar: /mnt/project-files/zystock/aksi-korporasi/2027-01-02/temuan-aksi-korporasi.md (di luar repo).

## 1. Fakta dari sumber (FAKTA)

- Yahoo `adjclose` TIDAK memasukkan right issue. Contoh COCO 6–15 Jul 2026: `close` sama dengan `adjclose` di semua hari, termasuk sesudah ex-date 13 Jul 2026. Jadi sumber Yahoo tidak bisa dipakai untuk menyesuaikan right issue. Perhitungan harus dibuat sendiri.
- Yahoo `events` hanya mencatat split (dengan numerator dan denominator) dan dividen. Right issue, saham bonus, dan reverse split tidak tercatat (COCO dan SINI: events split kosong, dividen kosong pada rentang yang dicek).
- COCO right issue (PUT III, HMETD): 1 saham lama mendapat 3 HMETD; 1 HMETD membeli 1 saham baru seharga Rp120; ex date pasar spot 13 Jul 2026; pencatatan 14 Jul 2026. Sumber: pengumuman KSEI No. KSEI-17977/JKU/0726, 8 Juli 2026 (https://web.ksei.co.id/Announcement/Files/197021_ksei_17016_jku_0726_202607081819.pdf). Rencana dan dilusi hingga 75% dari Bareksa, 22 Apr 2026. Jumlah saham baru 1,067 miliar (Kontan, Apr 2026).
- SINI rights issue (rencana): modal ditempatkan 481 juta saham; saham baru berpotensi 721,5 juta; harga pelaksanaan Rp5.000; 2 saham lama mendapat 3 HMETD. DPS 10 Jul 2026; perdagangan HMETD 14–20 Jul 2026 (Bareksa, 3 Jun 2026, https://www.bareksa.com/berita/saham/2026-06-03/sini-akan-rights-issue-7215-juta-saham-bidik-dana-rp36-t-untuk-akuisisi-pelunasan-utang). Ex date tidak disebut. Realisasi belum saya konfirmasi dari KSEI/BEI.
- Rumus harga teoretis setelah right issue (TERP) sebagai rata-rata tertimbang: (N × P + M × Q) / (N + M). Contoh di halaman Wikipedia "Theoretical ex-rights price" (https://en.wikipedia.org/wiki/Theoretical_ex-rights_price): 4 saham lama pada 1.000 plus 1 saham baru pada 800 menghasilkan 960 (=(4×1000+800)/5). Halaman itu menyebut asumsi semua saham baru diambil pemegang lama. Halaman Wikipedia tidak menulis rumus dengan simbol secara eksplisit; bentuk di atas saya turunkan dari contohnya.
- BEI mengumumkan "harga teoretis" untuk setiap right issue (berita Kontan, Bisnis, 2021–2026). Cara hitung resmi BEI belum saya baca dari peraturannya. PERLU DICEK ke peraturan BEI sebelum dipakai sebagai angka resmi.

## 2. Rumus usulan (USULAN)

Notasi: P = harga cum (penutupan hari sebelum ex date), N = saham lama, M = saham baru, Q = harga pelaksanaan (0 bila gratis), D = dividen tunai per saham.

R1. Right issue: TERP = (N·P + M·Q) / (N + M). Faktor penyesuaian harga sebelum ex date: f = TERP / P.
R2. Saham bonus dan dividen saham (gratis, M saham baru per N saham lama): TERP = N·P / (N + M), Q = 0. Sama dengan R1 dengan Q = 0.
R3. Split maju 1 menjadi k (N = 1, M = k − 1, Q = 0): TERP = P / k. Ini menyamakan split dengan R2.
R4. Reverse split (k saham lama menjadi 1 saham baru): faktor harga = k. Rumus R1 tidak dipakai di sini karena dengan M = 0 hasilnya P, bukan kelipatan; ditulis terpisah.
R5. Dividen tunai: faktor f = (P − D) / P, sama dengan pola adjclose Yahoo (pembanding: BBCA 26 Jun 2024, close 9.500 dan adjclose 8.616; angka D belum saya cocokkan). PERLU DICEK: apakah faktor ini memakai P cum atau harga sesudah pasar.
R6. Pembulatan: harga hasil perhitungan dibulatkan ke fraksi harga IDX (lihat `lib/core/idx/tick_size.dart`). Aturan pembulatan TERP oleh BEI belum diverifikasi; PERLU DICEK.

## 3. Contoh hitung (ILUSTRASI, dihitung ulang)

- COCO, P = 167 (penutupan 10 Jul 2026), N = 1, M = 3, Q = 120: TERP = (167 + 360) / 4 = 131,75. f = 0,7889. Setelah ex date, harga pasar 13 Jul 2026 = 155 dan 15 Jul = 129 (Yahoo/DB). Harga pasar sesudah ex date berada di sekitar TERP, bukan di 167. Angka ini bukan rujukan resmi BEI.
- SINI, N = 2, M = 3, Q = 5.000, P = 9.375 (26 Jun 2026): TERP = (18.750 + 15.000) / 5 = 6.750. Ini ilustrasi; cum price SINI yang sebenarnya belum dipastikan karena ex date belum diverifikasi.

## 4. Dampak untuk data (USULAN)

- Jangan ubah `price_history`. Simpan kejadian di tabel terpisah (lihat `docs/permintaan-skema.md` bagian D) dan hitung faktor saat membaca.
- Harga yang dipakai indikator: harga mentah dan harga tersesuaikan dipisah. Pilihan indikator (mentah atau tersesuaikan) adalah keputusan Ikhsan per indikator.
- Lompatan tanpa kejadian tercatat (mis. SINI 29 Jun 2026: 9.375 ke 6.234; COCO 30 Sep 2025: 500 ke 158,69) tetap ditandai "PERLU DICEK". Bukan right issue yang terkonfirmasi: COCO sudah terkonfirmasi right issue Juli 2026, tetapi tanggal 29 Jun 2026 belum dijelaskan.

## 5. Tes yang harus ada sebelum kode dipakai

- T1. TERP COCO 131,75 dari input (167, 1, 3, 120). T2. Reverse split k = 10 menghasilkan faktor 10. T3. Bonus 1:1 dengan P = 1.000 menghasilkan 500. T4. Dividen D = 50 dan P = 1.000 menghasilkan f = 0,95. T5. Pembulatan mengikuti fraksi. T6. Input tidak valid (N + M = 0, P ≤ 0) ditolak dengan pesan Indonesia. Tes belum dijalankan.

## 6. Kalkulator di app (USULAN)

- Input: jenis aksi, N, M, Q, P, D, rasio. Output: TERP, faktor, selisih harga, dan nilai hak per HMETD (P − Q) jika right issue. Tanpa tulis ke DB (aturan b).
- Desain desktop baru setelah logika disetujui, sesuai permintaan Ikhsan.

## 7. Pertanyaan terbuka

1. Apakah cum price P untuk TERP diambil dari penutupan hari cum terakhir atau dari harga acuan BEI? PERLU DICEK.
2. Aturan pembulatan TERP dan fraksi harga (PERLU DICEK ke peraturan BEI).
3. Realisasi SINI: ex date dan jumlah saham baru final (PERLU DICEK ke pengumuman BEI/KSEI).
4. Apakah 29 Jun 2026 pada SINI dan COCO punya penyebab resmi (PERLU DICEK ke keterbukaan informasi).
