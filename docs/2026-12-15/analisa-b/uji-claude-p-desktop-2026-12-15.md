# Uji versi B di laptop: `claude -p` dipanggil dari Dart, 15 Desember 2026

Tujuan: membuktikan langkah 4 (app menjalankan Claude Code dan menerima JSON) sebelum ada kode di app. Uji ini TIDAK menulis ke Supabase dan tidak mengubah repo.

Asumsi: Windows, PowerShell, Dart 3.x (ikut Flutter), Claude Code v2.1.259 atau lebih baru (flag `--permission-prompts` butuh versi ini, menurut dokumen headless). Sumber flag: https://code.claude.com/docs/en/headless

Kerjakan di folder kosong, misalnya `D:\uji-claude`, supaya Claude tidak membaca file proyek.

## Uji 1: Claude Code siap (2 menit)

```powershell
claude --version
where.exe claude
$env:ANTHROPIC_API_KEY
[Environment]::GetEnvironmentVariable('ANTHROPIC_API_KEY','User')
[Environment]::GetEnvironmentVariable('ANTHROPIC_API_KEY','Machine')
```

Lulus bila: versi muncul, `where.exe` memberi lokasi (catat apakah berakhiran `.exe` atau `.cmd`), dan ketiga baris kunci API kosong. Bila ada kunci API yang terisi, Claude Code memakai kunci itu dan menagih API (bantuan Pro/Max di support.claude.com).

Cek juga cara login: buka `claude` biasa, lalu ketik `/status` (PERLU DICEK, nama perintah dari ingatan) dan pastikan yang terpakai akun langganan, bukan kunci API.

## Uji 2: mode non-interaktif dengan JSON (1 menit)

```powershell
claude -p "Jawab satu kata: halo" --output-format json
```

Lulus bila: keluar satu objek JSON yang punya field `result`. Jangan pakai `--bare`, karena mode itu tidak memakai login langganan.

## Uji 3: dipanggil dari Dart dengan format tetap

Buat `uji_claude.dart` di folder uji. Nama field di skema ini CONTOH, bukan nama kolom asli `swing_analisa` (nama asli harus diambil dari docs/kontrak-data.md saat implementasi).

```dart
// uji_claude.dart
// Jalankan: dart run uji_claude.dart "C:\lokasi\dari\where\claude.exe"
import 'dart:convert';
import 'dart:io';

Future<void> main(List<String> args) async {
  if ((Platform.environment['ANTHROPIC_API_KEY'] ?? '').isNotEmpty) {
    stderr.writeln('Berhenti: ANTHROPIC_API_KEY terisi, akan ditagih API.');
    exit(2);
  }
  final exe = args.isNotEmpty ? args[0] : 'claude';
  final skema = jsonEncode({
    'type': 'object',
    'properties': {
      'arah': {'type': 'string', 'enum': ['naik', 'sideways', 'turun']},
      'zona_bawah': {'type': 'number'},
      'zona_atas': {'type': 'number'},
      'stop_loss': {'type': 'number'},
      'tp1': {'type': 'number'},
      'tp2': {'type': 'number'},
      'keyakinan': {'type': 'integer', 'minimum': 1, 'maximum': 5},
    },
    'required': ['arah', 'zona_bawah', 'zona_atas', 'stop_loss', 'tp1', 'tp2', 'keyakinan'],
  });
  final prompt = await File('prompt_uji.txt').readAsString();

  final jam = Stopwatch()..start();
  final p = await Process.start(exe, [
    '-p',
    '--output-format', 'json',
    '--json-schema', skema,
    '--permission-prompts', 'none',
  ]);
  // Prompt dikirim lewat stdin, bukan argumen: data 120 bar terlalu panjang
  // untuk baris perintah Windows.
  p.stdin.write(prompt);
  await p.stdin.close();

  final keluar = p.stdout.transform(utf8.decoder).join();
  final galat = p.stderr.transform(utf8.decoder).join();
  final kode = await p.exitCode.timeout(const Duration(minutes: 6), onTimeout: () {
    p.kill();
    return -1;
  });
  jam.stop();

  stdout.writeln('Kode keluar: $kode, durasi: ${jam.elapsed}');
  if (kode != 0) {
    stdout.writeln('Galat: ${await galat}');
    stdout.writeln('Keluaran: ${await keluar}');
    return;
  }
  final j = jsonDecode(await keluar) as Map<String, dynamic>;
  stdout.writeln('structured_output: ${j['structured_output'] ?? '- (tidak ada)'}');
  stdout.writeln('total_cost_usd (perkiraan sisi klien): ${j['total_cost_usd'] ?? '-'}');
}
```

