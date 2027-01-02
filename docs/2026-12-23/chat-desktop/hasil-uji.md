# Hasil uji chat desktop (D6)

24 Des 2026. Cabang `fitur/chat-claude-20261223`, kode pada commit `6cf0b87` (D5).

## Cara menguji

- **Asap:** kode app yang sama (penjalan, riwayat, penyusun data) dijalankan dari tes sementara dengan `claude.exe` 2.1.357 asli. Data saham memakai data contoh BBCA (bukan data live), gambar uji buatan sendiri (kode `ZQXW`), riwayat di folder sementara. Variabel `CLAUDE*` dan `ANTHROPIC*` dibuang dulu supaya sama dengan app yang dibuka dari Explorer. Tes itu tidak dikomit.
- **App utuh:** widget test di mode sample dengan penjalan tiruan.
- **Belum ada** yang diklik di jendela app sungguhan. Itu bagian "bersama Ikhsan".

## Perintah

| Perintah | Hasil |
|---|---|
| `flutter analyze` | bersih |
| `flutter test` | 3675 lulus |
| `flutter build windows --release` | berhasil (538 detik; DLL `pasteboard` dan `file_selector` ikut) |
| Menjalankan `.exe` dengan data live | BELUM DIUJI |

Build release dibuat di salinan kerja terpisah supaya `build/windows/x64/runner/Release` tidak tertimpa.

## Butir uji

| Butir | Hasil | Bukti |
|---|---|---|
| a. S1 sama dengan label chart | LULUS (data contoh) | Jawaban menyebut S1 2.030. Di app utuh, level di data chat sama dengan chart: jendela 65 bar, S1 2.030, R1–R5 2.070 sampai 2.480. |
| b. Lanjut, tutup dan buka, lanjut dari Riwayat | LULUS (simulasi) | Sesi yang sama dipakai tiga kali; sesudah wadah app dibuang lalu dibuat lagi, riwayat 4 pesan terbaca dan jawaban ketiga ingat angka S1. |
| c. Berhenti, lalu tanya lagi | LULUS | Potongan tersimpan; pertanyaan berikutnya dijawab dengan sesi baru (CH6). |
| d. Zoom sampai S1 berubah, lalu tanya | BELUM DIUJI | Yang sudah terbukti: data chat mengikuti jendela chart yang tampil (butir a). |
| e. Tempel gambar saham di luar app | BELUM DIUJI (papan klip) | Gambar lewat lampiran terbaca: kode `ZQXW`, support 1.230, resist 1.780. Ctrl+V sungguhan belum dicoba. |
| f. Memakai "kamu", tebal dan daftar | LULUS | Jawaban asli digambar ulang di kotak chat; tebal dan daftar tampil benar. |
| g. Hapus satu chat | LULUS | Berkas riwayat, `<id>.jsonl`, dan gambarnya hilang. Jumlah sesi turun tepat satu (147 ke 146). |
| h. Tutup saat menjawab | LULUS (jalur keluar app) | Satu proses `claude.exe` saat menjawab, nol sesudah dihentikan. Menutup jendela sungguhan belum dicoba. |
| i. Analisa swing B tetap normal | BELUM DIUJI | Argumen dan prompt analisa B tidak diubah, dan tesnya lulus. |
| j. Gambar dengan `--safe-mode` | LULUS | Gambar terbaca. Berkas sesi tidak memuat `CLAUDE.md`, `RTK.md`, teks hook, atau nama plugin; tidak ada `tool_use`. |

## Temuan

1. **Perlu keputusan.** Walau memakai `--safe-mode`, Claude Code tetap menambahkan ke tiap sesi: email akun (sudah disebut di aturan c), **folder kerja** (memuat nama akun Windows), dan **versi Windows**. Dua yang terakhir belum disebut di teks pengecualian aturan c. Pilihannya: menambah kalimat di aturan c, atau memindah folder kerja chat ke luar folder profil (versi Windows tetap terkirim).
2. Bila jawaban pertama dihentikan, pertanyaan berikutnya tidak membawa pertanyaan yang dihentikan itu (mengikuti CH6).
3. Menyalin sel Excel lalu Ctrl+V melampirkan gambar, bukan teks, karena "gambar dulu" (belum dicoba).
4. Bila chart belum pernah dibuka, data chat memakai 90 bar (USULAN) tetapi judulnya tetap "Level yang sedang tampil di chart".
