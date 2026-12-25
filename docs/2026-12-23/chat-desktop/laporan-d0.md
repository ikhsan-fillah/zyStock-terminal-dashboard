# Laporan D0: chat Claude di app desktop

23 Des 2026. Tahap D0 saja. Tidak ada kode app yang dibuat atau diubah.

## Yang perlu diputuskan sebelum D1

**1. Proses chat membawa lebih dari yang diizinkan dokumen.** Dengan argumen CH1, `claude -p` memuat pengaturan pengguna di laptop. Di transkrip uji ada:
- `%USERPROFILE%\.claude\CLAUDE.md` dan `RTK.md`,
- dua teks hook `SessionStart` (plugin superpowers dan ml-pipeline),
- daftar skill dan plugin,
- email akun (`userEmail`), ditambahkan sendiri oleh Claude Code.

Ini berbenturan dengan teks aturan c ("yang boleh dikirim hanya pesan pengguna, gambar, dan data saham atau panel") dan CH8 ("tidak pernah dikirim: email"). Isi hook juga bisa memengaruhi gaya jawaban.

Sudah diuji sebagai tambahan (di luar langkah 5): argumen CH1 ditambah `--safe-mode`.

| | CH1 apa adanya | CH1 + `--safe-mode` |
|---|---|---|
| `CLAUDE.md`, `RTK.md`, teks hook | ikut | tidak ikut |
| Email akun | ikut | **tetap ikut** |
| Alat dan server MCP | kosong | kosong |
| Login langganan (`apiKeySource: none`) | ya | ya |
| `--resume` | berhasil | berhasil |
| Token konteks (data BBCA) | 14.593 | 12.255 |

Usul: tambahkan `--safe-mode` ke CH1. Email tetap ikut; saya tidak menemukan flag di `--help` yang membuangnya (`--bare` memutus login langganan). Email itu dikirim ke akun Anthropic yang sama, tetapi aturan c dan CH8 perlu menyebutnya.

Analisa B memakai argumen tanpa `--safe-mode`, jadi kemungkinan memuat hal yang sama. **Belum diuji**, dan tidak saya sentuh (aturan umum).

**2. Saham mana di tab IHSG?** `sahamTerpilihProvider` awalnya `^JKSE`, tetapi setelah memilih BBCA di Detail nilainya tetap BBCA walau tab IHSG menampilkan chart IHSG (`panel_chart` memakai `kodeTetap`). Apakah chat di tab IHSG membahas IHSG, atau saham terpilih?

**3. Level S/R: berapa banyak?** Chart Detail menggambar sampai **5** level per sisi (`maksLevelSrChart = 5`). Contoh `data_BBCA.txt` hanya 3. CH8 berkata "level yang tampil di chart", jadi saya akan mengirim sampai 5 kecuali kamu bilang lain.

## 1. Git

- Sebelum mulai: cabang `fitur/fundamental-yahoo-20261222`, tidak ada berkas terlacak yang berubah, `HEAD` sama dengan `origin/main` (69f14a9).
- Cabang baru `fitur/chat-claude-20261223` dari `origin/main`.
- Komit `a09d46d` "d0: paket dokumen chat" (8 berkas). Berkas tak terlacak lain tidak disentuh. Tidak di-push.

## 2. Pembanding analyze dan tes

Dijalankan di cabang baru, sebelum ada kode chat.

| Perintah | Hasil |
|---|---|
| `flutter analyze` | bersih ("No issues found!"), kode 0 |
| `flutter test` | **3.433 lulus**, 0 gagal, kode 0, sekitar 7 menit |

Tidak ada tes yang sudah gagal sebelum mulai. Keduanya tidak mengubah berkas terlacak.

## 3. Kode yang disebut dokumen

Semua ada. Catatan yang berpengaruh ke D1 sampai D4:

