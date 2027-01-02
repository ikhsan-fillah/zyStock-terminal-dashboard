# Rangkuman revisi desain desktop zyStock, 28 Des 2026

Kanvas: https://claude.ai/artifact/5eusEmVVVYphToKiGd5cvg (versi 1798426282-733f)

Paket ini membawa desain di kanvas ke app Windows tanpa mengubah data, rumus, atau logika Claude. App HP tidak berubah.

## 1. Keputusan

**PUTUSAN Ikhsan**
| Waktu (WIB) | Isi | Batasan | Tahap |
|---|---|---|---|
| 25 Des 13.39 | Rapi dan mudah dipahami; label ada di halaman aslinya, bukan hanya di Orbit; suasana terminal, ringan, tidak seperti app HP | DD12 sampai DD17, DD30 sampai DD35, DD44 sampai DD48 | D1, D3, D4 |
| 25 Des 13.42 | Desain yang tidak dipakai dihapus | sudah dikerjakan di kanvas | tidak ada |
| 28 Des 09.37 | "aku suka" untuk desain ini | semua | semua |
| 28 Des 09.40 | IHSG tidak ditampilkan di header selain di tab IHSG; "sudah benar kamu" | DD38, DD41 | D3 |
| 28 Des 09.42 | Rangkuman dan prompt rinci, dicocokkan dengan kanvas | DD1 sampai DD9 | semua |

Pesan 28 Des 09.39 dan 09.40 diartikan sebagai **setuju desain**.

**USULAN Claude (dipakai dulu, bisa diubah)**: semua yang bertanda (U) di batasan. Yang paling terasa: tab pembuka IHSG (DD27), nama "Belajar teknikal" (DD25), kepala dan bar saham menempel di atas saat digulir (DD20), saham terakhir dibuka lagi (DD41).

**TERBUKA**: tab pembuka IHSG atau Orbit.

## 2. Isi folder

| Berkas | Kegunaan |
|---|---|
| `batasan-logika-…md` | aturan DD1 sampai DD103 |
| `prompt-cli-…md` | tahap 0, D1 sampai D13, Z |
| `acuan/*.png` | 27 gambar kanvas, 2 kali ukuran asli |
| `ukuran/*.md` | letak, ukuran, huruf, warna, dan teks tiap elemen, dibaca otomatis dari kanvas |
| `ukuran/kotak-uji.json` | kotak tiap panel untuk tes otomatis |

Cara membaca satu baris `ukuran`: `x19 y153 73.4×14 "Berita tentang" · sans 11.5/400 dim` berarti teks itu mulai 19 px dari kiri dan 153 px dari atas, huruf IBM Plex Sans 11,5 tebal 400, warna `ZyColors.dim`.

## 3. Yang berubah, per bagian

### Semua halaman
| Bagian | Sekarang di app | Menjadi | Kode |
|---|---|---|---|
| Judul panel | huruf kapital 11 px redup, tinggi 28 | kalimat biasa 12,5 px terang, tinggi menurut halaman | `ZyPanel`, `ZyText` |
| Bar perintah | logo, perintah, tag DATA AKHIR HARI | logo, perintah, tanggal penutupan, zoom, Keluar | `BarPerintah`, `KontrolZoom` |
| Tab | Orbit paling kiri, 30 px | IHSG, kelompok Saham, Belajar teknikal, Orbit, Arti label; 36 px | `TabHalaman` |
| Bar saham | tidak ada; tiap halaman punya cara sendiri | satu bar 56 px berisi harga dan enam label | komponen baru |
| Arti label | tidak ada | panel kanan 440 px, tiga tab | komponen baru |
| Bar status | 26 px, "KESEGARAN DATA" | 28 px, simbol + kata + keterangan | `BarStatus` |

### Gambar per halaman
| Halaman | Gambar | Perubahan utama |
|---|---|---|
| IHSG | 05, 05b | Pemindai naik ke baris kedua; strip bisa diklik; saringan sinyal naik dan turun; chart diperkecil dari 540 menjadi 304 px |
| Detail saham | 06 sampai 06h | tiga kolom; chart, indikator, dan saham terlihat sekaligus; panel kanan memakai tab; sub tab di bawah |
| Analisa swing | 07 | kolom kiri memuat keputusan dan "naik tinggi"; rencana, chart, dan alasan di tengah |
| Jurnal | 07b | ringkasan, dua tabel, tiga grafik, riwayat, catatan |
| Analisa laptop | 07c sampai 07g | siap, konfirmasi, berjalan, selesai, gagal |
| Berita | 08 | saringan pindah ke atas; daftar lebih lebar; pratinjau di kanan |
| Fundamental | 09 | angka kunci di atas; dua panel pemegang digabung |
| Orbit | 10 | kartu IHSG kiri bawah, cara membaca dipendekkan |
| Belajar teknikal | tidak digambar ulang | hanya judul panel dan nama tab |

## 4. Alur memakai app setelah ini
1. App terbuka di IHSG: kondisi pasar, lalu Pemindai.
2. Klik "Sinyal naik" atau "Jenuh bawah" di strip: Pemindai langsung tersaring.
3. Klik satu saham: Detail terbuka, dan kode itu dipakai di semua tab kelompok Saham.
4. Label di bar saham diklik. Di Detail, app langsung membuka tempat labelnya; di halaman lain, Arti label menjelaskan artinya.
5. Ganti saham dari kode di kiri atas, tanpa pindah halaman.

## 5. Hal yang perlu diketahui
- Kanvas digambar pada zoom 100%, app bawaannya 125%. Di laptop semuanya tampak lebih besar daripada di kanvas pada 100%, dan lebih sedikit yang muat.
- Tinggi baris 1 Detail di kanvas (592) sudah termasuk baris Tanda milik BUY SELL. Sebelum fitur itu ada, tingginya 559.
- Panel saham kiri di kanvas belum menggambar tiga daftar (Semua, Watchlist, Broker). Hasil paket Watchlist yang dipakai.
- Tiga contoh di kanvas dibetulkan 28 Des supaya sama dengan app: berita 5 hari bursa (tadinya 7 dan 14), analisa 10 per hari (tadinya 5), batas 3 menit (tadinya 6).
- Data broker, judul berita, dan fundamental di kanvas adalah contoh. Jumlah saham di gambar (109) juga contoh.
- Label dan sinyal tetap edukatif. Tidak ada label baru dan tidak ada ajakan membeli.

## 6. Yang sudah dan belum diperiksa
- Sudah: 27 gambar dan ukuran dibaca dari versi kanvas di atas; nama kelas dan provider dicek di commit a85034f.
- Belum: belum ada kode; lebar selain 1440 tidak digambar, jadi aturannya USULAN; perilaku di Windows sungguhan diuji di tahap Z.
- Paket Watchlist jalan lebih dulu, jadi sebagian berkas akan berbeda dari a85034f. Tahap 0 memeriksanya.
