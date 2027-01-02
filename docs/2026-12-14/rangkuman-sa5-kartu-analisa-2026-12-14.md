# Rangkuman SA5: kartu ringkas tab Analisa bisa diketuk, 14 Desember 2026

Sumber: thread "Desain kanvas mobile Android zyStock" (14 Des 2026). Desain: kanvas https://claude.ai/artifact/RCyifw9n2DmFG3QbHLk3N4 , artboard 20 (Tab Analisa, diperbarui) dan 23a "Kartu ringkas Analisa bisa diketuk (USULAN)". Prompt: `prompt-cli-sa5-kartu-analisa-2026-12-14.md` di folder yang sama.

SA5 adalah tahap app HP biasa, lanjutan SA1-SA4 (docs/2026-12-13). Berbeda dari AO0-AO3 (analisa otomatis lewat Supabase, repo ML). SA5 tidak menulis ke Supabase dan tidak memanggil Claude.

## 1. Putusan Ikhsan 14 Des 2026
1. Ketiga kartu ringkas di atas tab Analisa (Perlu keputusan, N analisa aktif, N mendekati level) bisa diketuk dan membuka lembar (bottom sheet) berisi daftar saham. Chip di lembar: "Perlu keputusan N", "Aktif N", "Mendekati level N", chip awal = kartu yang diketuk.
2. Di layar Analisa tiap daftar tampil MAKSIMAL 3 saham. Bila lebih dari 3, kepala bagian menampilkan "Lihat semua N" (target 48 dp) yang membuka lembar. Bila 3 atau kurang, kepala tetap "N saham".
3. Bagian Berjalan tampil 2 kartu: atas = paling dekat TP berikutnya (TP1, atau TP2 bila TP1 sudah tersentuh); bawah = paling dekat SL. Ukuran = jarak persen harga tutup terakhir ke level (bukan kenaikan harian). Bila keduanya saham yang sama, posisi "dekat SL" diisi saham lain yang paling dekat SL. Bila hanya 1 analisa berjalan, tampil 1.
4. "Analisa aktif" = hanya analisa yang masih berjalan (menunggu entry atau sudah entry, termasuk setelah TP1). Saham Perlu keputusan TIDAK ikut dihitung, supaya tidak terhitung dua kali.
5. Lembar daftar diurutkan dari yang paling mendesak: jarak persen terkecil ke level mana pun (zona entry, SL, TP berikutnya). Perlu keputusan diurutkan dari tanggal status terbaru.

## 2. Keadaan kode per 14 Des 15.00 WIB (laptop, cabang fitur/android-ux-20261211, BELUM dikomit)
Sudah dikerjakan langsung dari thread:
- Kartu bisa diketuk dan membuka lembar daftar (`lib/features/seluler/data_analisa_hp.dart`: `daftar.perlu`, `daftar.semua`, `daftar.daftarMendekati`; layar `layar_analisa_seluler.dart`).
- Batas 3 per daftar dan "Lihat semua N" (`maksBarisAnalisa = 3`, widget `_LihatSemua`).
- Berjalan 2 kartu (`pilihBerjalanTampil` di `data_analisa_hp.dart`, harga tutup dari `dataDetailProvider`).
- `flutter test test/features/seluler/analisa_seluler_test.dart`: 17 tes lulus. Tes baru untuk semua perubahan ini BELUM ada.

Belum dikerjakan:
- Chevron kecil di pojok kanan atas tiap kartu sebagai tanda bisa diketuk; Semantics berlabel.
- Chip pindah daftar di lembar; tekan lama baris = intip; daftar kosong "Tidak ada saham di sini".
- Definisi "aktif" baru (butir 1.4) dan urutan paling mendesak (butir 1.5).
- Tes dan commit.

## 3. Risiko
- Perubahan belum dikomit di repo yang sama dengan SA1-SA4. Jangan jalankan SA1-SA4 dan SA5 bersamaan; commit SA5 hanya berisi berkas SA5.
- Angka kartu dan isi lembar harus dari satu sumber yang sama (jumlah baris = angka kartu).
- Data analisa hanya dibaca dari Supabase (aturan b tetap).

## 4. Cek manual di HP setelah SA5
- Ketuk tiap kartu: lembar terbuka dengan chip yang benar, jumlah baris sama dengan angka kartu.
- "Lihat semua" hanya muncul bila daftar lebih dari 3.
- Berjalan: kartu atas paling dekat TP, bawah paling dekat SL.
- Teks 200%: lembar tetap rapi.
