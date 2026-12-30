# Pemeriksaan artboard (tahap A, 26 Des 2026)

Cara periksa:
- **gambar**: tangkapan app 390 px dari data contoh atau tiruan tes, dibandingkan berdampingan dengan `acuan/artboard/`.
- **tes**: tidak dibandingkan gambar; bersandar pada tes dan laporan tahapnya. Rasa gerak belum dicoba di HP.
- **kode**: hanya teks atau kode yang dibaca.

Arti hasil:
- **Sama**: susunan dan isi sama; angka, tanggal, dan nama memang berbeda (contoh).
- **Disengaja**: beda karena aturan yang disebut.
- **Lama**: beda yang sudah ada sebelum paket ini dan tidak saya temukan aturannya. Dihitung sebagai "beda tidak disengaja", dicatat saja, tidak diubah.
- **Belum dibuat**: bagian chat dan busur, menunggu SQL.

| No | Artboard | Hasil | Catatan | Cara |
|---|---|---|---|---|
| 1 | Login | Disengaja | Logo di atas "Masuk" (SA2). | gambar |
| 2 | Pertama | Disengaja, ada yang lama | Watchlist kosong berbunyi "Belum ada saham berdata broker" (UX1a, SA2). Lama: teks "Memuat data malam ini. Butuh koneksi" tidak ada di app; kerangka muat tidak dibandingkan. | kode |
| 3 | Izin | Disengaja | Jam mengikuti pilihan (JR6). | gambar |
| 4 | Main | Disengaja | Dua kartu baru (G9), dock baru (rangkuman §4). Kartu kunyit mengikuti data (TT4). | gambar |
| 5 | PetaPanas | Lama | Kartu ringkas, legenda, dan tag status berbeda. Paket ini hanya menambah gerak mekar. | gambar |
| 6 | Intip | Disengaja | Nama emiten tidak ada (§4). Chip mengikuti data. | gambar |
| 7 | Kategori | Sama | Nama emiten tidak ada (§4). | gambar |
| 8 | PilihSektor | Disengaja | Tidak dibuat: data sektor masih kosong. | kode |
| 9 | Istilah | Lama | Kotak nilai sekarang ("64,2 netral, IHSG kini") tidak disorot; tertulis "< 20" dan "> 80", gambar "≤ 20" dan "≥ 80". | gambar |
| 10 | KeAtas | Sama | Balon "Ketuk IHSG lagi" saya anggap catatan kanvas. | gambar |
| 10a | JenuhIhsg | Sama | Baris Pantau bertanggal tanpa kata "mulai" (aturan paket Jenuh bawah). | gambar |
| 10b | JenuhDaftar | Sama | | gambar |
| 10c | JenuhIstilah | Sama | Ditambah "Istilah lain" seperti lembar istilah lain. | gambar |
| 11 | CariRiwayat | Lama | "Terakhir dibuka" tanpa harga dan persen. Chip Watchlist saya kosong hanya pada data tangkapan yang tidak bertanda broker. | gambar |
| 12 | Cari | Sama | | gambar |
| 13 | Detail | Sama | MA50 putih (TT4). Dua tombol analisa diuji di tes G12; nama emiten tidak ada (§4). | gambar |
| 14 | DetailGulir | Sama | | gambar |
| 15 | GeserSaham | Disengaja | Isi mengikuti jari dan pil tujuan tampil (KM8, §6). Isi saham tetangga belum ikut terlihat di sisi (laporan G6). | gambar |
| 16 | Chart | Sama | MA50 putih (TT4). | gambar |
| 17 | TeknikalSaham | Disengaja | Teknikal menjadi bagian di Detail (UX3, HU1). Di tahap A: garis tengah Bollinger dan rata-rata volume tidak lagi kunyit (TT4). | gambar |
| 18 | PilihBroker | Disengaja | Daftar tetap kartu terpisah, isi lembar tidak diubah (LB1). | gambar |
| 19 | BeritaSaham | Sama | Jumlah hari dan label "belum dinilai" mengikuti data. | gambar |
| 19a | JenuhDetail | Sama | | gambar |
| 19b | BrokerDetail | Sama | MA50 putih (TT4). | gambar |
| 20 | Analisa | Sama | | gambar |
| 21 | Rincian | Sama | MA50 putih (TT4). Kartu pemeriksaan data dan donat riwayat mengikuti data. | gambar |
| 22 | Jurnal | Lama | Donat sesuai G10. App punya bagian tambahan (Sedang berjalan, riwayat penuh, saring). | gambar |
| 23 | Badge | Disengaja | Badge berada di dock baru (§4). | gambar |
| 23a | KartuAnalisa | Sama | | gambar |
| 24 | AntreanAnalisa | Disengaja | Tombol "Analisa ulang" per baris dihapus, diganti geser (GB5). Lihat catatan Rincian di bawah. | gambar |
| 25 | MintaAnalisa | Sama | | gambar |
| 26 | ProsesAnalisa | Disengaja | Tombol mati "Sedang berjalan" tidak ada lagi (AL3). | gambar |
| 26a | ProsesLaptop | Sama | Diperiksa di G12. | gambar |
| 26b | ProsesNaik | Sama | Diperiksa di G13. | gambar |
| 27 | HasilAnalisa | Disengaja, ada yang lama | Kartu hasil mengikuti TT4 (§4). Lama: "Lolos", gambar "Lolos 4 dari 4". | gambar |
| 28 | GagalAnalisa | Sama | | gambar |
| 29 | Notifikasi | Disengaja, ada yang lama | Jam mengikuti pilihan (JR6). Lama: judul sesi habis "Masuk ulang untuk melanjutkan ringkasan". Notifikasi sistem tidak bisa difoto lewat tes. | kode |
| 30 | Ringkasan | Sama | "Disusun 22.00 WIB" di data contoh berasal dari waktu ringkasan, bukan teks tetap. | gambar |
| 31 | Pengaturan | Sama | "Kartu tab IHSG" memakai tombol "Atur", bukan panah (lama). | gambar |
| 32 | AturIHSG | Disengaja, ada yang lama | 12 kartu karena Pasar global tetap ada (§4). Lama: kalimat kaki berbeda. | gambar |
| 33 | Offline | Sama | Di 390 px tombol "Coba lagi" turun ke bawah teks karena kalimatnya lebih panjang. | gambar |
| 34 | Teks200 | Sama | Satu kolom, tidak ada teks terpotong. | gambar |
| 35 | Logo | Sama | Konsep A. | gambar |
| 36 | ChatMasuk | Belum dibuat | Dock sudah (G4). Tombol Tanya di C3. | gambar |
| 37 | ChatBaru | Belum dibuat | C3, menunggu SQL 026. | - |
| 38 | ChatMenunggu | Belum dibuat | C3. | - |
| 39 | ChatJawaban | Belum dibuat | C3. | - |
| 40 | ChatRiwayat | Belum dibuat | C4. | - |
| 41 | ChatGambar | Belum dibuat | C5, menunggu SQL 027. | - |
| 42 | GerakMekar | Disengaja | Tanpa tombol × di Intip (IT3); Detail yang mekar mulai dari puncak. | tes |
| 43 | GerakSusur | Disengaja | Detail tetap tab, tombol Kembali baru muncul bersama kepala kecil (KM2). Harga kecil tidak mengikuti susur. | tes |
| 44 | GerakKalender | Sama | Tag status ada di dalam kartu kalender. | tes |
| 45 | GerakTerbang | Disengaja | Di Detail yang tampil kartu progres lengkap (artboard 26a). | tes |
| 46 | GerakBusur | Belum dibuat | B1, menunggu chat. | - |
| 47 | GerakGeser | Sama, sebagian | Geser baris analisa ulang sudah (G15). Panel "Hapus" dikerjakan di C4. | tes |
| 48 | GerakDonat | Sama | | tes |
| 49 | GerakPengaturan | Disengaja | Kalimat dampak "N dari M saham berjalan masuk." (JR). | tes |
| 50 | GerakAturan | Disengaja | `lentur` hanya untuk donat; busur memakai `butir(i)` (GD1). | tes |

Jumlah: 58 baris.

## Temuan yang perlu keputusan

- **Rincian tanpa tombol analisa ulang.** GB5 menyebut "tombol yang sudah ada di Rincian", tetapi layar itu tidak punya. Sekarang analisa ulang lewat geser baris, aksi pembaca layar, atau tab Detail.
- **Kartu utama Ringkasan selalu kunyit**, juga bila tidak ada yang perlu dilihat. Artboard 30 hanya menggambar keadaan berisi, jadi tidak diubah.
- **Geser saham** belum memperlihatkan saham tetangga seperti gambar 15.
