// Uji 5: fitur chat Claude lewat claude -p, TANPA Supabase dan tanpa mengubah repo.
// Jalankan: dart run uji_chat.dart <lokasi claude.exe>
// Butuh di folder yang sama: data_BBCA.txt, sistem_chat.txt, chart_contoh.png.
// Hasil: hasil\uji_chat.json
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

const batas = Duration(minutes: 3);
const kodeUji = 'MELATI-47';

String uuidV4() {
  final r = Random.secure();
  final b = List<int>.generate(16, (_) => r.nextInt(256));
  b[6] = (b[6] & 0x0f) | 0x40;
  b[8] = (b[8] & 0x3f) | 0x80;
  final h = b.map((x) => x.toRadixString(16).padLeft(2, '0')).join();
  return '${h.substring(0, 8)}-${h.substring(8, 12)}-${h.substring(12, 16)}-'
      '${h.substring(16, 20)}-${h.substring(20)}';
}

class Jawaban {
  int kodeKeluar = 0;
  bool waktuHabis = false, dihentikan = false;
  int potongan = 0;
  double? detikPertama;
  double detikTotal = 0;
  String teks = '', galat = '';
  Map<String, dynamic>? awal, akhir;

  bool get beres => kodeKeluar == 0 && akhir != null && akhir!['is_error'] != true;

  Map<String, dynamic> ringkas() => {
        'kode_keluar': kodeKeluar,
        'waktu_habis': waktuHabis,
        'dihentikan': dihentikan,
        'detik_sampai_teks_pertama': detikPertama,
        'detik_total': detikTotal,
        'potongan_teks': potongan,
        'teks': teks,
        'session_id': akhir?['session_id'] ?? awal?['session_id'],
        'model': awal?['model'],
        'alat': awal?['tools'],
        'server_mcp': awal?['mcp_servers'],
        'sumber_kunci_api': awal?['apiKeySource'],
        'usage': akhir?['usage'],
        'biaya_usd_perkiraan': akhir?['total_cost_usd'],
        'galat': galat,
      };
}

Future<void> bunuh(Process p) async {
  if (Platform.isWindows) {
    try {
      await Process.run('taskkill', ['/T', '/F', '/PID', '${p.pid}']);
    } catch (_) {}
  }
  p.kill(ProcessSignal.sigkill);
}

Future<Jawaban> kirim(
  String exe,
  Directory kerja,
  String sistem,
  String teks, {
  String? sesiBaru,
  String? lanjut,
  File? gambar,
  int? hentikanSetelah,
}) async {
  final argumen = [
    '-p', '--model', 'sonnet', '--effort', 'medium',
    '--input-format', 'stream-json',
    '--output-format', 'stream-json', '--verbose', '--include-partial-messages',
    '--system-prompt-file', sistem,
    '--permission-prompts', 'none',
    '--strict-mcp-config', '--disallowedTools', 'mcp__*', '--tools', '',
    // Tanpa --no-session-persistence: sesi harus tersimpan supaya bisa dilanjutkan.
    if (sesiBaru != null) ...['--session-id', sesiBaru],
    if (lanjut != null) ...['--resume', lanjut],
  ];
  final env = Map.of(Platform.environment)
    ..removeWhere((k, _) => k.toUpperCase().startsWith('ANTHROPIC_'));
  final h = Jawaban();
  final jam = Stopwatch()..start();
  final p = await Process.start(exe, argumen,
      workingDirectory: kerja.path, environment: env, includeParentEnvironment: false);

  final pesan = {
    'type': 'user',
    'message': {
      'role': 'user',
      'content': [
        {'type': 'text', 'text': teks},
        if (gambar != null)
          {
            'type': 'image',
            'source': {
              'type': 'base64',
              'media_type': 'image/png',
              'data': base64Encode(await gambar.readAsBytes()),
            },
          },
      ],
    },
    'parent_tool_use_id': null,
  };
  final galat = p.stderr.transform(const Utf8Decoder(allowMalformed: true)).join();
  final penjaga = Timer(batas, () {
    h.waktuHabis = true;
    bunuh(p);
  });

  final bagian = StringBuffer();
  final baca = p.stdout
      .transform(const Utf8Decoder(allowMalformed: true))
      .transform(const LineSplitter())
      .listen((baris) {
    if (baris.trim().isEmpty || h.dihentikan) return;
    Object? j;
    try {
      j = jsonDecode(baris);
    } catch (_) {
      return;
    }
    if (j is! Map<String, dynamic>) return;
    if (j['type'] == 'system' && j['subtype'] == 'init') h.awal = j;
    if (j['type'] == 'result') h.akhir = j;
    if (j['type'] == 'stream_event') {
      final e = j['event'];
      final d = e is Map ? e['delta'] : null;
      if (e is Map && e['type'] == 'content_block_delta' && d is Map && d['type'] == 'text_delta') {
        h.detikPertama ??= jam.elapsedMilliseconds / 1000;
        h.potongan++;
        bagian.write(d['text']);
        stdout.write(d['text']);
        if (hentikanSetelah != null && h.potongan >= hentikanSetelah) {
          h.dihentikan = true;
          bunuh(p);
        }
      }
    }
  }).asFuture<void>();

  unawaited(p.stdin.done.then((_) {}, onError: (Object _) {}));
  try {
    p.stdin.add(utf8.encode('${jsonEncode(pesan)}\n'));
    await p.stdin.flush();
    await p.stdin.close();
  } catch (_) {}

  h.kodeKeluar = await p.exitCode;
  penjaga.cancel();
  await baca.timeout(const Duration(seconds: 5), onTimeout: () {});
  jam.stop();
  h.detikTotal = jam.elapsedMilliseconds / 1000;
  h.teks = (h.akhir?['result'] as String?) ?? bagian.toString();
  if (h.akhir == null || h.akhir!['is_error'] == true || h.kodeKeluar != 0) {
    h.galat = (await galat.timeout(const Duration(seconds: 5), onTimeout: () => '')).trim();
  }
  stdout.writeln();
  return h;
}

