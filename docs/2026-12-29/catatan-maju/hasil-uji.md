# Hasil uji paket Catatan maju (Z1, 29 Des 2026)

## Z1

- `flutter analyze`: bersih.
- `flutter test --concurrency=2` seluruhnya: 4.818 lulus, 13 dilewati, 10 gagal. Sesudah
  diperbaiki, berkas yang gagal dijalankan ulang dan lulus. Jumlah akhir 4.828 tes:
  4.802 sebelum paket ditambah 26 tes baru.
- `flutter build windows --release --dart-define-from-file=env/app.json`: berhasil.

### 10 kegagalan dan perbaikannya

- 9 golden (IHSG, Detail, Orbit; segar, basi, kosong). Diperiksa per piksel: yang berbeda hanya
  baris piksel 41 sampai 74, yaitu baris tab yang kini memuat "BUY SELL". Kesembilan golden itu
  diperbarui.
- WL12 ("tidak ada ★ di lib/ di luar panel saham Detail"). CM7 meminta tanda ★ di tab BUY SELL
  dengan arti yang sama (Watchlist). Tulisannya disatukan di `bagian_buy_sell.dart` dan berkas
  itu ditambahkan ke daftar yang boleh.

### Tes lama yang diubah karena perilakunya memang berubah

- `kepala_test`: tab BUY SELL sekarang ada (urutan, fokus Tab, dan letak sesuai kanvas tanpa
  pergeseran buatan).
- `tab_buy_sell_test`: link "Semua calon hari ini" sekarang ada (LB10).
- `arti_label_test`: dua teks "Lihat di" kembali sama persis dengan kanvas (LB11).

## Cara menyimpang dari prompt

- CM2 dan CM3 dikomit jadi satu, karena halaman induknya mengimpor keduanya.

## Z2 (uji sungguhan): BELUM DIUJI

Butir a sampai g belum dijalankan dengan data live. Versi app tidak dinaikkan dan CHANGELOG
tidak diisi: aturan n dan `CHANGELOG.md` belum ada di cabang ini (PR #16 belum digabung).

## Belum ada tesnya

- Status harga siang "sebagian" dan "dimatikan" di halaman ini.
- Tanda pindah ke gugur saat harga baru masuk selagi halaman terbuka.
- Tiap status titik, hasil, dihentikan, terlambat, dan split di tabel Catatan maju.
- Saringan Catatan maju sampai ke kueri Supabase (yang diuji hanya data contoh).
- Label pembaca layar dan tombol Enter.

## PERLU DICEK

- CM9 menaruh "gabungan" di bawah angka, acuan menaruhnya di samping. Diikuti acuan.
- Tombol "Buka Detail saham" ada di bawah kartu, di acuan di dalam kartu.
- Kalimat pengingat machine learning mengikuti CM29, bukan teks di gambar acuan.
- Nama rute `/buysell` dan jam muat ulang 21.48 WIB adalah USULAN.
- Paket tidak menyebut kata perintah untuk bilah perintah, jadi tidak ditambahkan.
- Mode contoh: status calon "basi" (malam contoh 23 Des, harga acuan 28 Des) dan kartu tanda
  sementara bisa berisi "-" karena bar saham contoh tidak sampai tanggal itu.
