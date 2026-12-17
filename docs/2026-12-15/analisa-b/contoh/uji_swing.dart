// Uji 4 versi B: analisa swing sungguhan lewat claude -p, TANPA menyimpan ke Supabase.
// Jalankan: dart run uji_swing.dart <lokasi claude.exe> <KODE> <sonnet|opus>
// Butuh di folder yang sama: prompt_<KODE>.txt, sistem_swing.txt, skema_swing.json.
// Hasil: hasil\<KODE>_<model>.json
import 'dart:convert';
import 'dart:io';

int tick(num h) => h < 200 ? 1 : h < 500 ? 2 : h < 2000 ? 5 : h < 5000 ? 10 : 25;

List<String> periksa(Map<String, dynamic> s) {
  final cat = <String>[];
  final lv = ['sl', 'zona_bawah', 'zona_atas', 'tp1', 'tp2'];
  for (final k in lv) {
    final v = s[k];
    if (v is! num) { cat.add('GAGAL $k bukan angka'); continue; }
    if (v % tick(v) != 0) cat.add('GAGAL $k $v bukan kelipatan tick ${tick(v)}');
  }
  if (lv.every((k) => s[k] is num)) {
    final sl = s['sl'] as num, zb = s['zona_bawah'] as num, za = s['zona_atas'] as num;
    final t1 = s['tp1'] as num, t2 = s['tp2'] as num;
    if (!(sl < zb && zb <= za && za < t1 && t1 < t2)) cat.add('GAGAL urutan sl < zona_bawah <= zona_atas < tp1 < tp2');
  }
  final k = s['keyakinan'];
  if (k is! int || k < 1 || k > 5) cat.add('GAGAL keyakinan $k');
  final arg = s['argumen'];
  if (arg is! List || !arg.any((a) => a is Map && a['sumber'] == 'teknikal')) cat.add('GAGAL argumen teknikal tidak ada');
  final lb = s['level_batal'];
  if (lb is num && lb % tick(lb) != 0) cat.add('GAGAL level_batal $lb bukan kelipatan tick ${tick(lb)}');
  if (cat.isEmpty) cat.add('LOLOS semua pemeriksaan');
  return cat;
}

Future<Map<String, dynamic>> jalankan(String exe, String model, String prompt, String skema, bool tanpaAlat) async {
  final argumen = [
    '-p', '--model', model, '--output-format', 'json', '--json-schema', skema,
    '--system-prompt-file', 'sistem_swing.txt', '--no-session-persistence',
    '--permission-prompts', 'none',
    // Uji 4b: buang alat MCP (konektor) dari konteks; di Uji 4 beban input 220-310 ribu token.
    '--strict-mcp-config', '--disallowedTools', 'mcp__*',
    if (tanpaAlat) ...['--tools', ''],
  ];
  final jam = Stopwatch()..start();
  final p = await Process.start(exe, argumen);
  p.stdin.encoding = utf8; // prompt memuat huruf non-ASCII (−, ·)
  p.stdin.write(prompt);
  await p.stdin.close();
  final keluar = p.stdout.transform(utf8.decoder).join();
  final galat = p.stderr.transform(utf8.decoder).join();
  final kode = await p.exitCode.timeout(const Duration(minutes: 6), onTimeout: () { p.kill(); return -1; });
  jam.stop();
  Map<String, dynamic>? j;
  try { j = jsonDecode(await keluar) as Map<String, dynamic>; } catch (_) {}
  return {'kode_keluar': kode, 'durasi_detik': jam.elapsed.inMilliseconds / 1000, 'tanpa_alat': tanpaAlat,
    'galat': kode == 0 ? '' : await galat, 'json': j, 'mentah': j == null ? await keluar : null};
}

Future<void> main(List<String> args) async {
  if (args.length < 3) { print('Pakai: dart run uji_swing.dart <claude.exe> <KODE> <sonnet|opus>'); exit(64); }
  if ((Platform.environment['ANTHROPIC_API_KEY'] ?? '').isNotEmpty) { print('Berhenti: ANTHROPIC_API_KEY terisi.'); exit(2); }
  final exe = args[0], kodeSaham = args[1].toUpperCase(), model = args[2];
  final prompt = await File('prompt_$kodeSaham.txt').readAsString();
  final skema = jsonEncode(jsonDecode(await File('skema_swing.json').readAsString()));

  var r = await jalankan(exe, model, prompt, skema, true);
  var so = (r['json'] as Map<String, dynamic>?)?['structured_output'];
  if (so == null && r['kode_keluar'] != -1) {
    print('structured_output kosong dengan alat dimatikan; diulang sekali tanpa --tools.');
    r = await jalankan(exe, model, prompt, skema, false);
    so = (r['json'] as Map<String, dynamic>?)?['structured_output'];
  }
  final j = r['json'] as Map<String, dynamic>?;
  final hasil = {
    'kode': kodeSaham, 'model_diminta': model,
    'model_dipakai': (j?['modelUsage'] as Map?)?.keys.toList(),
    'kode_keluar': r['kode_keluar'], 'durasi_detik': r['durasi_detik'], 'tanpa_alat': r['tanpa_alat'],
    'usage': j?['usage'], 'total_cost_usd_perkiraan': j?['total_cost_usd'],
    'structured_output': so,
    'periksa': so is Map<String, dynamic> ? periksa(so) : ['GAGAL tidak ada structured_output'],
    'galat': r['galat'], 'mentah': r['mentah'],
  };
  await Directory('hasil').create();
  final f = File('hasil/${kodeSaham}_$model.json');
  await f.writeAsString(const JsonEncoder.withIndent('  ').convert(hasil));
  print('$kodeSaham $model: kode ${r['kode_keluar']}, ${r['durasi_detik']} dtk, ${(hasil['periksa'] as List).join('; ')}');
  if (so is Map) {
    print('  arah ${so['arah']}, zona ${so['zona_bawah']}-${so['zona_atas']}, SL ${so['sl']}, TP1 ${so['tp1']}, TP2 ${so['tp2']}, keyakinan ${so['keyakinan']}');
  }
  print('  disimpan di ${f.path}');
}