Isi `prompt_uji.txt` dulu dengan teks pendek, misalnya: "Data contoh: harga terakhir 6.100, support 6.000, resistance 6.400. Buat rencana swing." Lalu jalankan dengan lokasi dari Uji 1.

Lulus bila: kode keluar 0 dan `structured_output` berisi semua field. Catatan:
- Bila `where.exe` memberi `.cmd`, `Process.start` tanpa shell kemungkinan gagal menemukannya, dan lewat shell (`runInShell: true`) tanda kutip di JSON skema bisa rusak. PERLU DICEK; catat mana yang terjadi.
- Kalau dihentikan karena batas waktu, `p.kill()` di Windows langsung mematikan proses. Apakah SIGINT (menghentikan dengan rapi) bisa dikirim di Windows: PERLU DICEK.

## Uji 4: analisa sungguhan tanpa menyimpan (3 saham)

1. Isi `prompt_uji.txt` dengan prosedur analisa swing yang sekarang dipakai, ditambah data nyata satu saham: 120 bar terakhir dari `price_history` (ekspor baca-saja dari dashboard Supabase), skor ML, dan broker 7D bila ada.
2. Jalankan untuk 3 saham (mis. BBCA, CBRE, COCO). Simpan keluaran tiap saham ke file.
3. Periksa sendiri: harga mengikuti tick IDX, SL < zona bawah <= zona atas < TP1 < TP2, keyakinan 1 sampai 5.

Kriteria lulus (USULAN):
- 3 dari 3 selesai dengan `structured_output` lengkap.
- Semua di bawah 6 menit (catat durasinya; angka ini menggantikan dugaan "2 sampai 5 menit" di desain).
- Semua lolos pemeriksaan di langkah 3.
- Tidak ada tagihan API (Uji 1 bersih, dan pemakaian di Claude Console tidak bertambah bila Ikhsan punya akun Console).
- Catat apakah muncul peringatan batas pemakaian langganan.

## Yang tidak diuji di sini

- Penyimpanan ke `swing_analisa` (menunggu persetujuan teks pengecualian aturan b dan kebijakan RLS lewat thread ML).
- Menahan laptop agar tidak tidur selama analisa.
- Tampilan di app.

Analisa yang dihasilkan bersifat edukatif, bukan saran investasi.

## Hasil (diisi 15 Des 2026)

- Uji 1 LULUS (11.12 WIB): Claude Code 2.1.347, lokasi `C:\Users\ichsa\.local\bin\claude.exe` (bukan .cmd), ANTHROPIC_API_KEY kosong di proses, User, dan Machine.
- Uji 2 LULUS (11.13 WIB): `result` = "Halo", 1,3 detik, `is_error` false, model bawaan `claude-sonnet-5-5`.
  - Ada `credential_expires_at`, yang menandakan login token (langganan), bukan kunci API. Ini dugaan dari bentuk keluaran, belum dikonfirmasi lewat `/status`.
  - `total_cost_usd` 0,15 adalah perkiraan sisi klien dengan harga daftar (`costBasis: list`), bukan tagihan.
  - Temuan: prompt satu kata memakai ±55 ribu token konteks (37.555 cache creation + 17.442 cache read). Itu bawaan Claude Code (prompt sistem, alat, dan CLAUDE.md/memori pengguna bila ada). Dijalankan dari `C:\Users\ichsa`. Setiap analisa otomatis membawa beban ini dan menghabiskan kuota langganan. Perlu dicoba: jalankan dari folder kosong, dan `--system-prompt` (mengganti prompt bawaan, ada di dokumen headless) untuk melihat apakah token turun.
  - Perlu putusan: model analisa. Bawaan Sonnet 5.5; bila analisa manual selama ini memakai Opus, tambahkan `--model` (nama flag PERLU DICEK di CLI reference).