| Nama | Letak | Catatan |
|---|---|---|
| `PenjalanClaudeLive` | `lib/data/analisa_b/penjalan_claude_live.dart` | Pembunuh pohon proses `_bunuhPohon` privat. stdin teks biasa, stdout dibaca sampai selesai (bukan bertahap). Folder kerja dikosongkan tiap jalan. Lognya (`PenulisLogAnalisaB`) mencatat keluaran, jadi **jangan dipakai** chat (CH16). |
| `saringLingkunganClaude` | `lib/core/swing/analisa_b/lingkungan_claude.dart` | Hanya membuang `ANTHROPIC_*`. |
| `cariClaudeExe` | `lib/data/analisa_b/cari_claude.dart` | Publik, bisa dipakai langsung. |
| `statusClaudeCodeProvider`, `dialog_path_claude` | `lib/features/swing/analisa_b/` | Ada. |
| `peringatanEnvTerlarangProvider` | `lib/data/analisa_b/providers_penjalan_claude.dart` | Ada. |
| `susunPromptB` | `lib/core/swing/analisa_b/penyusun_prompt.dart` | Lihat di bawah. |
| `hitungIndikatorAnalisaB` | `indikator_analisa_b.dart` | Publik; `deret` memuat semua bar, jadi 60 bar tinggal dipotong. |
| `hitungSupportResist` | `lib/core/indikator/sr_fibo.dart` | Ada. |
| `bulatkanKeTick` | `lib/core/idx/tick_size.dart` | Sama dengan label sumbu (`teksSumbuHarga`); IHSG 2 desimal. |
| `IsiChart` | `lib/features/utama/chart/chart_harga.dart` | Zoom di State (`_rentangPenuh`), hilang saat ganti saham (`ValueKey(kode)`). Kode saham ada di `data.kode`. Tes tidak membuat `IsiChart` langsung, jadi aman dijadikan widget Consumer. |
| `SceneChart` | `scene_chart.dart` | `scene.sr` dari jendela terlihat. S/R hanya di chart Detail; chart IHSG tanpa S/R. |
| `ShellPage` | `lib/features/shell/shell_page.dart` | `StatefulWidget`. Gulir horizontal di bawah 1.080 px. "/" sudah dilewati bila fokus di kolom teks. `ZyZoom` membungkus seluruh app (`app.dart`). |
| `ZyPanel(aksi)` | `lib/ui/komponen/zy_panel.dart` | Ada. |
| `sahamTerpilihProvider` | `lib/bersama/saham_terpilih.dart` | Lihat keputusan 2. |
| `PenjagaKeluarAnalisaB` | `lib/features/swing/analisa_b/` | Memakai `onExitRequested`. Chat harus berhenti **setelah** keluar dipastikan, kalau tidak "Batal" di dialog analisa B tetap mematikan jawaban chat. |

Penyusun data (D1):
- Blok ringkasan, tabel indikator, ML, broker, dan pembantu formatnya (`_d2`, `_tulisMl`, `_tulisBroker`, dst.) privat di `penyusun_prompt.dart`. Perlu dipindah ke berkas bersama tanpa mengubah keluaran `susunPromptB`.
- Tabel indikator analisa B 15 bar (`jumlahBarIndikatorPrompt`), chat butuh 60.
- Harga ditulis `formatInt`. Untuk IHSG desimalnya akan hilang, jadi fungsi bersama perlu parameter desimal.
- `agregasiBrokerB` hanya menjumlah per kelompok. "10 broker teratas tiap sisi" diambil dari `BrokerRingkasan.beli`/`.jual` (`BrokerRow`). Formatnya tidak ada di `data_BBCA.txt`.
- Jumlah naik, turun, tetap: `hitungArahSaham` atas `barisPemindaiProvider` (`total` = saham dipantau).

## 4. claude

`claude` 2.1.357 di `%USERPROFILE%\.local\bin\claude.exe`.
- Semua flag CH1 tercantum di `--help`, kecuali `--system-prompt-file`. Diuji langsung: **berfungsi** (prompt sistem chat tercatat di transkrip).
- `--system-prompt-snapshot` bawaannya `on`: prompt sistem direkam di permintaan pertama dan dipakai lagi saat `--resume`. Jadi mengganti `sistem_chat` tidak mengubah chat lama.

## 5. Uji kecil

Folder sementara, argumen persis CH1, variabel `ANTHROPIC_*` dan `CLAUDE*` dibuang.

### a. Hentikan jawaban pertama, lalu `--resume`

| Kasus | Saat dihentikan | `--resume` sesudahnya |
|---|---|---|
| Setelah 3 potongan teks | kode 1, tanpa baris `result` | **berhasil**, ingat kode uji |
| Setelah baris `init`, sebelum teks | kode 1, tanpa baris `result` | **berhasil**, ingat kode uji |

Memakai ulang UUID itu dengan `--session-id` gagal: `Error: Session ID <id> is already in use.` (kode 1). Jadi CH6 benar: percobaan sebagai sesi baru wajib UUID baru.

Akibat untuk D1/D2: percobaan yang dihentikan meninggalkan `<id>.jsonl`. **Setiap UUID harus dicatat di riwayat sebelum proses dijalankan** (CH14), kalau tidak berkasnya tidak pernah ikut terhapus.

### b. `--resume` UUID yang tidak pernah ada (pola CH6)

