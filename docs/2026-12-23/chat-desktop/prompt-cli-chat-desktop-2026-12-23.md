# Prompt CLI: chat Claude di app desktop

Dibuat 23 Des 2026. Dijalankan dengan Claude Code di laptop, di repo **zyStock-terminal-dashboard**. Tempel **satu tahap per sesi**, cek hasilnya, baru lanjut.

## Sebelum mulai
1. Paket ini sudah ada di `docs/2026-12-23/chat-desktop/` di repo laptop (ditaruh 23 Des 2026).
2. U1 (teks aturan c) dan U2 (dua paket baru) sudah disetujui Ikhsan 23 Des 2026 15.33 WIB. U3 dan U4 masih USULAN; pakai apa adanya dan tulis "USULAN" di komentar kode.

## Isi paket
- `rangkuman-chat-desktop-2026-12-23.md`: putusan, usulan, alur, penyimpanan, hasil uji.
- `batasan-logika-chat-2026-12-23.md`: CH1 sampai CH18. **Wajib dibaca di setiap tahap.**
- `aset/sistem_chat.v1.txt`: prompt sistem.
- `contoh/uji_chat.dart`: skrip yang lulus 6 dari 6 di laptop (acuan argumen, bentuk stdin, cara membaca stream).
- `contoh/data_BBCA.txt`: format teks data yang dikirim.
- `contoh/cek_angka.dart`, `contoh/cek_angka_uji.dart`: aturan cek angka dan 9 kasus ujinya.

## Aturan umum (tempel bersama setiap tahap)
```
Aturan umum fitur chat:
- Baca CLAUDE.md dan docs/2026-12-23/chat-desktop/batasan-logika-chat-2026-12-23.md dulu.
  Beri komentar "// CH<n>" di kode yang mengerjakan batasan itu. Nilai bertanda (U) diberi
  komentar USULAN.
- Jangan mengarang nama tabel, kolom, provider, kelas, atau flag claude. Cek kode yang ada.
  Kalau berbeda dari dokumen, BERHENTI dan laporkan.
- Chat tidak menulis ke Supabase dan tidak memanggil API Anthropic. Tidak ada kunci atau
  token di kode.
- Jangan mengubah perilaku analisa B: argumen, folder kerja, prompt, dan rule_version-nya tetap.
- lib/core tetap Dart murni. Warna hanya di zy_colors.dart. Tidak ada print atau debugPrint.
- Teks antarmuka Bahasa Indonesia, format angka Indonesia, "-" untuk data tidak ada.
- Akhir tahap: flutter analyze bersih, flutter test hijau (bandingkan dengan hasil sebelum
  mulai bila ada tes yang memang sudah gagal), satu commit "d<n>: ringkasan". git add dengan nama
  berkas, jangan "git add ." atau "-A". Jangan push.
- Tutup dengan laporan pendek: yang selesai, yang tidak dikerjakan, yang PERLU DICEK.
```

---

## D0. Baca, periksa, laporkan (tanpa kode app)
```
1. git status, git branch, git fetch. Bila ada berkas TERLACAK yang berubah dan belum dikomit,
   BERHENTI dan tanya. Berkas tak terlacak milik pekerjaan lain (mis. .claude/, docs/2026-12-16,
   docs/2026-12-22, flutter_01.png) wajar: jangan dihapus, dipindah, atau ikut dikomit.
   Buat cabang fitur/chat-claude-20261223 dari origin/main terbaru, lalu komit hanya folder
   docs/2026-12-23/chat-desktop/ dengan pesan "d0: paket dokumen chat".
2. Jalankan flutter analyze dan flutter test. Catat hasilnya sebagai pembanding.
3. Pastikan kode ini masih ada dan sesuai: PenjalanClaudeLive, saringLingkunganClaude,
   cariClaudeExe, statusClaudeCodeProvider, dialog_path_claude, peringatanEnvTerlarangProvider,
   susunPromptB, hitungIndikatorAnalisaB, hitungSupportResist, bulatkanKeTick, IsiChart,
   SceneChart, ShellPage, ZyPanel(aksi), sahamTerpilihProvider, PenjagaKeluarAnalisaB.
4. claude --version dan claude --help. Pastikan flag di CH1 ada. --system-prompt-file mungkin
   tidak tercantum di --help; uji langsung di langkah 5.
5. Tiga uji kecil di folder sementara, memakai contoh/uji_chat.dart sebagai dasar:
   a. Hentikan jawaban PERTAMA sebuah sesi baru, lalu --resume id itu. Berhasil atau tidak?
   b. --resume dengan UUID acak yang tidak pernah ada. Catat kode keluar, stderr, dan baris
      result persis. Ini pola untuk CH6.
   c. Di folder mana <id sesi>.jsonl muncul? Adakah berkas atau folder lain bernama id itu?
      Ini dasar CH14. Hanya melihat, jangan menghapus sesi lain.
6. Tulis docs/2026-12-23/chat-desktop/laporan-d0.md: hasil 1-5, daftar berkas yang akan dibuat
   atau disentuh, dan perbedaan dari dokumen. Commit "d0: laporan awal chat". BERHENTI.
```

