# Laporan G9: kota malam dan kalender bursa

26 Desember 2026, cabang `fitur/hp-gerak-chat-20261225`. Belum di-push. Tidak ada SQL, tidak ada paket baru, tidak ada kueri tabel baru.

## Selesai

- **RK1.** Dua kartu baru "Rekap IHSG" dan "Kalender bursa" sesudah Teknikal IHSG (12 kartu). Susunan lama yang tersimpan mendapatnya di posisi bawaan tanpa mengubah urutan pilihan.
- **RK2.** `barRekapIhsgProvider`, 520 bar `^JKSE` (U), lewat cache bar yang sama. Ikut dibaca ulang saat tarik ke bawah dan keluar akun.
- **RK3, RK4.** Bulan dan tahun berjalan memakai pembanding periode sebelumnya, "-" bila tidak ada; nama periode menurut tanggal data.
- **RK5, RK6.** Kota malam 358 x 150, gedung tumbuh dengan pegas `gedung(i)` saat kartu pertama terlihat; tidak bisa diketuk; punya label pembaca layar.
- **RK7, RK8.** Kalender Senin sampai Jumat, sel 52, libur bergaris putus, "-" untuk yang tidak ada data, 9 warna Peta panas dengan ambang sendiri (U).
- **RK9.** Ketuk atau geser memilih hari; pindah bulan lewat dua tombol, bulan baru masuk dari samping.
- **RK10.** Lima status.
- Versi diam: tanpa tumbuh, tanpa angka berjalan, tanpa geser.

## Tes

- `rekap_kalender_test.dart` (hitungan murni, `kalender_tingkat` dari `contoh/gerak.json`), `rekap_ihsg_hp_test.dart`, tambahan di `susunan_ihsg_test.dart`. Dilihat gagal sebelum berkasnya ada.
- Ditemukan saat tangkapan layar: gedung tidak muncul di tab IHSG sesudah lompatan gulir (daftar sliver). Tes `ListView` dibuat gagal dulu, lalu diperbaiki.
- Tes HP: 990 lulus, 9 gagal pada putaran pertama. Tujuh di `atur_ihsg_test.dart` karena kartu menjadi 12 (angka harapan disesuaikan, tidak ada tes yang dihapus atau dilonggarkan), satu golden `seluler_ihsg_412.png` (diperbarui sesudah dilihat: hanya bertambah dua kartu), dan satu cacat: "November" di segmen terpotong di tengah pada 360 px teks 200% (diperbaiki). Yang gagal dijalankan ulang dan lulus; seluruh rangkaian tidak diulang.
- `flutter analyze` dan tes penuh digabung di akhir G10.

## Beda dari gambar

- Tag status ada di dalam kartu kalender, karena judulnya dipakai nama bulan dan dua tombol.

## PERLU DICEK

- Hari atau bulan yang tutupnya tetap digambar seperti turun (gedung kosong), mengikuti prototipe. Batasan tidak menyebut hari tetap.
- Di data contoh bulan berjalan November; kalimat dan warna belum dilihat dengan data IHSG sungguhan.
