# Rangkuman: gerak, chat, dan progres analisa di app HP

Tanggal 25 Des 2026. Kanvas: https://claude.ai/artifact/RCyifw9n2DmFG3QbHLk3N4. Prototipe yang bisa dicoba: https://claude.ai/artifact/AaSaVguQWr5hXnMnQeVgtm.

Paket ini mencakup semua desain HP baru yang belum ada di kode, **kecuali** Jenuh bawah dan Broker (artboard 10a, 10b, 10c, 19a, 19b) yang punya paket sendiri dan dikerjakan lebih dulu.

## 1. Yang dibuat

1. **Gerak:** kartu mekar jadi halaman, Intip, judul menyusut, susur chart, lembar seragam, permintaan terbang, menu busur, geser baris, donat Jurnal, plus sakelar "Gerak penuh" dan "Getar".
2. **Dua kartu IHSG:** rekap kota malam dan kalender bursa.
3. **Pengaturan:** roda jam ringkasan dan ambang "mendekati level".
4. **Analisa:** tombol Di server dan Di laptop bersebelahan, kartu progres untuk analisa B dan naik tinggi.
5. **Chat Claude dari HP** lewat laptop, dengan riwayat dan gambar.

## 2. PUTUSAN Ikhsan yang dipakai

| Waktu (WIB) | Putusan | Aturan | Tahap |
|---|---|---|---|
| 13 Des 2026 | Ringkasan malam 21.45, tunggu sampai 22.15 | JR1, JR2 | G11 |
| 6 Des 2026 | Watchlist HP hanya dibaca | GB4 | G15 |
| 25 Des 13.09 | Chat HP lewat antrean Supabase ke laptop, bukan API berbayar | CP1 | C1, C2 |
| 25 Des 13.21 | Chat HP disimpan 30 hari, terhapus otomatis, bisa dihapus manual | CP24 sampai CP26 | C4 |
| 25 Des 13.41 | Tombol Tanya ungu menyatu di kanan dock | DK2, DK3 | G4, C3 |
| 25 Des 14.08 | Tombol server dan laptop bersebelahan, kartu progres B | AL1 sampai AL5 | G12 |
| 25 Des 17.52 | App HP gelap saja | TT1 | semua |
| 25 Des 17.56 | Semua gerak dipakai, roda jam dipakai | GD sampai GB, BS, JR | G1 sampai G15, B1 |
| 25 Des 21.10 | Minta rangkuman dan prompt ini | - | - |

Pesan 21.10 ("buat rangkuman dan prompt yang rinci") diartikan sebagai setuju atas desain HP di kanvas, termasuk 26b dan 37 sampai 41. Itu **bukan** persetujuan SQL.

## 3. USULAN yang ikut dipakai

Dikerjakan sesuai usulan kecuali Ikhsan mengubahnya. Semua ditandai (U) di batasan logika.

- **Satu jari di chart Detail menyusur bar, dua jari menggeser dan memperbesar** (SC1). Sekarang satu jari menggeser chart.
- Batas tunggu ringkasan = jam pilihan + 30 menit, paling lambat 23.59; ringkasan kemarin masih bisa disusun sampai 03.00 (JR2, JR3).
- Pilihan jam 21.45 sampai 23.30, ambang 1% sampai 5% (JR1, JR7).
- Warna kalender: 0,4, 0,8, 1,5 persen (RK8). Data 520 bar (RK2).
- Donat mendapat irisan "Ambigu" (DN2), karena app menghitungnya sebagai hasil tersendiri.
- Geser "Analisa ulang" membuka lembar konfirmasi dulu, karena jalur server memakai biaya (GB3).
- Chat HP: 50 pertanyaan per hari, memakai Sonnet, tambahan teks sistem supaya jawabannya berbentuk seperti artboard 39 (CP10, CP16).
- 30 hari dihitung sejak pertanyaan terakhir di chat itu (CP26).
- Gambar: satu per pesan, singgah di Storage privat, dihapus setelah laptop mengambilnya (CG).

## 4. Beda kanvas yang disengaja

