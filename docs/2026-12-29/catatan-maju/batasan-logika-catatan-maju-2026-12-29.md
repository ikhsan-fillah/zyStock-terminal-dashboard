# Batasan logika: tab BUY SELL (Calon hari ini dan Catatan maju)

29 Des 2026. Menggantikan berkas 28 Des 2026. CM1 sampai CM31 lama tetap, dengan perubahan untuk harga siang di CM5, CM8, CM11, CM12, dan CM13. CM32 sampai CM38 baru.

Tanda **(U)** = USULAN. Rumus titik, potensi, status harga siang, dan aturan gugur: batasan `docs/2026-12-29/buy-sell/` (BS, ST, SG, HS, LB). Nama tabel dan kolom hanya dari `sql/030_catatan_maju.sql` dan `sql/034_titik_siang.sql`. `contoh/*.json` berbentuk persis seperti balasan Supabase.

## Umum

**CM1. Hanya membaca.** Tidak ada tombol tambah, ubah, hapus, atau hitung ulang. Semua diisi server pukul 21.42 WIB hari kerja (K3).

**CM2. App tidak menghitung ulang.** Potensi, status, hasil, dan ringkasan ditampilkan apa adanya. App hanya menyaring, mengurutkan, menghitung jumlah baris, menghitung jarak (CM8), dan membandingkan titik dengan harga siang (CM33).

**CM3. Tabel belum ada atau kosong** berarti status `kosong`, bukan galat.

**CM4. Lima status** dari baris terbaru `catatan_maju_malam`:
- `kosong`: tidak ada baris.
- `basi`: `tanggal` lebih lama dari hari bursa terakhir pada kesegaran harga yang sudah ada di app. Isi lama tetap tampil, diredupkan.
- `sebagian`: `belum_masuk` atau `gagal` tidak kosong. Pesan: "Harga N saham belum masuk malam ini. Calon mereka belum dihitung, jadi tidak ada di daftar ini." Saat saringan Watchlist atau Broker aktif, N hanya menghitung saham di daftar itu; bila hasilnya 0, tanpa pesan. `gagal`: "N saham gagal dihitung malam ini."
- `segar`: selain itu.
- `dimatikan`: seperti panel lain.

Kepala: "Dihitung 23 Des, 21.42 WIB" dari `dihitung_pada` dalam WIB.

**CM5. Tempat.** Tab utama "BUY SELL", rute `/buysell` (U), sesudah IHSG. Dua sub tab: "Calon hari ini" (bawaan) dan "Catatan maju". HP tidak berubah di paket ini. Halaman ini tidak memakai bar saham. Urutannya: "Sementara hari ini", "Calon tadi malam", dan di kanan kartu serta kotak Saham terkuat (acuan 01).

## Calon hari ini

**CM6. Sumber** `calon_harian`: semua saham aktif, satu baris per titik berumur 1 sampai 9 hari bursa.

**CM7. Saringan.** Watchlist (bawaan) = `watchlist.pilihan`. Broker = `broker_collect` dan `nilai` ≥ Rp5 miliar. Semua saham = `nilai` ≥ Rp5 miliar. Sisi: BUY dan SELL, BUY, SELL, beserta jumlahnya. Tanda ★ dan B memakai isi watchlist sekarang.

Watchlist juga memuat saham di bawah Rp5 miliar: angka Rp miliar kuning dan keterangannya "tampil di sini, tetapi tidak ikut Catatan maju".

**CM8. Kolom.** Kode, Sinyal, "Potensi tadi malam" (dengan batang rentang dan titik potensi awal), Potensi awal, Hari ke (`umur`, "baru" bila 1), Harga titik dan tanggalnya, "Harga 13.38" atau "Tutup", Jarak = harga ÷ harga titik − 1 (nol ditulis "0%"), Tanda, Rp miliar per hari. Tanda: StochRSI, Candle (hanya BUY; `cek_candle` null tidak digambar), MACD; ✓ atau ✕ beserta tooltipnya.

**CM9. Persen.** `persen` = angka saham itu. `sumber` "gabungan": tulisan "gabungan" di bawah angkanya. `persen` null: "-" dan "Harga di bawah Rp50" bila harga titik < 50, selain itu "-" saja. Angka gabungan lain hanya ada di kartu.

