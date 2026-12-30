# Laporan G5: judul menyusut

26 Desember 2026, cabang `fitur/hp-gerak-chat-20261225`. Belum di-push. Tidak ada SQL, tidak ada paket baru.

## Selesai

- **JS1, JS2.** Kode saham 92 px bergerak dari (14, y awal) ke (74, 24) dengan skala 1 ke 0,28, terikat posisi gulir. Fungsi murni di `lib/core/seluler/judul_menyusut.dart`, sama dengan `contoh/gerak.json`.
- **JS3.** `JudulMenyusut` menggantikan judul di `KepalaSaham` dan di bilah lama. Kepala kecil berisi tombol Kembali, harga, titik `i/N`, dan ganti saham. Baris chip menempel di bawahnya.
- **JS4.** Judul dikecilkan sebanding bila tidak muat (diuji 320 px). Di atas 130% ukuran awalnya tidak ikut membesar.
- **JS5.** Baris "Nama emiten -" dibuang.
- **JS6.** Satu judul `header` untuk pembaca layar.
- **GD6.** Versi diam berganti sekali di `t > 0,55`.
- Lompatan chip dan batas "bagian aktif" mengikuti tinggi kepala yang baru.

## Tes

- `judul_menyusut_test.dart` (fungsi murni) dan `judul_menyusut_hp_test.dart` (14 tes layar). Tes fungsi, tabrakan di layar sempit, dan spanduk terlambat dilihat gagal dulu; tes layar lainnya ditulis sesudah kodenya.
- Tes lama yang disesuaikan: kode saham kini dicari lewat kunci judul; "Nama emiten -" kini harus tidak ada; dua tes menggulir sasaran ke tengah layar (bukan 0,3) karena di atas tertutup kepala kecil; tes chip Jenuh bawah mengetuk chip yang menempel.
- Golden chart layar penuh sempat salah foto (ketukan kena kepala kecil, terfoto halaman Detail). Golden lama dikembalikan, posisi gulir tes diperbaiki, dan ditambah pemeriksaan `LayarChartPenuh`.
- Golden diperbarui: `seluler_detail_390`, `seluler_teknikal_390`, `seluler_cari_390`, `seluler_pilih_broker_390`, enam `seluler_ukuran_detail_*`.
- `flutter analyze` bersih dan `flutter test` penuh 4.079 lulus (26 Des). Analyze sempat menemukan 7 temuan, sebagian peninggalan G2 dan G3 (belum dijalankan sejak tahap 0): impor tak terpakai, satu `const`, dan satu akses `controller` terproteksi di `lembar_seluler.dart`. Semuanya dibereskan di commit ini.

## Beda dari gambar

- Nama emiten tidak ditulis (JS5).
- Halaman Detail tetap punya kepala "Ganti saham, lonceng, pengaturan" di puncak. Di gambar 43 tombol Kembali ada sejak puncak; di app tombol itu baru muncul bersama kepala kecil.
- Tombol Kembali sekarang selalu ke tab IHSG (USULAN). G6 menggantinya dengan kembali ke kartu asal (KM5).
- Titik `i/N` di puncak berada di baris sendiri di atas kode, bekas tempat nama emiten. Barisnya dipertahankan juga untuk saham di luar watchlist supaya judul tidak menimpa harga saat menyusut.
- Di layar sempit dengan teks besar, harga dan titik turun ke baris kedua di bawah judul kecil.
- Di tengah gulir, kepala kecil memudar masuk seluruhnya (termasuk tombolnya), jadi isi halaman sesaat tembus di belakangnya.

## PERLU DICEK

- Efek regang Android saat menarik melewati puncak: judul besar tidak ikut meregang bersama isi. Belum dicoba di HP sungguhan.
- Di layar mendatar (tinggi 390), kepala kecil dan chip memakan sekitar 130 px.
