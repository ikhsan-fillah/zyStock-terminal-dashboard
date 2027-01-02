# Prompt CLI: analisa swing otomatis versi B (desktop)

Dibuat 15 Des 2026. Ada dua bagian. Bagian 1 dijalankan di repo **zyStock-machine-learning** (SQL), bagian 2 di repo **zyStock-terminal-dashboard** (app). Jalankan bagian 1 dulu. Tempel satu tahap per sesi, lalu lanjut ke tahap berikutnya setelah hasilnya kamu cek.

## Isi paket (taruh di `docs/2026-12-15/analisa-b/` repo dashboard)
- `rangkuman-analisa-desktop-versi-b-2026-12-15.md`: desain, putusan, dan alur.
- `batasan-logika-analisa-b-2026-12-15.md`: persiapan dan penjaga G1-G19. **Wajib dibaca di setiap tahap.**
- `permintaan-skema-insert-swing-analisa-2026-12-15.md`: SQL yang sudah disetujui dan keadaan database 15 Des.
- `uji-claude-p-desktop-2026-12-15.md`: hasil Uji 1-4b (flag, waktu, token).
- `aset/sistem_swing.txt`, `aset/skema_swing.json`: prompt sistem dan skema versi Uji 4b.
- `contoh/prompt_{BBCA,CBRE,COCO}.txt`: format prompt data per saham (acuan untuk penyusun prompt di app).
- `contoh/hasil-uji/*.json`: 6 hasil nyata Uji 4. Kunci `mentah` berisi stdout asli dari `claude`, `structured_output` berisi hasil analisa.
- `contoh/uji_swing.dart`: skrip uji yang sudah jalan di laptop (acuan argumen dan validasi).

Putusan Ikhsan yang dipakai (15 Des 2026): versi B khusus desktop; app menulis lewat sesi login (09.36); teks pengecualian aturan b (13.39); tolak analisa ulang untuk saham dan tanggal acuan yang sama (14.33); SQL insert (14.35); `rule_version = swing-claude-cli-v1`, batas 5 analisa per hari WIB, batas waktu 3 menit, satu analisa berjalan untuk seluruh app (14.55). Model: Sonnet.

---

## Bagian 1. Repo zyStock-machine-learning

### ML-B1. Terapkan izin insert `swing_analisa`
```
Baca docs/2026-12-15/analisa-b/permintaan-skema-insert-swing-analisa-2026-12-15.md
(salin dari repo dashboard bila belum ada di repo ini).

Tugas: terapkan SQL di bagian "SQL" file itu, sebagai migrasi baru di folder migrasi repo
ini (ikuti pola penamaan yang sudah ada).

Aturan:
1. Sebelum menerapkan, cek ulang keadaan sekarang dengan kueri BACA-SAJA:
   pg_policies dan information_schema.role_table_grants / column_privileges untuk
   public.swing_analisa. Kalau berbeda dari "Keadaan sekarang" di file, BERHENTI dan laporkan.
2. Tampilkan SQL lengkap ke Ikhsan. SQL ini sudah disetujui 15 Des 14.35 WIB. Kalau kamu
   perlu mengubah satu karakter pun, berhenti dan minta persetujuan baru.
3. Jangan mengubah tabel, kolom, data, CHECK, UNIQUE, atau kebijakan lain. Jangan menyentuh
   service_role atau kunci. Tidak ada UPDATE/DELETE untuk authenticated.
4. Verifikasi sesudahnya dengan kueri baca-saja: policy swing_analisa_tambah_sendiri_versi_b
   ada (INSERT, authenticated, with_check sesuai), dan authenticated punya hak INSERT hanya pada
   15 kolom yang tertulis (tidak untuk user_id, id, created_at, hasil).
5. Cek juga (BACA-SAJA, laporkan saja): apakah fungsi evaluasi_swing_status menangani
   menggantikan_id (baris lama berhenti dipantau setelah ada pengganti)? Tulis jawabannya
   beserta potongan kode fungsi yang relevan. Jangan diubah.
6. Commit kecil "ml-b1: izin insert swing_analisa versi B". Jangan push.
```

---

## Bagian 2. Repo zyStock-terminal-dashboard

