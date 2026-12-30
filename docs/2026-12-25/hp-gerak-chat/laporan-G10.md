# Laporan G10: donat Jurnal

26 Desember 2026, cabang `fitur/hp-gerak-chat-20261225`. Belum di-push. Tidak ada SQL, tidak ada paket baru, tidak ada kueri baru.

## Selesai

- **DN1.** Sesudah win rate, sebelum kurva ekuitas (U); mengikuti saringan Jurnal.
- **DN2.** Enam irisan dalam urutan dan warna batasan, termasuk Ambigu (U). Yang bernilai 0 tidak digambar tetapi ada di legenda.
- **DN3.** Cincin 112/72, celah 0,025 rad, terpilih keluar 11 px, lainnya opasitas 0,62.
- **DN4.** Ketuk iris, ketuk legenda, atau geser memutar. Hanya geser mendatar yang direbut, jadi geser tegak tetap menggulir. Getar hanya saat irisan berganti.
- **DN5.** Satu kategori 100% digambar sebagai cincin utuh.
- Versi diam: irisan dan angka langsung berpindah.

## Tes

- `donat_jurnal_test.dart` (hitungan, `donat` dari `contoh/gerak.json`), `donat_jurnal_hp_test.dart`, satu tes letak di `jurnal_seluler_test.dart`.
- Satu tes lama ("n 0: win rate "-", bukan 0%") tersandung "Terlewat, 100%" di donat. Pencarinya dibuat tepat: "0%" yang berdiri sendiri, tetap di seluruh layar.
- Akhir tahap (analyze dan tes penuh digabung untuk G6 sampai G10): tes penuh 4.146 lulus, 1 gagal, yaitu golden `seluler_jurnal_390.png` yang memang bertambah donat (diperbarui sesudah dilihat, lalu lulus). `flutter analyze` menemukan 7 hal dari G6 sampai G9 (satu `unawaited_futures` di `wadah_tab.dart`, impor tak terpakai, dan pemakaian usang di dua tes); semuanya diperbaiki di komit ini dan analyze kini bersih.

## Beda dari gambar

- Tanpa analisa selesai (tetapi ada analisa tercatat) tertulis "Belum ada analisa selesai.". Kalimat kosong Jurnal yang lama berbunyi "setelah ada analisa yang tercatat", jadi tidak benar untuk keadaan ini.
- Pembaca layar membaca donat sebagai satu kalimat; pilihan dilakukan lewat tombol legenda.

## PERLU DICEK

- Warna Ambigu (`petaTeksDatar`) dan Kedaluwarsa (`teks3`) sama-sama abu-abu dan mirip.
- Chip "Wilson 95%" di kartu win rate tampak sangat pudar di atas lavender (sudah begitu sebelum tahap ini).