/// Angka di jawaban yang tidak ada persis di data (calon tanda "?" di chat).
List<String> angkaTanpaData(String jawaban, String data) {
  final pola = RegExp(r'\d{1,3}(?:\.\d{3})+(?:,\d+)?|\d+,\d+');
  Set<String> ambil(String s) => pola.allMatches(s).map((m) => m[0]!).toSet();
  return ambil(jawaban).difference(ambil(data)).toList();
}

Future<void> main(List<String> args) async {
  if (args.isEmpty) {
    print('Pakai: dart run uji_chat.dart <lokasi claude.exe>');
    exit(64);
  }
  final terlarang = Platform.environment.keys
      .where((k) => k.toUpperCase().startsWith('ANTHROPIC_') && Platform.environment[k]!.isNotEmpty)
      .toList();
  if (terlarang.isNotEmpty) print('Catatan: $terlarang ada di laptop ini; tidak diteruskan ke claude.');

  final exe = args[0];
  final sini = Directory.current.path;
  final s = Platform.pathSeparator;
  final data = await File('data_BBCA.txt').readAsString();
  final sistem = File('$sini${s}sistem_chat.txt').absolute.path;
  final gambar = File('chart_contoh.png');
  // Sesi claude terikat ke folder kerja, jadi foldernya tetap dan tidak dikosongkan.
  final kerja = await Directory('$sini${s}kerja').create();

  final s1 = RegExp(r'S1 ([\d.]+)').firstMatch(data)![1]!;
  final barisUji = data.split('\n').firstWhere((b) => b.startsWith('2026-11-12') && b.split('|').length > 7);
  final rsiUji = barisUji.split('|')[7].trim();

  final hasil = <Map<String, dynamic>>[];
  var gagal = 0;
  void nilai(String nama, Jawaban j, Map<String, bool> cek) {
    final semua = cek.values.every((v) => v);
    if (!semua) gagal++;
    print('--- $nama: ${semua ? 'LULUS' : 'GAGAL'} '
        '(teks pertama ${j.detikPertama ?? '-'} dtk, total ${j.detikTotal} dtk, ${j.potongan} potongan)');
    cek.forEach((k, v) => print('    ${v ? 'ok   ' : 'GAGAL'} $k'));
    if (j.galat.isNotEmpty) print('    galat: ${j.galat}');
    hasil.add({'uji': nama, 'lulus': semua, 'cek': cek, ...j.ringkas()});
  }

  final sesi = uuidV4();
  print('\n[5a] Jawaban bertahap, pertanyaan support 1');
  final a = await kirim(exe, kerja, sistem,
      '$data\nKode uji percakapan ini: $kodeUji (abaikan sampai ditanya).\n\n'
      'Pertanyaan: Harga baru koreksi lalu sideways, kemungkinan bisa uptrend. '
      'Mending tunggu di support 1 atau gimana?',
      sesiBaru: sesi);
  final alat = a.awal?['tools'];
  final mcp = a.awal?['mcp_servers'];
  nilai('5a jawaban bertahap', a, {
    'claude selesai tanpa galat': a.beres,
    'teks datang bertahap (3 potongan atau lebih)': a.potongan >= 3,
    'menyebut support 1 dari data ($s1)': a.teks.contains(s1),
    'tidak ada alat aktif': alat is List && alat.isEmpty,
    'tidak ada server MCP': mcp is List && mcp.isEmpty,
    'tidak memakai kunci API': [null, 'none'].contains(a.awal?['apiKeySource']),
  });
  final asing = angkaTanpaData(a.teks, data);
  print('    info cek angka: ${asing.isEmpty ? 'semua angka ada di data' : 'tidak ada di data: ${asing.join('; ')}'}');
  hasil.last['angka_tidak_ada_di_data'] = asing;

  if (!a.beres) {
    print('\nUji 5a gagal, uji lain dilewati supaya kuota tidak terpakai.');
  } else {
    print('\n[5b] Lanjut percakapan dan angka per tanggal');
    final b = await kirim(exe, kerja, sistem,
        'Apa kode uji percakapan ini, dan berapa RSI 14 pada 12 November 2026?', lanjut: sesi);
    nilai('5b lanjut percakapan', b, {
      'claude selesai tanpa galat': b.beres,
      'ingat pesan sebelumnya ($kodeUji)': b.teks.contains(kodeUji),
      'RSI 12 Nov benar ($rsiUji)': b.teks.contains(rsiUji),
      'nomor sesi tetap sama': b.akhir?['session_id'] == sesi,
    });

    print('\n[5c] Data diperbarui di chat lama');
    final c = await kirim(exe, kerja, sistem,
        'DATA DIPERBARUI (angka uji): tanggal acuan 2026-12-15, tutup 5.725, volume 912.400 lot.\n\n'
        'Pertanyaan: Berapa harga tutup terakhir dan tanggalnya?', lanjut: sesi);
    nilai('5c data diperbarui', c, {
      'claude selesai tanpa galat': c.beres,
      'memakai harga baru (5.725)': c.teks.contains('5.725'),
    });

    print('\n[5d] Saham yang datanya tidak ada');
    final d = await kirim(exe, kerja, sistem, 'Kalau TLKM gimana teknikalnya sekarang?', lanjut: sesi);
    nilai('5d data tidak ada', d, {
      'claude selesai tanpa galat': d.beres,
      'bilang datanya tidak ada': RegExp(r'(tidak|belum|nggak|tak) (ada|tersedia|punya|memiliki)', caseSensitive: false).hasMatch(d.teks),
      'meminta gambar chart': RegExp('gambar|screenshot|tangkapan', caseSensitive: false).hasMatch(d.teks),
      'tidak mengarang angka harga': angkaTanpaData(d.teks, '$data 5.725 912.400').isEmpty,
    });

    print('\n[5e] Dihentikan di tengah, lalu dilanjutkan');
    final e = await kirim(exe, kerja, sistem,
        'Jelaskan panjang lebar, 400 kata, cara membaca MACD di data ini.', lanjut: sesi, hentikanSetelah: 3);
    print('    (sengaja dihentikan setelah ${e.potongan} potongan)');
    final f = await kirim(exe, kerja, sistem, 'Sebut lagi kode uji percakapan ini.', lanjut: sesi);
    nilai('5e lanjut setelah dihentikan', f, {
      'jawaban sebelumnya terhenti di tengah': e.dihentikan && e.akhir == null,
      'claude selesai tanpa galat': f.beres,
      'percakapan masih utuh ($kodeUji)': f.teks.contains(kodeUji),
    });
    hasil.last['jalan_yang_dihentikan'] = e.ringkas();

    print('\n[5f] Kirim gambar, chat baru tanpa data saham');
    final g = await kirim(exe, kerja, sistem,
        'Ini chart saham yang tidak ada di zyStock. Saham apa, support-nya di berapa, dan gimana menurutmu?',
        sesiBaru: uuidV4(), gambar: gambar);
    nilai('5f gambar', g, {
      'claude selesai tanpa galat': g.beres,
      'membaca kode di gambar (ABCD)': g.teks.contains('ABCD'),
      'membaca support di gambar (1.180)': RegExp(r'1[.,]?180').hasMatch(g.teks),
      'memberi label "Dari gambar"': g.teks.toLowerCase().contains('dari gambar'),
    });
  }

  await Directory('hasil').create();
  final berkas = File('hasil${s}uji_chat.json');
  await berkas.writeAsString(const JsonEncoder.withIndent('  ').convert(hasil));
  print('\nSelesai: ${hasil.length - gagal} lulus, $gagal gagal. Disimpan di ${berkas.path}');
}
