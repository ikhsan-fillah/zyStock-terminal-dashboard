# Rangkuman: chat Claude di app desktop

Dibuat 23 Des 2026. Desain: [kanvas desktop](https://claude.ai/artifact/5eusEmVVVYphToKiGd5cvg), artboard 8 (interaktif), 8b (animasi dan keadaan), 8c (komponen ChatPanel, acuan ukuran dan warna), 8d (gambar, cek angka, tambahan).

## 1. Putusan Ikhsan (23 Des 2026)
- Tombol bulat 56 px di kanan bawah, ada di semua halaman, berubah jadi kotak chat 380 × 560. Bisa diperbesar ke 640 × 720.
- Jawaban dari `claude -p` di laptop, Sonnet atau Haiku (dipilih pengguna, PUTUSAN Ikhsan 24 Des 2026), effort medium, tanpa tool, muncul bertahap, bisa dihentikan, dan bisa dilanjutkan.
- Chat mengikuti saham yang sedang dipilih. Riwayat per saham.
- Tambahan yang disetujui: tombol bisa digeser, tombol "Tanya" di panel, cek angka, garis "Data diperbarui", lampiran gambar untuk saham yang datanya tidak ada di app.
- Indikator 60 bar, dan level S/R mengikuti yang sedang tampil di chart.
- Riwayat disimpan lokal di laptop, bukan di Supabase.
- Border ungu cerah.
- **U1 dan U2 di bawah DISETUJUI** (kartu keputusan, 23 Des 2026 15.33 WIB).

Putusan sesudah D0 (Ikhsan, 23 Des 2026; dasar: `laporan-d0.md`):
- `claude` dijalankan dengan `--safe-mode`, supaya `CLAUDE.md`, hook, dan skill di laptop tidak ikut ke chat.
- (diganti PUTUSAN Ikhsan 24 Des 2026) Tombol mengambang membuka chat umum yang tidak terikat saham; kode saham diketik sendiri atau dibawa tombol "Tanya".
- Level S/R yang dikirim sampai 5 per sisi (`maksLevelSrChart`), sudah dibulatkan `bulatkanKeTick`.

## 2. Usulan: U1 dan U2 sudah disetujui, U3 dan U4 masih USULAN
| No | Usulan | Alasan |
|---|---|---|
| U1 (DISETUJUI) | Teks pengecualian aturan c (bagian 3) | Aturan c melarang memanggil Anthropic dari kode app. Chat perlu izin tertulis seperti analisa B. |
| U2 (DISETUJUI) | Dua paket baru: `pasteboard` 0.6.2 dan `file_selector` 1.1.0 | `Clipboard` bawaan Flutter hanya membaca teks, jadi Ctrl+V gambar butuh paket. `file_selector` dipakai tombol lampirkan. Batas SDK keduanya cocok dengan pubspec sekarang (dicek di pub.dev 23 Des). Build Windows belum diuji. |
| U3 | Chat boleh berjalan bersamaan dengan satu analisa swing | Chat dan analisa memakai proses dan folder berbeda. Kuota langganannya tetap satu. |
| U4 | "Hapus semua" menghapus chat saham yang sedang dibuka saja | Sesuai isi daftar Riwayat, jadi tidak ada yang terhapus tanpa terlihat. |

## 3. Teks pengecualian aturan c (PUTUSAN Ikhsan 23 Des 2026 15.33 WIB)
> Pengecualian chat Claude: app desktop boleh menjalankan `claude.exe` di laptop pengguna, dengan login langganan pengguna sendiri, untuk fitur chat. Yang boleh dikirim hanya pesan pengguna, gambar yang ditempel pengguna, dan data zyStock yang relevan dengan pertanyaan: saham atau panel yang sedang dibuka, saham yang disebut di pertanyaan (paling banyak 3), dan ringkasan watchlist bila pertanyaannya soal pasar atau watchlist (data saham itu termasuk fundamentalnya bila ditanya). Chat hanya membahas seputar saham, seluas-luasnya. (diperluas PUTUSAN Ikhsan 24 Des 2026) Semua tool dan MCP dimatikan. Riwayat disimpan di laptop. Chat tidak menulis apa pun ke Supabase. Memanggil API Anthropic langsung dan menyimpan kunci atau token tetap dilarang. Email akun Claude ikut terkirim ke Anthropic karena ditambahkan Claude Code sendiri; app tidak menambahkannya.

Kalimat terakhir ditambahkan atas PUTUSAN Ikhsan sesudah D0 (23 Des 2026).

## 4. Alur satu pesan
1. Pengguna menekan Enter. App memeriksa: `claude.exe` ada, tidak ada variabel kunci API, dan tidak ada jawaban chat lain yang masih berjalan.
2. App menyusun teks data saham dari Supabase (yang sudah dibaca app) dan level chart. Data hanya dikirim di pesan pertama, atau lagi bila berubah.
3. App menjalankan `claude` dengan `--safe-mode`: `--session-id` untuk chat baru, `--resume` untuk lanjutan. Pesan masuk lewat stdin.
4. Potongan teks ditampilkan saat datang. Tombol kirim menjadi tombol berhenti.
5. Setelah selesai: cek angka, simpan ke berkas lokal, tampilkan keterangan tanggal data.

## 5. Penyimpanan di laptop
| Isi | Lokasi | Siapa yang membuat |
|---|---|---|
| Riwayat dan gambar | `%LOCALAPPDATA%\zystock\chat\riwayat\` dan `gambar\` | App |
| Folder kerja claude (tetap) | `%LOCALAPPDATA%\zystock\chat\kerja\` | App |
| Sesi percakapan | `%USERPROFILE%\.claude\projects\<folder>\<id sesi>.jsonl` | Claude Code |

- Semuanya teks biasa, tidak dienkripsi. Siapa pun yang bisa membuka akun Windows itu bisa membacanya.
- Claude Code menghapus sesinya sendiri setelah 30 hari (`cleanupPeriodDays`). Riwayat di app tetap ada; chat lama dilanjutkan dengan sesi baru (CH6).
- Perkiraan ukuran: 10 tanya jawab sekitar 0,1 sampai 0,2 MB tanpa gambar. Gambar paling besar pengaruhnya.
- Hapus chat menghapus berkas riwayat, gambar, dan sesinya. Salinan yang sudah diproses di server Anthropic mengikuti kebijakan data akunmu dan tidak bisa dihapus dari app.

## 6. Hasil uji di laptop (23 Des 2026, claude 2.1.357)
6 dari 6 lulus: jawaban bertahap, lanjut percakapan, data diperbarui, data tidak ada, lanjut setelah dihentikan, gambar. Teks pertama muncul 7,6 detik di chat baru, sekitar 2 detik di lanjutan, 5,2 detik dengan gambar.

Yang ditemukan dan sudah dimasukkan ke dokumen ini:
- Jawaban memakai markdown sederhana, jadi app harus merendernya (CH10).
- Claude sekali memakai "Anda". Prompt sistem sekarang meminta "kamu". **Versi prompt ini belum diuji ulang di laptop**; ujinya ada di tahap D6.
- Level S/R mentah tidak sesuai fraksi (5.962). Kirim angka yang sama dengan label chart (`bulatkanKeTick`).

Diuji di D0 (`laporan-d0.md`): menghentikan jawaban pertama lalu `--resume` berhasil; `--resume` sesi yang tidak ada keluar dengan kode 1 dan `resume_target_not_found`.

Belum pernah diuji: pesan saat kuota langganan habis, sesi yang dihapus Claude Code setelah 30 hari, dan `--safe-mode` dengan gambar (diuji di D6).

## 7. Keterbatasan
- Cek angka hanya menangkap angka yang tidak ada di data, dan angka yang salah dipasangkan dengan S1 sampai R3, MA20, MA50, atau RSI. Salah tafsir tidak tertangkap.
- Chat memakai kuota langganan yang sama dengan Claude lainnya.
- Memakai langganan pribadi lewat `claude -p` untuk diri sendiri. Jangan membagikan app ini ke orang lain dengan login kamu ([ketentuan](https://code.claude.com/docs/en/legal-and-compliance)).
- Data akhir hari, bersifat edukatif, bukan saran investasi.

## 8. Nanti: VPS 24 jam (belum dikerjakan)
Claude Code butuh RAM minimal 4 GB ([syarat](https://code.claude.com/docs/en/setup)). Oracle Always Free memberi 2 OCPU Arm dan 12 GB RAM, tetapi mesin yang menganggur 7 hari bisa diambil kembali dan stok kadang habis ([dokumen Oracle](https://docs.oracle.com/en-us/iaas/Content/FreeTier/resourceref.htm), dibaca 23 Des 2026). Chat ini tidak membutuhkannya. Gunanya baru ada bila analisa Claude harus jalan saat laptop mati.