Aturan umum untuk semua tahap B0-B6 (tempel bersama setiap tahap):
```
Aturan umum fitur analisa B:
- Baca CLAUDE.md dan docs/2026-12-15/analisa-b/batasan-logika-analisa-b-2026-12-15.md dulu.
  Setiap penjaga G1-G19 yang kamu kerjakan diberi komentar "// G<n>" di kode.
- Jangan mengarang nama tabel, kolom, provider, atau kelas. Cek kode yang ada. Kalau tidak ada,
  tandai PERLU DICEK dan tanyakan.
- Jangan mengarang flag claude. Flag yang dipakai hanya yang ada di G8; sebelum dipakai,
  pastikan setiap flag muncul di `claude --help` di laptop ini. Kalau tidak ada, berhenti.
- Tidak ada kunci Anthropic, service_role, atau token di kode/repo. App TIDAK memanggil API
  Anthropic. Yang dijalankan adalah program claude.exe lokal milik Ikhsan.
- Ikuti pola yang ada: repository interface + _contoh + _live, Riverpod 3 Notifier, teks UI
  Bahasa Indonesia, format angka Indonesia, "-" untuk data tidak ada, enum status tunggal.
- Akhir tahap: flutter analyze bersih, flutter test hijau, commit kecil "b<n>: ringkasan".
  Jangan push.
```

### B0. Baca dan laporkan (tanpa mengubah kode)
```
Tujuan: memetakan kode sekarang sebelum menulis apa pun.
1. git status dan git branch. Tentukan cabang yang memuat kode swing terbaru (swing-status,
   jurnal, panel Minta analisa). Usulkan cabang baru fitur/analisa-b-20261215 dari sana.
   Kalau ada perubahan belum dikomit, BERHENTI dan tanyakan Ikhsan.
2. Laporkan file dan kelas yang akan dipakai atau disentuh:
   - panel Minta analisa (tombol "Salin permintaan"), pemeriksaan data sebelum jalan,
   - swing_repository (interface, _contoh, _live) dan cara baca swing_analisa sekarang,
   - perhitungan indikator (MA, MACD, RSI, Stoch RSI, VMA) dan cek kesegaran/tanggal bursa,
   - tick_size.dart (tickSize, kelipatanTick), sumber prob_up/base_rate, broker 7D,
   - cara app menangani penutupan jendela.
3. Jalankan `claude --version` dan `claude --help`. Pastikan semua flag di G8 ada. Catat versi.
4. Bandingkan desain artboard 3d (rangkuman bagian 2 dan 4) dengan kode. Tulis daftar
   perbedaan dan pertanyaan. Jangan menebak.
Keluaran: laporan di docs/2026-12-15/analisa-b/laporan-b0.md, commit "b0: laporan awal".
```

### B1. Aturan, konstanta, dan aset
```
1. CLAUDE.md aturan b: tambahkan teks pengecualian PUTUSAN 15 Des 13.39 WIB, persis seperti di
   rangkuman bagian 3 (jangan diparafrasekan). Catat juga di docs/fase1/keputusan-implementasi.md
   bersama putusan 14.33, 14.35, dan 14.55.
2. Satu file konstanta (mis. lib/core/swing/analisa_b/konstanta_analisa_b.dart):
   rule_version 'swing-claude-cli-v1', batas harian 5, batas waktu 3 menit, model 'sonnet',
   daftar flag G8, zona waktu Asia/Jakarta. Tidak boleh ada angka ini di tempat lain.
3. Salin aset/sistem_swing.txt dan aset/skema_swing.json ke assets/ (daftarkan di pubspec),
   beri nomor versi di nama atau header. Jangan mengubah isinya.
Tes: konstanta dan aset terbaca. Commit "b1: aturan, konstanta, aset analisa B".
```

### B2. Logika murni (tanpa I/O)
```
Buat di lib/core/swing/analisa_b/ (Dart murni, tanpa Flutter):
1. tanggal_acuan.dart (G1, G2): tanggal acuan = tanggal bar terakhir. Keputusan "basi" pakai
   logika kesegaran yang sudah ada (jangan menulis ulang). Bar < 60 = tolak.
2. penyusun_prompt.dart: susun teks prompt dari data, mengikuti format contoh/prompt_*.txt
   (judul, ringkasan teknikal, 15 bar indikator, 120 bar harga, ML, broker). Data tidak ada
   ditulis "-". Gunakan perhitungan indikator yang sudah ada di app.
3. validasi_hasil.dart (G14): semua butir G14, termasuk cek arah dengan aturan MA20 dan zona
   dalam ±15% harga tutup. Kembalikan hasil bertipe (lolos / daftar alasan), bukan exception.
4. baca_keluaran.dart (G13): parse stdout JSON claude -> structured_output / galat. Petakan
   pesan batas kuota/rate limit ke penyebab "langganan". Kalau polanya tidak pasti, catat
   PERLU DICEK dan pakai penyebab umum.
5. penyebab_gagal.dart: enum 7 penyebab sesuai artboard 3d (tidakada, login, kunci,
   langganan, waktu, periksa, basi) beserta teksnya.
Tes:
- 6 file contoh/hasil-uji: baca_keluaran dari kunci `mentah` menghasilkan structured_output
  yang sama dengan kunci `structured_output`, dan validasi_hasil LOLOS (dengan harga tutup
  dari contoh/prompt_*.txt).
- Kasus rusak: tick salah, urutan terbalik, keyakinan 0/6, argumen 1 butir atau tanpa
  teknikal, level_batal >= zona_bawah, bias naik + arah turun, zona 20% dari harga.
- tanggal acuan: Jumat malam, Sabtu, Senin sebelum data masuk, hari libur.
Commit "b2: logika murni analisa B".
```