## D1. Inti murni Dart
```
Buat lib/core/chat/ (tanpa Flutter, Riverpod, dart:io):
- konstanta_chat.dart: argumenClaudeChat(...) (CH1), nama folder, batas waktu, ukuran, batas teks.
- model_chat.dart: Chat, PesanChat (pengguna, claude, pemisah data, gagal), status pesan
  (berjalan, selesai, dihentikan, gagal), toJson/fromJson berversi (CH13).
- pembaca_stream.dart: baris stdout -> kejadian sealed (mulai, potongan teks, selesai, gagal)
  (CH7), termasuk pola "sesi tidak ada" dari laporan-d0.
- penyusun_data_chat.dart: teks data saham dan IHSG (CH8). Pakai ulang fungsi publik analisa B
  yang sudah ada. Bila yang dibutuhkan privat, pindahkan ke fungsi bersama TANPA mengubah
  keluaran susunPromptB (tes lama harus tetap lulus tanpa diubah).
- perubahan_data.dart: sidik data dan keputusan kirim ulang (CH8a, CH8b).
- cek_angka.dart (CH9) dari contoh/cek_angka.dart.
- format_jawaban.dart: pengurai paragraf, tebal, daftar (CH10).
- lanjut_sesi.dart: keputusan sesi baru, resume, atau pulih (CH6).
- penjalan_chat.dart: port abstrak, mengembalikan Stream kejadian, dengan TokenBatalClaude.
Ubah CLAUDE.md aturan c: tambahkan teks pengecualian di rangkuman bagian 3, apa adanya, dengan
tanggal persetujuan Ikhsan (23 Des 2026 15.33 WIB).
Tes: setiap berkas; 9 kasus cek angka; format data dibandingkan dengan contoh/data_BBCA.txt;
stream dengan baris rusak, huruf UTF-8 terpotong, dan tanpa baris result; penanda ** yang belum
lengkap; CH6 semua cabang.
```

## D2. Proses dan penyimpanan
```
Buat lib/data/chat/:
- penjalan_chat_live.dart: Process.start, stdin satu baris JSON (bentuknya di
  contoh/uji_chat.dart), stdout dibaca bertahap, batas waktu, berhenti, satu proses (CH1-CH5,
  CH7). Pencarian claude.exe dan pembunuhan pohon proses dipakai bersama dengan analisa B.
- penjalan_chat_contoh.dart: jawaban contoh bertahap untuk mode sample.
- riwayat_chat.dart (interface), riwayat_chat_berkas.dart, riwayat_chat_memori.dart (CH13-CH15).
- providers_chat.dart.
Daftarkan aset assets/chat/sistem_chat.v1.txt di pubspec.
Tes memakai program claude palsu seperti test/data/analisa_b/claude_palsu.dart: jawaban
bertahap, berhenti, waktu habis, sesi tidak ada lalu pulih satu kali, exit bukan 0, variabel
terlarang tidak diteruskan. Tes hapus di folder sementara: sesi milik chat lain TETAP ada, id
yang bukan UUID ditolak, berkas riwayat rusak dilewati.
Tes kebijakan baru: lib/core/chat, lib/data/chat, dan lib/features/chat tidak memuat .from(,
.rpc(, functions.invoke, atau impor supabase.
```

## D3. Konteks: data dan level chart
```
- lib/features/chat/konteks_chat.dart: merangkai data saham terpilih dari provider dan
  repositori yang sudah ada menjadi masukan penyusun_data_chat. Satu sumber gagal ditulis "-"
  dan statusnya tampil; tidak menggagalkan chat.
- Level yang tampil: IsiChart menyimpan zoom di State, jadi belum bisa dibaca dari luar. Buat
  levelTampilProvider yang diisi IsiChart setelah frame selesai (kode, jumlah bar, tanggal
  akhir jendela, HasilSr dari scene). Jangan menghitung S/R dua kali dengan aturan berbeda.
  Hanya mengirim bila nilainya berubah, supaya hover dan zoom tetap ringan. S/R dimatikan di
  chart: tetap hitung dari jendela yang sama, dan tulis "S/R sedang disembunyikan".
- chat_notifier.dart (Riverpod 3): kirim, berhenti, chat baru, buka riwayat, hapus, hapus
  semua, kirim ulang, pindah saham. Pindah saham saat menjawab: jawaban tetap masuk ke chat
  asalnya.
Tes: pindah saham saat menjawab; berhenti lalu lanjut; data berubah di tengah chat; zoom
mengubah S1 dan S1 yang dikirim sama dengan label chart; IHSG; sumber broker gagal.
```