- Uji 3 LULUS (11.19 WIB): `dart run` dari D:\uji-claude dengan claude.exe langsung (tanpa shell). Kode keluar 0, 15,9 detik, `structured_output` lengkap 7 field: sideways, zona 6.000–6.100, SL 5.900, TP1 6.375, TP2 6.600, keyakinan 2. Diperiksa: semua kelipatan tick 25, urutan SL < zona < TP1 < TP2 benar. Skema JSON lewat argumen dan prompt lewat stdin berjalan di Windows. Belum diuji: penghentian karena batas waktu.

## Uji 4: paket siap pakai (disusun 15 Des 2026 11.55 WIB)

Paket: `uji4-paket.zip` (isi juga ada di folder `uji4/`). Data diambil dengan kueri baca-saja atas izin Ikhsan 15 Des 11.49 WIB: 200 bar `price_history` per saham (120 bar terakhir masuk prompt), `ml_prediction` 14 Des (model ml-logit-ta-tb10-2026-11-01), broker 7D 8 sampai 14 Des (kualitas perlu_cek; COCO tidak ada data). Indikator (MA20, MA50, MACD 12·26·9, RSI 14, Stoch RSI 14·14·3·3, VMA20) dihitung di sini sebagai pengganti app; belum dicocokkan dengan TradingView.

Isi: `prompt_<KODE>.txt` (data), `sistem_swing.txt` (prosedur, dipakai lewat `--system-prompt-file` agar prompt bawaan Claude Code yang ±55 ribu token tidak terbawa), `skema_swing.json` (format keluaran sesuai kolom `swing_analisa`), `uji_swing.dart` (menjalankan dan memeriksa), `jalankan_uji4.ps1` (6 analisa: 3 saham x Sonnet dan Opus).

Flag yang dipakai, dicek di CLI reference 15 Des: `--model` (alias `sonnet`/`opus`), `--system-prompt-file`, `--tools ""` (mematikan semua alat), `--no-session-persistence`, `--json-schema`, `--permission-prompts none`. Bila `structured_output` kosong saat alat dimatikan, skrip mengulang sekali tanpa `--tools` dan mencatatnya.

Tabel fraksi harga (tick) di prosedur dan pemeriksaan: <200 = 1, 200–<500 = 2, 500–<2.000 = 5, 2.000–<5.000 = 10, >=5.000 = 25. Q11 (tabel tick IDX) belum diverifikasi resmi.

Skrip sudah dicek di sini: `dart analyze` bersih dan dijalankan dengan claude palsu (alur, pemeriksaan tick, simpan hasil). Belum dijalankan dengan Claude Code sungguhan.

## Hasil Uji 4 (12.10 WIB)

Keenam analisa LULUS pemeriksaan otomatis, kode keluar 0, 21 sampai 25 detik per analisa (jauh di bawah batas 6 menit).

| Saham | Model | Arah | Zona | SL | TP1 | TP2 | Keyakinan | Detik |
|---|---|---|---|---|---|---|---|---|
| BBCA | Sonnet | sideways | 5.575–5.675 | 5.400 | 5.950 | 6.200 | 2 | 23,9 |
| BBCA | Opus | sideways | 5.650–5.750 | 5.500 | 6.000 | 6.175 | 2 | 21,5 |
| CBRE | Sonnet | turun | 252–260 | 238 | 292 | 326 | 2 | 25,4 |
| CBRE | Opus | turun | 252–260 | 238 | 292 | 310 | 2 | 23,1 |
| COCO | Sonnet | turun | 67–69 | 64 | 76 | 83 | 2 | 20,9 |
| COCO | Opus | turun | 68–70 | 65 | 76 | 81 | 2 | 22,1 |