**CM10. Urutan.** Potensi tertinggi (bawaan), Paling baru, Kode. Persen null selalu paling bawah pada urutan potensi. Bila sama: `nilai` terbesar dulu, lalu kode.

**CM11. Klik baris** menampilkan kartu di kanan. Kartu memakai komponen LB5 dan LB6 dari paket buy-sell, tetapi angkanya dari `harian` server. Untuk tanda sementara dan gugur, riwayat titik dan indikasi pendukung dihitung dari bar saham itu, yang dimuat hanya saat barisnya dipilih; selama memuat ditulis "-". Tombol "Buka Detail saham" memilih kode itu dan membuka Detail. Kartu awal = baris pertama yang terlihat, dimulai dari "Sementara hari ini". Baris bisa dipilih dengan panah atas dan bawah serta Enter.

**CM12. Kotak "Saham terkuat"**. Selama ada harga siang ditambah kalimat: "Siang hari hanya SELL yang bisa muncul sebagai sementara, di chart Detail saham. BUY menunggu harga penutupan. Tanda terakhir dari penutupan:". Daftar SELL sementara untuk semua saham tidak dibuat, karena butuh hitungan server di jam bursa. Isi: `catatan_maju` berjenis `terkuat` yang `tanggal_lahir`-nya sama dengan malam terakhir. Bila kosong: "Belum ada BUY atau SELL baru dari Saham terkuat pada <tanggal>. Yang terakhir:" dan paling banyak 4 catatan `terkuat` terakhir. Keterangan "tidak punya persen" dan "Keuntungannya belum terbukti." selalu terlihat.

**CM13. Kosong.** "Belum ada calon di Watchlist hari ini." (atau Broker, atau daftar ini; dengan BUY atau SELL bila disaring). Belum pernah dihitung: "Calon belum pernah dihitung. Daftar ini terisi sesudah harga malam pertama masuk."

## Catatan maju: aturan server

**CM14. Lahir.** Titik balik: malam pertama titiknya terlihat (umur 1). Saham terkuat: hari sinyalnya. Hanya saham dengan nilai transaksi rata-rata 20 bar ≥ Rp5 miliar (U); terkuat sudah ≥ Rp20 miliar dari ST5 dan ST7.

**CM15. Dibekukan** saat lahir dan dijaga trigger: jenis, sisi, sebab, titik, tutup, potensi awal per saham dan gabungan, rentang, peringkat, nilai, ada di Watchlist atau Broker saat itu, dan versi aturan `bs-1`. Logika berubah berarti versi baru; hasil versi berbeda tidak digabung.

**CM16. Mulai kosong.** Sinyal yang sudah terlihat saat SQL diterapkan tidak dicatat, karena kelahirannya tidak disaksikan. Saham baru juga mulai malam berikutnya.

**CM17. Harga acuan** = pembukaan hari bursa sesudah lahir. `minggu1`, `minggu2`, `minggu3` = perubahan dari harga acuan ke tutup hari bursa ke-5, 10, 15.

**CM18. Hasil** dalam 15 hari bursa, dari high dan low. `target`: naik 10% (BUY) atau turun 10% (SELL) dari harga acuan lebih dulu. `batas`: harga titik ditembus lebih dulu. `tidak`: tidak keduanya. Kena keduanya di hari yang sama dihitung `batas`. Harga titik Saham terkuat = low terendah 10 bar (BUY) atau high tertinggi 4 bar (SELL) saat lahir.

**CM19. Status titik.** `gugur` bila ditembus dalam 10 bar, `pasti` bila bertahan 10 bar, selain itu `calon`. Ditentukan hanya dari harga. Karena BUY dan SELL di chart bergantian (BS2), sesekali sebuah tanda hilang dari chart padahal titiknya belum ditembus: 9 dari 649 pada uji. Catatannya tetap diikuti sampai jelas.

**CM20. Status catatan.** `menunggu` (belum ada hari pertama), `berjalan`, `selesai` (hari ke-15), `dihentikan`. Dihentikan bila tutup melonjak lebih dari 36% sehari (kemungkinan aksi korporasi yang belum disesuaikan) atau tidak ada harga lebih dari 45 hari. Yang dihentikan tidak masuk ringkasan hasil, tetapi jumlahnya disebut.

