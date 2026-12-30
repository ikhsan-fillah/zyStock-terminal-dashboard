# Laporan G3: lembar seragam dan pesan bawah

26 Desember 2026, cabang `fitur/hp-gerak-chat-20261225`. Belum di-push. Tidak ada SQL yang dijalankan, tidak ada paket baru.

## Selesai

- **LB1.** `bukaLembarSeluler` (`lib/features/seluler/lembar_seluler.dart`) menggantikan keenam `showModalBottomSheet`: daftar analisa, Tambah broker, Cari, Istilah, Minta analisa, Saring jurnal.
- **LB2.** Jarak 8 px (ditambah bilah sistem), radius 36, kaca (blur 18), gagang 5 x 40, judul 24 px, tombol tutup bulat 44 px (`TombolTutupLembar`), tinggi paling banyak 88% layar.
- **LB3.** Tutup bila ditarik lebih dari 35% atau dilepas lebih cepat dari 700 px per detik; ke atas karet m = 36; tirai 0,62 x (1 − y / tinggi); pegas "lembar".
- **LB4.** Isi bergulir dulu, lembar ikut hanya saat isi di puncak; papan ketik mendorong lembar ke atas.
- **LB5.** Nilai kembalian, tombol kembali Android, dan ketuk tirai seperti semula; nama rute untuk pembaca layar dari `MaterialLocalizations`; tertutup lewat jalan apa pun = satu getar jadi.
- **LB6.** `PesanSeluler` (`pesan_seluler.dart`) menggantikan semua `SnackBar` HP (keluar akun, bisukan saham, tautan berita, salin log, dua pesan di Minta analisa).
- **GD6.** Sakelar "Gerak penuh" mati atau pengaturan sistem "kurangi gerak": lembar dan pesan muncul dan hilang tanpa gerak; seret tetap mengikuti jari.
- **TT3.** `BackdropFilter` hanya di lembar (dock menyusul di G4).

## Tes

- `test/features/seluler/lembar_seluler_test.dart`: 23 tes (34% kembali dan 36% tutup, jentikan, karet, tirai, tombol kembali, nilai kembalian, getar, isi bergulir, papan ketik, dua versi diam, lima lembar di 360x740 teks 200% dan 390x844, empat tes pesan bawah).
- Sebelas tes pertama langsung lulus tanpa sempat terlihat gagal. Tiga aturan (ambang 35%, karet 36, getar) lalu dirusak sementara: ketiga tesnya gagal, dan berkas aslinya dikembalikan.
- Lembar Tambah broker di 360x740 teks 200% diuji di `flow_seluler_test.dart`.
- Tiga tes lama hanya diganti cara mencari lembarnya (dulu `BottomSheet` dan tooltip "Tutup"); pemeriksaannya sama.
- Folder `test/features/seluler`, `test/core/seluler`, `test/kebijakan`, dan empat berkas golden HP: 902 lulus (sebelum satu tes broker ditambahkan; `flow_seluler_test.dart` sesudahnya 19 lulus).
- `test/kebijakan/tanpa_snackbar_hp_test.dart` menjaga agar kode HP tidak memakai `SnackBar` lagi (gagal dulu dengan empat berkas, lalu lulus sesudah diganti). Sesudah penggantian itu `test/kebijakan` dan `test/features/seluler`: 724 lulus.
- Golden diperbarui dua: `seluler_cari_390`, `seluler_pilih_broker_390` (bentuk lembar).
- `flutter analyze` dan `flutter test` penuh **belum** dijalankan; digabung di akhir G5.

## Beda dari gambar

- Judul "Pilih saham" 24 px, di gambar 12 sekitar 30 px. Batasan LB2 yang dipakai.
- Daftar di Tambah broker tetap kartu terpisah (gambar 18 satu kotak bergaris). Isi lembar tidak diubah (LB1).
- Saring jurnal sekarang punya dua jalan tutup: tombol bulat baru (LB2) dan tombol "Tutup" lama di bawah (LB1).

## PERLU DICEK

- Perlu tombol "Tutup" bawah di Saring jurnal dibuang? Usul: ya, karena sudah ada tombol bulat.
- "Urungkan" (LB6) belum punya pemakai di app; `PesanSeluler` sudah menerima aksi untuk dipakai nanti.
- Rasa seret, papan ketik, dan beban kaca blur belum dicoba di HP sungguhan.
