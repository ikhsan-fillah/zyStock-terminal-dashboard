# M10. Saham bergerak

Aturan: MG1 sampai MG5, LS8 sampai LS11. Acuan 12, 12b, 12c, 12d.

## Berkas
`layar_bergerak_hp.dart` (baru), `lib/features/ihsg/teks_bergerak.dart` (baru, tanpa tema: `kalimatBukanSinyal`, `kalimatUjiGerak`), `halaman_bergerak.dart` desktop (hanya mengimpor teksnya).

## Langkah
1. Kode dari `kodeWatchlistSayaProvider`, harga dari `siangProvider`, hasil dari `sahamBergerak`. Angka kecil pada tiap pilihan batas dihitung dengan fungsi yang sama untuk 2, 3, 5, 10.
2. Pilihan batas lewat `batasGerakProvider`; tersimpan karena penimpanya sudah dipasang di M3.
3. Sisi pertama = jumlah "sekarang" lebih banyak; bila sama, naik.
4. Tanda sementara dan gugur di baris dari hasil `barisSementara` yang sama dengan M8.
5. Tombol ke pengaturan notifikasi memakai rute dari M11; siapkan konstantanya sekarang.

## Jebakan
- `halaman_bergerak.dart` mengimpor shell dan tema desktop, jadi HP tidak boleh mengimpornya, juga untuk teksnya.
- Malam hari atau tanpa harga siang: ikuti acuan 12d, angka "-" dan bukan 0.
- Jam "Lewat" bisa tidak ada (geraknya terjadi di antara dua potret): tulis "-".

## Tes yang ditulis
Isi untuk 2, 3, 5, 10% sama dengan `docs/2026-12-29/harga-siang/contoh/harapan_bergerak.json`; sisi pertama; saham di dua sisi; "Lihat N saham lainnya"; jam kosong; kalimat bukan sinyal selalu ada; pilihan bertahan.