**CM21. Stock split sesudah dicatat.** Bila harga lama disesuaikan, `faktor_harga` bukan 1. App mengalikan harga beku dengan faktor itu dan menulis "Harga disesuaikan stock split".

**CM22. Malam terlewat** dikejar malam berikutnya, paling banyak 5 hari bursa, memakai harga sampai malam itu saja, dan `terlambat` bernilai true. Lebih dari 5: tidak dikejar.

**CM23. Pembanding.** Untuk tiap catatan selesai: hasil saham lain yang nilainya ≥ Rp5 miliar pada tanggal lahir yang sama, dengan jarak batas yang sama dari tutup. Tanpa ini, pasar yang sedang naik membuat BUY tampak bagus. Catatan yang lahir berdekatan saling mirip, jadi 30 catatan selesai belum berarti terbukti.

## Catatan maju: tampilan

**CM24. Ringkasan** dari `v_catatan_maju_ringkas`, versi aturan terbaru, tidak ikut saringan tabel. Empat baris selalu tampil: Titik balik BUY, SELL, Saham terkuat BUY, SELL. Kolom: Tercatat, Selesai, Naik / turun 10% dulu, Titiknya jebol dulu, Tidak keduanya, Median 3 minggu, tiap angka dengan "saham lain …%". Kurang dari 30 selesai: "12 dari 30", "belum cukup data", dan "-". Server sudah mengosongkan persennya; app tidak boleh menghitung sendiri.

**CM25. Potensi awal dibanding kenyataan** dari `v_catatan_maju_ketepatan`: kelompok sampai 35%, 36–50%, 51–65%, di atas 65%, angka per saham dan gabungan berdampingan. `ditulis` → `nyata`, dan jumlahnya. Kurang dari 30: "n dari 30". Tiap angka dikelompokkan menurut nilainya sendiri.

**CM26. Tabel** `catatan_maju`, terbaru dulu, 30 baris lalu "Muat 30 lagi" (halaman dibaca dari server). Kolom: Lahir, Kode, Jenis, Sinyal, Potensi awal, Status titik, Harga acuan, 1, 2, 3 minggu, Hasil, Hari berjalan ("7 dari 15"). Saringan: Watchlist, Semua, Broker (memakai `di_watchlist` dan `di_broker` saat lahir, supaya tidak memilih dengan melihat ke belakang), jenis, sisi, dan status. Saringan dikerjakan di kueri server.

**CM27. Teks.** `pasti` BUY "Jadi dasar", SELL "Jadi puncak"; `gugur` "Gugur"; `calon` "Masih calon"; `berhenti` dan jenis terkuat "-". `target` "Naik 10% dulu" atau "Turun 10% dulu"; `batas` "Jebol dasar dulu" atau "Tembus puncak dulu"; `tidak` "Tidak keduanya"; null "-". Untuk Saham terkuat `batas` ditulis "Jebol batas dulu" atau "Tembus batas dulu". `sebab`: volume "Volume bangun", tembus "Menembus", lanjut "Lanjut". `terlambat`: "Dicatat terlambat". Naik dan turun memakai ▲ ▼ dan +/−.

**CM28. Kartu catatan** sama dengan CM11. Titik balik memakai `harian` dan status titiknya. Saham terkuat: Potensi awal "-", Sebab, batas, tutup saat dicatat, dan "Saham terkuat tidak punya persen."

**CM29. Pengingat machine learning (U).** "Catatan selesai n dari 300", n = jumlah `selesai` pada versi terbaru. Mulai 300: "Sudah 300 catatan. Saatnya membahas model peluang naik 10%." Hanya tulisan; tidak menjalankan apa pun.

**CM30. Kosong.** "Catatan dimulai <tanggal malam pertama>. Hasil pertama muncul 1 minggu sesudah sinyal pertama."

**CM31. Kalimat yang selalu terlihat:**
- "Potensi adalah peluang titik ini tetap menjadi dasar atau puncak, bukan peluang untung."
- Ringkasan: "Belum termasuk biaya, bukan simulasi untung rugi."
- Contoh atau data uji tidak pernah tampil sebagai catatan sungguhan.