- Tanggal, harga, dan nama di gambar hanya contoh. Sebagian artboard masih 5 Des 2026 (ditulis Jumat, sebenarnya Sabtu) dan BBCA 9.250.
- Artboard lama masih memakai dock lama; semua layar mengikuti dock artboard 36 dan 45.
- Jam 22.00 di artboard 3, 29, 30: yang benar 21.45 atau pilihan pengguna.
- Kartu hasil di artboard 27 kunyit dan MA50 di artboard 21 kunyit: ikut TT4, jadi netral dan putih putus-putus.
- Artboard 32 tidak memuat Pasar global; kartunya tetap ada di app.
- Nama emiten ("Bank Central Asia Tbk") belum ada datanya, jadi tidak ditampilkan.
- Artboard 42 menggambar Intip lebih ringkas; isinya tetap seperti artboard 6.
- "laptop menyala" di tombol adalah syarat. App tidak bisa mengetahui keadaan laptop.
- Tulisan "(USULAN)", "Lihat geraknya", dan "Data contoh" di gambar adalah catatan kanvas.

## 5. Yang butuh setuju Ikhsan sebelum tahap C

**a. `sql/026_chat_hp.sql`** (tabel `chat_hp` dan `chat_hp_pesan`). **b. `sql/027_chat_hp_gambar.sql`** (bucket gambar, untuk C5 saja). Diterapkan terpisah, satu berkas satu persetujuan.

**c. Teks untuk CLAUDE.md**, ditambahkan di aturan b:

> - Chat dari HP (PUTUSAN Ikhsan 25 Des 2026 13.09 dan 13.21 WIB, rancangan `zyStock-machine-learning/sql/026_chat_hp.sql`, berlaku setelah Ikhsan menerapkan SQL itu): app HP boleh insert `chat_hp` (kolom `kode`) dan `chat_hp_pesan` (kolom `chat_id`, `pertanyaan`) milik sendiri, mengubah pertanyaannya menjadi `batal` atau `dihentikan` selama belum berakhir, serta menghapus chat miliknya dan pertanyaan yang tidak terjawab. App desktop yang terbuka, bila saklar "Terima permintaan dari HP" menyala, mengubah status, tahap, dan isi jawaban baris milik sendiri. Chat terhapus otomatis 30 hari sejak pertanyaan terakhir. Tabel lain tetap dilarang.

dan di aturan c, sesudah kalimat "Chat tidak menulis apa pun ke Supabase.":

> Pengecualian: chat yang dimulai dari HP, menurut aturan b. Chat yang dibuat di laptop tetap hanya di laptop.

Untuk C5 ditambah: "Gambar chat HP singgah di bucket privat `chat-hp-gambar` (`sql/027`) dan dihapus app setelah laptop mengambilnya."

**Akibat yang perlu diketahui:** pertanyaan dan jawaban chat HP tersimpan di Supabase, tidak hanya di laptop. HP dan desktop memakai login yang sama, jadi database tidak bisa membedakan mana yang menulis.

## 6. Tabel 58 artboard

