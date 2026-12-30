# Batasan logika: Semua saham, Watchlist, Broker

Tanda **(U)** = USULAN.

**WL1. Tiga daftar.** Semua = daftar `susunUniverse` yang sekarang. Watchlist = `is_active` dan `pilihan == true`. Broker = `is_active` dan `broker_collect == true`. Watchlist dan Broker tidak saling mengubah.

**WL2. Kolom belum ada.** `WatchlistItem.pilihan` bertipe `bool?`. Bila database menjawab kolom tidak dikenal (kode `42703`) saat membaca, ulangi sekali dengan daftar kolom lama; `pilihan` menjadi null. Saat semuanya null: bintang mati dengan tooltip "Menunggu pembaruan database", chip Watchlist menulis "-", dan daftar yang terbuka adalah Semua. Galat lain tidak ditelan.

**WL3. Menulis.** Satu metode baru `ubahPilihan(kode, nilai:)` di `WatchlistRepository`, pola sama dengan `ubahBroker`: `update` hanya kolom `pilihan`, disaring `ticker` dan `is_active = true`. Tidak ada delete, upsert, atau rpc. `watchlist_repository_live.dart` tetap satu-satunya berkas yang menulis tabel ini. Saham yang belum punya baris ditambahkan dulu, seperti pada B.

**WL4. Batas Broker 10.** `maksBrokerWatchlist` tetap diperiksa di app sebelum menulis. Penolakan dari database (kode `23514`) ditampilkan dengan `pesanBatasB`. Watchlist tidak dibatasi.

**WL5. Panel Detail.** Judul panel "Saham". Tiga chip: "Semua 154", "Watchlist 39", "Broker 7/10". Teks "Broker n/10" di kanan chip dihapus karena sudah ada di chip. Bila tidak muat, chip turun baris, tidak terpotong.

**WL6. Daftar yang terbuka (U).** Pertama kali: Watchlist bila ada isinya, selain itu Semua. Pilihan terakhir disimpan di SharedPreferences.

**WL7. Bintang (U).** ★ = ada di Watchlist, ☆ = tidak. Tombol 20 × 18 px di kiri tombol B, dengan tooltip dan label pembaca layar "Masukkan BBCA ke Watchlist" atau "Keluarkan BBCA dari Watchlist". `lebarWatchlistDetail` 256 menjadi 276 supaya kolom Tutup tidak menyempit.

**WL8. Mengeluarkan dari Watchlist** hanya mengubah `pilihan`. Data saham tetap diambil. Baris hilang dari chip Watchlist, dan saham yang sedang dibuka di chart tidak berganti. Tombol × lama (hanya saham backfill) tidak berubah.

**WL9. Menambah saham.** "+ Tambah" memasukkan ke Semua saham. Bila chip Watchlist sedang terbuka, saham itu langsung diberi bintang (U). Bila pemberian bintang gagal, sahamnya tetap ditambahkan dan galatnya ditampilkan.

**WL10. Urutan.** Semua dan Watchlist: abjad (U; sekarang B di atas). Broker: abjad.

**WL11. Daftar kosong.** Watchlist: "Watchlist masih kosong. Tekan ☆ pada saham di daftar Semua." Broker: "Belum ada saham broker. Tekan B pada saham mana pun, paling banyak 10."

**WL12. Orbit.** ★ yang berarti saham B diganti huruf "B". Legenda ikut diganti.

**WL13. Pemindai IHSG.** Tambah chip "Watchlist" di `FilterPemindai`, tepat sesudah Semua. Chip B tetap, labelnya menjadi "Broker".

**WL14. Tidak berubah.** Ringkasan broker, tab Broker, `swingBProvider`, daftar Fundamental, dan chip Berita tetap memakai `broker_collect`.

**WL15. HP (PUTUSAN 27 Des 21.33, tahap W4).** "Watchlist saya" di tab IHSG memakai `pilihan`. HP tetap hanya membaca, tanpa tombol bintang. Cache lama yang tidak memuat `pilihan` dibaca null, lalu memakai daftar Broker sampai data baru masuk. Bagian lain di HP yang memang soal broker tidak berubah.