Tidak ada kata yang mengajak membeli atau menjual.

## Harga siang di "Calon hari ini"

**CM32. `titik_siang` (SQL 034)** memuat titik yang bisa menjadi BUY atau SELL baru besok, dihitung server pukul 21.46 WIB (K3). Dipakai hanya bila `tanggal`-nya sama dengan `ref_date`. Tabel belum ada atau tanggalnya lama: bagian "Sementara hari ini" menulis "Daftar tanda sementara belum tersedia. Tanda per saham tetap terlihat di chart Detail." Bagian lain tetap jalan.

**CM33. Penggabungan**, fungsi murni. Untuk tiap baris `titik_siang` dan `calon_harian`, ambil `harga_siang` saham itu menurut SG4, lalu terapkan HS11. Jarak dalam gerak wajar = HS13h dengan `atr` dari `titik_siang`. Jam gugur dari `harga_siang_potret` dan hanya diambil untuk saham yang gugur. Baru dan sudah ditembus pada potret pertama: tidak ditampilkan. Janggal atau belum bertransaksi: tidak masuk "Sementara hari ini"; calon tadi malam tetap tampil dengan harga "-".

**CM34. "Sementara hari ini"** (acuan 01). Kolom: Kode, Tanda, Titik kemarin, Harga, Jarak, Jarak dalam gerak wajar (batang 0 sampai 2 dengan garis di 0,5), Keadaan ("masih ada" atau "gugur 11.50"), Rp miliar. Urutan: yang masih ada dulu, jarak gerak wajar terbesar di atas; lalu yang gugur. Judul: "3 masih ada, 3 gugur". Saringan CM7 berlaku. Keterangan di bawahnya: "Titik kemarin masih menjadi harga terendah atau tertinggi, jadi bisa menjadi BUY atau SELL malam ini. Belum punya persen, dan bisa gugur sebelum bursa tutup. Garis kecil di batang jarak menandai 0,5 kali gerak wajar. Lewat dari itu, tanda jarang gugur. Ini tidak berarti harganya akan naik."

**CM35. "Gugur sementara"** di bagian bawah "Calon tadi malam", dengan judul "titiknya ditembus hari ini, menunggu kepastian dari penutupan". Tag abu-abu "✕ BUY", batang rentang diganti "Gugur 09.50, sempat 70" (harga `rendah` untuk BUY, `tinggi` untuk SELL). Persen tadi malam tetap, abu-abu. Urutan di dalamnya mengikuti CM10. Judul bagian atas: "17 masih ada, 12 gugur siang ini, dari 22 dari 39 saham Watchlist".

**CM36. Jumlah di tombol BUY dan SELL** menghitung calon tadi malam menurut saringan daftar, termasuk yang gugur. Tanda sementara tidak ikut karena punya hitungan sendiri.

**CM37. Status harga siang** di kanan atas: "Tanda sementara dihitung 13.50 WIB" (jam `diolah` putaran terakhir) dan tag "● HARGA SEGAR" dan seterusnya. Status calon (CM4) ditulis hanya bila bukan `segar`.
- `sebagian`: "Harga 19 saham belum terambil pada putaran terakhir. Tandanya memakai harga sebelumnya."
- `basi`: "Harga berhenti di 11.12 WIB. Tanda di bawah belum memakai harga sesudahnya, jadi bisa saja sudah gugur."
- `kosong`: "Harga hari ini belum ada. Tanda sementara mulai dihitung pukul 09.10 WIB." Kolom kembali "Tutup", tanpa gugur, dan kepala "Calon dihitung 28 Des, 21.42 WIB".
- `dimatikan`: "Harga siang sedang dimatikan. BUY dan SELL tetap dihitung sesudah penutupan."
- Tidak ada tanda: "Belum ada tanda sementara di Watchlist hari ini."
- Sesudah `ref_date` = hari ini: bagian "Sementara hari ini" tidak tampil dan "Potensi tadi malam" menjadi "Potensi" (U). Antara 20.00 dan 21.42 WIB calonnya masih malam sebelumnya, jadi CM4 `basi` berlaku.

**CM38. Catatan maju tidak memakai harga siang** (PUTUSAN 29 Des 11.21). Sub tab kedua sama sekali tidak berubah pada jam bursa.
