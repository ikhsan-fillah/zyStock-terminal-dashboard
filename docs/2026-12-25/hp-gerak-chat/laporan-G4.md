# Laporan G4: dock baru

26 Desember 2026, cabang `fitur/hp-gerak-chat-20261225`. Belum di-push. Tidak ada SQL, tidak ada paket baru.

## Selesai

- **DK1.** Dock tinggi 72, radius 36, isi berjarak 7, tiga kolom sama lebar, ikon 22 di atas label 13 px tebal. Pil lavender radius 29 bergeser dengan pegas "kembali" dan bisa dipotong.
- **TT3.** Kaca (blur 18) hanya sebesar dock. Warna lama `WarnaSeluler.dock` dibuang.
- **DK2, DK4.** `DockSeluler.tombolKanan`: slot 72 x 72 berjarak 8, sekarang kosong, jadi dock selebar layar.
- **DK5.** Badge perlu keputusan di kanan atas ikon Analisa (0 tanpa badge, 99 ditulis "9+"). Label dibuang bila tidak muat.
- **DK6.** Ketuk tab aktif tetap menggulir ke atas. Ganti tab bergetar "pilih" (GD5), tab aktif tidak.
- **DK7.** Pil "Kembali ke atas" (`pil_ke_atas.dart`), belum ada sebelumnya. Muncul saat menggulir naik dari lebih dari 900 px, hilang saat turun atau di puncak. Di Detail pil turun ke bawah bilah menempel. Berlaku di semua halaman tab yang memakai `HalamanTab`.
- **GD6.** Versi diam: pil dock langsung pindah, ketuk pil langsung melompat.

## Tes

- `dock_baru_test.dart` 16 tes, `pil_ke_atas_test.dart` 6 tes; keduanya dilihat gagal dulu (belum ada kodenya).
- `test/features/seluler`, `test/core/seluler`, `test/kebijakan`, empat berkas golden HP: 926 lulus.
- Golden diperbarui 27 berkas. Sebelum diperbarui, bedanya diperiksa di lima contoh: hanya daerah dock (dua lembar beda tipis karena dock terlihat lewat kaca).
- `flutter analyze` dan `flutter test` penuh **belum** dijalankan; digabung di akhir G5.

## Beda dari gambar

- Tombol Tanya di gambar 36 belum ada (DK4, tahap C3).
- Gambar 10 memberi cincin di sekeliling pil dock saat diketuk ulang; itu penjelas artboard, tidak dibuat.
- Pil "Kembali ke atas" 48 px dari atas halaman (USULAN, mengikuti posisi di gambar 10).
- Teks 200%: dock tinggal ikon. Tanpa ruang 8 px di sisi label, label sebenarnya "muat" tetapi berdesakan di ujung pil.

## PERLU DICEK

- Beban kaca blur dock saat menggulir belum dicoba di HP sungguhan.
