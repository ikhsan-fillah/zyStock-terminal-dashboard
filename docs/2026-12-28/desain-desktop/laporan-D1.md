# Laporan tahap D1: warna, huruf, dan panel

28 Des 2026. Cabang `fitur/desain-desktop-20261228`. Tidak ada SQL, tidak ada paket baru, tidak ada
push. Belum ada panel yang dipindah. App HP tidak disentuh, semua golden `seluler_*` tetap sama.

## 1. Selesai

| Batasan | Yang dikerjakan |
|---|---|
| DD10 | 6 token warna baru di `zy_colors.dart` (USULAN nama) |
| DD11 | `judulPanel`, `judulPanelBesar`, `keterangan`, `tab`, `tabTerpilih`, `labelStatus` di `zy_text.dart` |
| DD12, DD92 | Judul panel huruf kalimat, termasuk yang ditulis sendiri (Berita, Berita per hari, Riwayat, Riwayat analisa, Analisa, Broker flow, Analisa naik tinggi, tiga panel Orbit, kartu Teknikal saham, Rangkuman, panel sumber Belajar teknikal) |
| DD13 | Sudut panel 3 px. Jarak 6 px sudah dipakai sebelumnya |
| DD14 | `ZyPanel.tinggiJudul` (bawaan 33). IHSG 31, Pemindai 37 dengan judul 14 px, Berita, Fundamental, dan Analisa swing 35 |
| DD15 | Tombol pilihan `ZyButton`, chip saringan Orbit, dan chip broker: sudut 3, garis `lineControl`, teks redup; terpilih `rowSel` + garis aksen |
| DD16 | Sudah terpenuhi sebelum D1 (● ◐ ◔ ○) |
| DD17 | Teks biasa di bawah 11 px dinaikkan ke 11 (`ZyText.catatan` 10,5 → 11, dan 17 tempat lain) |
| DD3 | Pembantu tes: `test/desain/kotak_uji.dart` (pembaca kotak-uji.json) dan `gambar_desain.dart` (gambar berfont asli) |

Gambar hasil: `hasil/D1/ihsg.png` (1440×1882) dan `hasil/D1/detail.png` (1440×1774), dibuat dengan
`ZY_GAMBAR_DESAIN=D1 flutter test test/desain/gambar_desain_test.dart`.

## 2. Tabel cocok

Acuan `05-ihsg` dan `06-detail-broker`. Letak x dan y panel belum dibandingkan karena belum ada
panel yang dipindah (D5 sampai D7).

| Elemen | Kanvas | App | Hasil |
|---|---|---|---|
| Latar dan garis panel | `panel`, 1 px `line`, sudut 3 | sama | sama |
| Judul panel | sans 12,5/600 `text`, huruf kalimat | sama | sama |
| Jarak kiri judul | 12 px | 12 px | sama |
| Garis bawah judul | 1 px `line` | sama | sama |
| Tinggi judul IHSG | 31 | 31 | sama |
| Tinggi judul "Pemindai saham" | 37, sans 14/600 | 37, 14/600 | sama |
| Tinggi judul panel Detail | 33 | 33 | sama |
| Teks "Kondisi pasar", "Teknikal IHSG", "Pemindai saham", "Berita pasar" | tertulis begitu | sama | sama |
| Teks "Big player vs ritel", "Broker flow · net kumulatif", "Broker · net per hari" | tertulis begitu | sama | sama |
| Panel peta | "Peta panas saham" | "Peta panas" | beda, D5 |
| Panel global | "Pasar global dan kurs" | "Pasar global" | beda, D5 |
| Panel status | "Status data" | "Status data hari ini" | beda, D5 |
| Panel swing IHSG | "Analisa swing" + keterangan | "Analisa swing dan ML" | beda, D5 |
| Keterangan di samping judul | sans 11,5 `dim` | gayanya sudah ada, isinya belum dipasang | beda, D5 |
| Panel kiri Detail | "Watchlist" | "Saham" | beda, D7 |
| Panel tengah dan kanan Detail | judul berupa tab (39 px) | judul biasa | beda, D7 |
| Tombol pilihan: garis, warna, terpilih | `lineControl`/`dim`; `rowSel`/`accent`/`text` | sama | sama |
| Tombol pilihan: sudut | 2 px | 3 px | beda, mengikuti DD15 (DD1) |
| Tombol pilihan: huruf | mono 11 sampai 11,5 | sans 11,5 | beda, mengikuti DD15 (DD1) |
| Tombol pilihan: tinggi | 22 sampai 23 | 22 | sama |
| Sudut tag status | 2 px | 3 px (`ZyTag`) | beda, lihat butir 4 nomor 2 |

## 3. Tidak dikerjakan

- Memindah atau menata ulang panel (D3 ke atas), bar status dan warna tab (D2).
- Tinggi judul panel tengah swing 47 (D10); sekarang 35.
- Teks 10 px yang tetap: tag, penanda di grafik, dan label sumbu atau crosshair grafik (DD17
  mengecualikannya). Grafik kalibrasi ML memakai 9 px di sumbunya, sudah ada sebelumnya.

## 4. PERLU DICEK

1. **Berita di 1080 px meluap 22 px.** Sudah begitu sebelum D1 (diuji di `f3209e9`). Tes lebar
   `test/desain/lebar_desain_test.dart` mengecualikan satu kasus itu sampai D11.
2. **Sudut tag status:** kanvas 2 px, app 3 px, batasan tidak menyebutnya. Menurut DD1 ukuran yang
   berlaku. Usul: diubah di D3 bersama bar saham.
3. **Jenuh bawah:** prompt menyebut fiturnya tidak diubah, DD12 menyebut semua panel. Yang saya
   ambil: logikanya tidak disentuh, judul panel dan teks kecilnya ikut. Akibatnya harapan judul di
   `tab_jenuh_bawah_test` dan 3 golden `jenuh_*` diperbarui.
4. **Belajar teknikal:** kepala seksi seperti "TREN DAN KEJADIAN · 5" saya anggap label seksi,
   bukan judul panel, jadi tetap kapital. Begitu juga label di dalam panel (mis. "PEMERIKSAAN DATA").
5. **Penyesuaian kecil karena teks membesar** (diganti tata letaknya nanti):
   - bar status di bawah 1700 px: jarak antar sumber 10 → 6 (D2);
   - judul grafik "net per hari": jarak 8 → 6 (D9);
   - chip saringan Orbit kini tiga baris, bukan dua (D13).
6. Butir PERLU DICEK di `laporan-0.md` belum terjawab; yang paling dekat: kotak-uji kosong untuk
   artboard 01 sampai 04c, dipakai mulai D2.

## 5. Tes

| Langkah | Tahap 0 (`f27ce02`) | D1 |
|---|---|---|
| `flutter analyze` | bersih | bersih |
| `flutter test` | 4.431 lulus, 0 gagal | **4.456 lulus, 0 gagal, 2 dilewati** |

25 tes baru ada di `test/desain/` dan di tes halaman. Dua yang dilewati adalah pembuat gambar, yang
hanya jalan bila `ZY_GAMBAR_DESAIN` diisi.

Golden diperbarui: 19 desktop (`chat_*` 7, `detail_*` 3, `ihsg_*` 3, `jenuh_*` 3, `orbit_*` 3).
Bedanya sudah dilihat: judul, tinggi judul, chip, dan teks 10,5 → 11 (di `chat_*` hanya baris kecil
di bawah kotak tulis).

Harapan tes lama diubah hanya untuk judul huruf kalimat. Di beberapa tempat pencarian dipersempit ke
panelnya, karena teksnya kini sama dengan nama tab atau baris lain.