### B3. Menjalankan claude.exe
```
1. Interface PenjalanClaude (port) + implementasi live dengan Process.start + implementasi
   palsu untuk tes. Provider-nya ikut pola providers.dart.
2. Live (G7-G12): cari claude.exe (pengaturan > %USERPROFILE%\.local\bin\claude.exe >
   where.exe); environment proses anak TANPA ANTHROPIC_API_KEY (includeParentEnvironment:
   false + salinan env yang disaring); workingDirectory = folder khusus app di
   %LOCALAPPDATA% yang dikosongkan tiap jalan, berisi salinan aset; prompt lewat stdin utf8;
   batas waktu dari konstanta; batal = kill; ulang sekali bila structured_output null.
3. Log per jalan (G17) di folder app: argumen, durasi, kode keluar, stdout mentah. Tanpa
   token sesi. Hapus log > 30 hari.
Tes dengan penjalan palsu: sukses, keluar != 0, JSON rusak, structured_output null dua kali,
menggantung sampai batas waktu, batal di tengah. Pastikan ANTHROPIC_API_KEY tidak ikut ke
environment anak (uji fungsi penyaring env).
Commit "b3: penjalan claude lokal".
```

### B4. Repository: cek dan simpan
```
Tambah di swing_repository (interface, _contoh, _live):
1. adaAnalisaB(ticker, tanggalAcuan) -> bool (G3).
2. jumlahAnalisaBHariIni() -> int, hari dihitung di WIB dari created_at (G5).
3. analisaTerakhir(ticker) -> id? untuk menggantikan_id (G15).
4. simpanAnalisaB(...) (G15): insert ke swing_analisa HANYA kolom yang diberi hak (lihat
   SQL); tanggal = tanggal acuan data; tidak mengirim user_id/id/created_at/hasil.
   Petakan PostgrestException 23505 -> "sudah ada", 42501 -> "izin belum terpasang".
Ini satu-satunya penulisan selain watchlist, sesuai pengecualian aturan b. Jangan ada
update/delete/upsert.
Tes: _contoh dan pemetaan galat. Commit "b4: repository analisa B".
```

### B5. ViewModel dan tampilan (artboard 3d)
```
1. Notifier AnalisaB dengan keadaan sealed: siap, konfirmasi, berjalan(tahap, detik),
   selesai(lama, baru), gagal(penyebab, rincian). Kunci global satu analisa (G4) di
   Notifier, bukan hanya di tombol.
2. Urutan: G6 refresh sesi -> G1/G2 -> G3 -> G5 -> susun prompt -> jalankan -> G13 -> G14
   -> cek batal -> refresh sesi -> simpan -> baca ulang daftar dari Supabase (G16).
3. UI sesuai artboard 3d: tombol lavender "Analisa dengan Claude" di samping "Salin
   permintaan" (tetap ada), dialog konfirmasi, 4 tahap berjalan + waktu, perbandingan lama
   vs baru, 7 penyebab gagal, panel "Permintaan hari ini" (n dari 5), status Claude Code di
   footer. Peringatan saat menutup app ketika analisa berjalan.
4. Penahan laptop tidur TIDAK dikerjakan (tidak ada paket baru; analisa < 3 menit).
Tes widget: tiap keadaan dan tiap penyebab gagal tampil; tombol mati saat berjalan dan saat
kuota 5/5. Commit "b5: tampilan analisa B".
```

### B6. Uji nyata dan penutup
```
1. Jalankan app di Windows, satu saham nyata dari awal sampai baris muncul di tab Analisa.
   Catat waktu, rule_version, tanggal, menggantikan_id. Coba lagi saham yang sama: harus
   ditolak di G3 sebelum claude dipanggil.
2. Perbarui docs/fase1/checklist-akhir.md (atau checklist yang berlaku) dengan status jujur:
   mana yang sudah dicek Ikhsan dan mana yang belum.
3. flutter analyze, flutter test, commit "b6: uji nyata analisa B". Jangan push; tanya
   Ikhsan soal push dan PR draft.
```