| No | Artboard | Tahap | Yang berubah dari app sekarang |
|---|---|---|---|
| 1 | Login | A | tidak ada |
| 2 | Pertama | A | dock |
| 3 | Izin | G11 | jam mengikuti pilihan |
| 4 | Main | G9, G4 | dua kartu baru, dock |
| 5 | PetaPanas | G6 | kotak mekar |
| 6 | Intip | G7 | gerak |
| 7 | Kategori | G6 | baris mekar |
| 8 | PilihSektor | A | tidak ada |
| 9 | Istilah | G3 | lembar |
| 10 | KeAtas | G4 | pil |
| 10a, 10b, 10c | JenuhIhsg, JenuhDaftar, JenuhIstilah | paket Jenuh bawah | diperiksa di A |
| 11 | CariRiwayat | G3 | lembar |
| 12 | Cari | G3 | lembar |
| 13 | Detail | G2, G5, G12 | MA50, strip netral, judul, dua tombol |
| 14 | DetailGulir | G5 | judul menyusut |
| 15 | GeserSaham | G6 | mengikuti jari |
| 16 | Chart | G2 | MA50 |
| 17 | TeknikalSaham | G2 | periksa MA50 |
| 18 | PilihBroker | G3 | lembar |
| 19 | BeritaSaham | A | tidak ada |
| 19a, 19b | JenuhDetail, BrokerDetail | paket Jenuh bawah, G2 | MA50 putih |
| 20 | Analisa | G11, G13, G15 | ambang, progres naik, geser |
| 21 | Rincian | G2 | MA50 |
| 22 | Jurnal | G10 | donat |
| 23 | Badge | G4 | badge di dock baru |
| 23a | KartuAnalisa | G2, G15 | kunyit hanya perlu keputusan |
| 24 | AntreanAnalisa | A | periksa TT4 |
| 25 | MintaAnalisa | G3, G12 | lembar, dua tombol di belakangnya |
| 26 | ProsesAnalisa | G12 | progres server tetap |
| 26a | ProsesLaptop | G12 | baru, 8 keadaan |
| 26b | ProsesNaik | G13 | baru, 8 keadaan |
| 27 | HasilAnalisa | G2 | kartu netral, tag Baru |
| 28 | GagalAnalisa | G12 | teks gagal tetap |
| 29 | Notifikasi | G11 | jam |
| 30 | Ringkasan | G11 | jam, ambang |
| 31 | Pengaturan | G1, G11 | gerak dan getar, roda, penggeser |
| 32 | AturIHSG | G9 | 12 kartu |
| 33 | Offline | A | dock, chat offline |
| 34 | Teks200 | A | diperiksa tiap tahap |
| 35 | Logo | A | tidak ada |
| 36 | ChatMasuk | G4, C3 | dock, tombol Tanya |
| 37 | ChatBaru | C3 | baru |
| 38 | ChatMenunggu | C3 | baru, semua keadaan |
| 39 | ChatJawaban | C3 | baru |
| 40 | ChatRiwayat | C4 | baru |
| 41 | ChatGambar | C5 | baru |
| 42 | GerakMekar | G6, G7 | baru |
| 43 | GerakSusur | G5, G8 | baru |
| 44 | GerakKalender | G9 | baru |
| 45 | GerakTerbang | G14 | baru |
| 46 | GerakBusur | B1 | baru |
| 47 | GerakGeser | G15, C4 | baru |
| 48 | GerakDonat | G10 | baru |
| 49 | GerakPengaturan | G1, G3, G11 | baru |
| 50 | GerakAturan | G1 | tabel aturan |

## 7. Hal yang mudah salah

- **Detail adalah tab, bukan halaman yang didorong.** `Hero` atau `OpenContainer` tidak akan bekerja (KM2).
- **Sapuan tepi kiri milik sistem** di Android bernavigasi isyarat (KM6).
- **Paket yang tidak boleh dipakai:** `animations` 3.0.0, `smooth_sheets` 1.4.0, `flutter_slidable` 5.3.0 (tema app tidak terbaca karena sudah pindah ke `material_ui`), dan `haptic_feedback` 1.0.0 (butuh Kotlin bawaan AGP). Fungsi yang diperlukan sudah ada di `motor` dan `HapticFeedback` Flutter.
- **Kunci pengaturan baru** ditolak bila tidak masuk `KunciPengaturan.semua`.
- **`barUtamaProvider` hanya 120 bar**, tidak cukup untuk rekap setahun (RK2).
- **Desktop hanya melapor tahap "analisa"** untuk analisa B; tanpa AL7 kartu progres berhenti di tengah.
- **Status `menunggu_pilihan`** dipakai juga saat Claude sedang menganalisa di jenis naik (AL6).

## 8. Yang sudah dan belum diuji

Sudah (25 Des 2026, di Postgres 16 percobaan, **bukan** Supabase): 026 dan 027 terpasang tanpa galat; pertanyaan kedua di chat yang sama ditolak; kode salah, teks kosong, dan pengisian `user_id` atau `status` sendiri ditolak; peralihan status yang dilarang ditolak; pengguna lain tidak melihat, menambah, atau menghapus; anon ditolak; batas 50 bekerja; penyapu menandai 12 jam dan 5 menit serta menghapus lewat 30 hari; unggah ke folder orang lain ditolak. Skrip: `sql/uji/`. Skema `auth`, `cron`, `storage`, dan publikasinya tiruan.

Sudah: API `motor` 2.0.0 dan syarat versi `image_picker` dibaca dari sumber paketnya.

Belum:
- SQL di Supabase sungguhan, termasuk Realtime dan Storage.
- `motor` dan `image_picker` di dalam build app ini. `image_picker_android` terbaru mungkin bentrok dengan setelan Kotlin proyek; cadangannya di tahap C5.
- Kelancaran di HP sungguhan. Dock kaca dan kartu mekar paling mungkin berat.
- Kepatuhan Claude pada format jawaban HP (CP10); layarnya dibuat tetap terbaca bila tidak patuh.
- Isyarat kembali Android dengan versi Flutter di laptop.