## D4. Tombol dan kotak chat
```
Acuan: artboard 8, 8b, 8c di kanvas desktop. Bila kanvas tidak bisa dibuka, pakai CH17 dan
CH18 dan minta Ikhsan tangkapan layarnya.
- lib/features/chat/tampilan/: tombol_chat, kotak_chat (animasi), kepala, baris data (buka
  tutup), daftar pesan, kolom tulis, riwayat, konfirmasi hapus.
- Pasang di ShellPage sebagai Stack di luar gulir horizontal, di dalam ZyZoom.
- Isi kotak dirender pada ukuran akhirnya dan dipotong selama animasi, supaya teks tidak
  melipat ulang tiap frame. Status chat hidup di provider, jadi menutup kotak tidak
  menghilangkannya.
- Daftar pesan mengikuti teks baru hanya bila pengguna sedang di bagian bawah.
- Semua keadaan 8b: baru, menjawab, selesai, riwayat, gagal, dimatikan; lima status data
  (aturan e). "Buka pengaturan" membuka dialog_path_claude.
- PenjagaKeluar: hentikan chat saat app benar-benar keluar (CH5).
Tes widget: buka tutup dengan klik dan Esc; geser dan klik dibedakan; posisi tersimpan; jendela
1280 x 720 dan zoom terbesar tanpa overflow; "/" di kolom chat; tanpa animasi; konfirmasi hapus
(Batal tidak menghapus). Golden untuk 6 keadaan. Jangan memperbarui golden halaman lain tanpa
melihat bedanya dan melaporkannya.
```

## D5. Gambar dan tombol Tanya
```
Bagian gambar (U2 disetujui 23 Des 2026): tambah pasteboard ^0.6.2 dan file_selector ^1.1.0.
Cek flutter build windows lebih dulu; bila gagal, BERHENTI dan laporkan. Pastikan build APK HP
tidak terganggu, dan tidak ada impor paket ini di kode HP.
- Ctrl+V: baca gambar dulu; bila tidak ada, tempel teks seperti biasa. Kerjakan CH12.
- Jawaban dari gambar: tag DARI GAMBAR dan "Tidak dicek dengan data app".
Bagian Tanya: tombol "Tanya" di ZyPanel(aksi) untuk Teknikal, Broker summary, dan skor ML di
Detail, serta Status data di IHSG. Aksi yang sudah ada di kepala panel tetap ada. Membuka kotak
dengan chip nama panel dan 3 saran pertanyaan. Pesan ditambah "Pertanyaan tentang panel: <nama>".
Tes: tempel teks, tempel gambar, gambar terlalu besar, berkas bukan gambar, lepas gambar,
sertakan data, lepas chip panel, kepala panel sempit tidak overflow.
```

## D6. Uji sungguhan dan laporan
```
1. flutter analyze, flutter test, flutter build windows. Jalankan .exe dengan data live.
2. Bersama Ikhsan, catat lulus atau gagal beserta buktinya:
   a. Pertanyaan "Mending tunggu di support 1 atau gimana?". S1 sama dengan label chart.
   b. Lanjut bertanya; tutup dan buka app; lanjut lagi dari Riwayat.
   c. Berhenti di jawaban pertama, lalu tanya lagi.
   d. Zoom chart sampai S1 berubah, lalu tanya lagi.
   e. Tempel gambar chart saham yang tidak ada di app.
   f. Jawaban memakai "kamu", tebal dan daftar tampil benar.
   g. Hapus satu chat, lalu cek berkas riwayat dan <id sesi>.jsonl-nya hilang, sedangkan sesi
      Claude Code lain tetap ada.
   h. Tutup app saat menjawab; tidak ada claude.exe dari chat yang tertinggal.
   i. Analisa swing B masih berjalan normal, juga saat chat sedang menjawab.
   j. Tempel gambar di chat (argumen memakai --safe-mode): gambar terbaca, dan CLAUDE.md
      serta teks hook tidak ada di berkas sesinya.
3. Tulis docs/2026-12-23/chat-desktop/hasil-uji.md. Yang belum bisa diuji ditulis BELUM DIUJI.
4. Commit "d6: hasil uji chat". Tanya Ikhsan sebelum push dan PR draft.
```