Kode keluar **1**. stderr:
```
No conversation found with session ID: 7b4a5b76-4f80-4c61-9e5c-33f123583705
```
Satu-satunya baris stdout:
```json
{"type":"result","subtype":"error_during_execution","duration_ms":0,"duration_api_ms":0,"is_error":true,"num_turns":0,"stop_reason":null,"session_id":"7b4a5b76-4f80-4c61-9e5c-33f123583705","total_cost_usd":0,"usage":{"output_tokens_details":{"thinking_tokens":0},"input_tokens":0,"cache_creation_input_tokens":0,"cache_read_input_tokens":0,"output_tokens":0,"server_tool_use":{"web_search_requests":0,"web_fetch_requests":0},"service_tier":"standard","cache_creation":{"ephemeral_1h_input_tokens":0,"ephemeral_5m_input_tokens":0},"inference_geo":"","iterations":[],"speed":"standard","fallback_credit":null},"modelUsage":{},"permission_denials":[],"uuid":"a7dcbc1a-0377-474f-aeeb-e534f0e5e8e5","errors":["No conversation found with session ID: 7b4a5b76-4f80-4c61-9e5c-33f123583705"],"startup_failure_reason":"resume_target_not_found","result_index":0}
```
Penanda yang diusulkan: `startup_failure_reason == "resume_target_not_found"`, cadangan teks `No conversation found with session ID` di `errors` atau stderr. Tidak memakai kuota.

### c. Letak berkas sesi

`%USERPROFILE%\.claude\projects\<folder kerja, pemisah jadi "-">\<id>.jsonl`

Yang lain bernama id itu, semuanya folder tanpa berkas:
- `%USERPROFILE%\.claude\file-history\<id>\`
- `%USERPROFILE%\.claude\session-env\<id>\`
- `%LOCALAPPDATA%\Temp\claude\<hash>\<id>\` (berisi subfolder `started`)

Menurut CH14 yang dihapus hanya `<id>.jsonl`; folder kosong itu dibiarkan. `history.jsonl` tidak memuat id uji. Satu tanya jawab dengan data BBCA menghasilkan `.jsonl` sekitar 86 KB, jadi perkiraan "10 tanya jawab 0,1 sampai 0,2 MB" di rangkuman mungkin terlalu kecil.

Sesi uji saya **tidak dihapus**: folder proyek berakhiran `scratchpad-d0-kerja`.

## 6. Berkas yang akan dibuat atau disentuh

| Tahap | Baru | Diubah |
|---|---|---|
| D1 | `lib/core/chat/`: `konstanta_chat`, `model_chat`, `pembaca_stream`, `penyusun_data_chat`, `perubahan_data`, `cek_angka`, `format_jawaban`, `lanjut_sesi`, `penjalan_chat`; satu berkas blok data bersama di `lib/core/`; `test/core/chat/` | `penyusun_prompt.dart`, `CLAUDE.md` |
| D2 | `lib/data/chat/`: `penjalan_chat_live`, `penjalan_chat_contoh`, `riwayat_chat`, `riwayat_chat_berkas`, `riwayat_chat_memori`, `providers_chat`; `assets/chat/sistem_chat.v1.txt`; pembunuh proses bersama; `test/data/chat/`; tes kebijakan chat | `pubspec.yaml`, `penjalan_claude_live.dart` |
| D3 | `lib/features/chat/`: `konteks_chat`, `level_tampil`, `chat_notifier` | `chart_harga.dart` |
| D4 | `lib/features/chat/tampilan/`, golden | `shell_page.dart`, `zy_colors.dart`, `penjaga_keluar_analisa_b.dart` |
| D5 | lampiran gambar di `lib/data/chat/` | `pubspec.yaml` dan `pubspec.lock`, berkas plugin Windows yang dibuat otomatis, panel Teknikal, Broker summary, skor ML, Status data |
| D6 | `hasil-uji.md` | - |

## 7. Beda dari dokumen

1. Pengaturan pengguna dan email ikut ke proses chat (keputusan 1).
2. `data_BBCA.txt` menulis R1 5.962, R2 6.142, R3 6.212 (belum dibulatkan), berlawanan dengan CH8. `cek_angka_uji.dart` sudah memakai 5.950, 6.150, 6.200. Tes format D1 akan beda di baris level; saya ikuti CH8.
3. Contoh itu juga tidak memuat "10 broker teratas tiap sisi" yang diminta CH8.
4. Jumlah level: chart 5, contoh 3 (keputusan 3).
5. CH6 tidak salah, tetapi `--resume` setelah dihentikan ternyata bisa. CH6 tetap diikuti apa adanya.

## Belum diuji dan PERLU DICEK

- Dihentikan sebelum baris `init` muncul (kurang dari sekitar 1 detik).
- Pesan saat kuota langganan habis.
- Sesi yang dihapus Claude Code setelah 30 hari (diwakili UUID acak di uji b).
- `--safe-mode` dengan lampiran gambar.
- `flutter build windows` dengan `pasteboard` dan `file_selector` (D5).

## Catatan alat

`rtk bulk-read` gagal (404: model `gemini-2.5-flash` tidak tersedia lagi), padahal hook `Read` mewajibkannya untuk berkas besar. Berkas dibaca per potongan.
