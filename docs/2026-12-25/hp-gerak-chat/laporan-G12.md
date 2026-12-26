# Laporan G12: tombol server dan laptop, progres analisa B

26 Desember 2026, cabang `fitur/hp-gerak-chat-20261225`. Belum di-push. Tidak ada SQL, tidak ada paket baru. Dua commit: "G12a: laporan tahap analisa B" (desktop) lalu "G12" (HP).

## Selesai

- **AL7 (desktop).** Laptop melapor tiap pergantian tahap (mengambil data, Claude menganalisa, memeriksa, menyimpan), sekali per tahap dan berurutan; langganan ditutup di `finally`. Tampilan desktop tidak berubah.
- **AL1 sampai AL4.** Detail: satu panel dengan tombol "Di server" dan "Di laptop" (76 px, radius 24, jarak 10). Server lewat lembar konfirmasi, laptop langsung mengirim. Selama salah satu berjalan, kedua tombol hilang.
- **AL5, AL8, AL10.** Kartu lima tahap sesuai artboard 26a: jalur HP ke laptop, segmen, daftar tahap, waktu berjalan, "Batalkan" hanya saat antre. Tahap tidak mundur bila laporan datang terlambat. "Selesai" tampil 1,5 detik, tidak muncul lagi saat dibuka ulang, lalu analisanya bertanda "Baru".
- **AL9.** Gagal: kartu dengan alasan dari server dan "Coba lagi" lewat jalur yang sama. Kedaluwarsa dan batal memakai teks lama.
- **AL12.** Antrean laptop tidak dibaca selama app di latar.
- Gerak dimatikan: garis putus dan kedip diam (GD6).

## Keputusan yang perlu diketahui (U)

- Tanda "Baru" untuk hasil laptop: permintaan selesai kurang dari sehari dan analisa terakhir berversi aturan B. Antrean laptop tidak mencatat id analisa.
- Saham tanpa analisa: "Belum ada analisa untuk BBCA."
- Teks 200%: kedua tombol ditumpuk, bukan bersebelahan.

## Tes

- `proses_laptop_hp_test.dart`, `proses_laptop_test.dart`, tambahan di `pekerja_antrean_laptop_test.dart`.
- Tes lama disesuaikan karena desainnya berubah: tombol minta kini tombol "Di server"; tombol "Sedang berjalan, tunggu hasilnya" sudah tidak ada (AL3); saat gagal, tombol minta tetap tampil bersama "Coba lagi"; lembar kuota habis dibuka langsung di tes karena tombolnya kini nonaktif.
- `flutter analyze` bersih. Seluruh tes HP, core, kebijakan, dan golden HP: 1.048 lulus. Seluruh suite dijalankan di akhir G15.

## Beda dari gambar

- Kartu progres di bawah strip analisa swing, bukan di atasnya (di app ada chart di antara kepala dan strip).
- Kartu gagal punya tombol "Coba lagi" (batasan AL9); judul bagian di bawahnya tetap "Analisa ulang BBCA".
- Catatan bawah gambar ("Tahap dan waktu dibaca dari antrean...") adalah keterangan kanvas, tidak dipasang.

## PERLU DICEK

- **Saat kuota server habis, "Salin kalimat saja, cara lama" tidak bisa dibuka lagi dari Detail**, karena cara itu ada di dalam lembar server dan tombol server nonaktif (AL4). Bila masih dipakai, bisa ditambah tautan kecil di panel.
- Antrean **server** masih dibaca tiap 3 detik saat app di latar (perilaku lama), karena dari situ notifikasi selesai dikirim.
- `KartuLaptopHp` untuk satu saham tidak lagi dipakai di app; dibereskan bersama G13.
- Belum dicoba di HP dan laptop sungguhan.