Arah dicek terhadap aturan MA20: BBCA tutup 5.800 < MA20 5.880 tetapi MA20 naik dari 5.757,50 = sideways (benar). CBRE 258 < 350, MA20 turun dari 386,10 = turun (benar). COCO 70 < 74,30, MA20 turun dari 76,15 = turun (benar).

Belum diperiksa: isi teks argumen (angka karangan atau tidak), pemakaian token (apakah `--system-prompt-file` menurunkan beban ±55 ribu), dan apakah analisa berjalan dengan alat mati atau diulang. Butuh 6 file `hasil/*.json`.

### Penilaian 6 file hasil (12.11 WIB)

- Semua berjalan dengan alat mati (`tanpa_alat: true`), tidak ada pengulangan.
- Angka di argumen dicek acak terhadap data (BBCA high 9 dan 11 Des 6.000, tutup 8 Des 6.050 ke 14 Des 5.800, CBRE tutup 9 Des 310 dan 10 Des 292, CBRE turun 7 hari dari 362, low 120 bar 252 pada 14 Des, COCO tutup 3 Des 81 high 83, volume 11 Des 2.250.418 lot, batas ML 6.222/5.407). Semua cocok; tidak ditemukan angka karangan.
- Mutu: keduanya disiplin (arah benar, ML dibaca benar, broker perlu_cek tidak menaikkan keyakinan, risiko gap disebut). Opus sedikit lebih kaya (contoh gap, R:R bila entry di atas zona). Sonnet sekali memakai TP2 sebagai syarat "terlewat" (BBCA); prosedur diperjelas: syarat itu selalu TP1.
- TEMUAN BESAR, token masuk: BBCA Sonnet 10.456 (wajar: prosedur + data), tetapi CBRE Sonnet 252.588, COCO Sonnet 223.373, ketiga Opus 294–309 ribu. Perkiraan biaya daftar: Sonnet 0,07 vs 0,92–1,04 USD, Opus ±2,4–2,5 USD per analisa. Dugaan (belum terbukti): alat MCP/konektor ikut masuk konteks; run pertama belum memuatnya. `--tools ""` hanya mematikan alat bawaan.
- Perbaikan Uji 4b: tambah `--strict-mcp-config` dan `--disallowedTools "mcp__*"` (keduanya ada di CLI reference; `"mcp__*"` disebut membuang semua alat MCP dari konteks). Paket: `uji4b-paket.zip`, Sonnet saja, 3 saham.

## Hasil Uji 4b (15 Des 2026, 12.31 WIB) — LULUS

Flag tambahan: `--strict-mcp-config --disallowedTools "mcp__*"`, Sonnet, 3 saham.

| Saham | Waktu | Arah | Zona | SL | TP1 | TP2 | Keyakinan | Token masuk | total_cost_usd |
|---|---|---|---|---|---|---|---|---|---|
| BBCA | 23,8 dtk | sideways | 5.600–5.700 | 5.500 | 6.000 | 6.200 | 2 | 10.068 | 0,070 |
| CBRE | 20,6 dtk | turun | 252–260 | 236 | 292 | 326 | 1 | 8.757 | 0,054 |
| COCO | 17,9 dtk | turun | 67–69 | 64 | 76 | 83 | 2 | 8.758 | 0,051 |

Kesimpulan: token turun dari 223–309 ribu (Uji 4) ke ±9–10 ribu per saham, jadi beban besar memang dari alat MCP/konektor. Kedua flag WAJIB di implementasi. total_cost_usd adalah perkiraan Claude Code; di langganan tidak ditagih tetapi memakai kuota.
Catatan: hasil berbeda tipis dari Uji 4 untuk model dan data yang sama (BBCA zona geser 25 poin, CBRE SL 238→236 dan keyakinan 2→1). Jalankan ulang tidak deterministik; app perlu menampilkan perbandingan lama vs baru (sudah ada di artboard 3d) dan tidak menjalankan ulang otomatis.
