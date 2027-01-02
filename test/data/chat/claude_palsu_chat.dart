// "claude" palsu untuk tes chat. Dikompilasi menjadi .exe oleh tes, jadi proses
// anak sungguhan. JANGAN memanggil claude sungguhan.
//
// Perilaku ditentukan "MODE:<nama>" di teks pesan stdin.
import 'dart:convert';
import 'dart:io';

final String _folderExe = File(Platform.resolvedExecutable).parent.path;

File _diSamping(String nama) =>
    File('$_folderExe${Platform.pathSeparator}$nama');

Future<void> _tulisByte(List<int> byte) async {
  stdout.add(byte);
  await stdout.flush();
}

Future<void> _baris(Object json) =>
    _tulisByte(utf8.encode('${jsonEncode(json)}\n'));

Future<void> _jeda([int ms = 150]) =>
    Future<void>.delayed(Duration(milliseconds: ms));

Object _delta(String teks) => {
  'type': 'stream_event',
  'event': {
    'type': 'content_block_delta',
    'delta': {'type': 'text_delta', 'text': teks},
  },
};

Future<void> main(List<String> args) async {
  if (args.isNotEmpty && args.first == '--anak') {
    await Future<void>.delayed(const Duration(minutes: 5));
    return;
  }

  final stdin0 = await stdin.transform(utf8.decoder).join();
  final pesan = jsonDecode(stdin0.split('\n').first) as Map<String, dynamic>;
  final isi = (pesan['message'] as Map)['content'] as List;
  final teks = (isi.first as Map)['text'] as String;
  final mode = RegExp(r'MODE:(\w+)').firstMatch(teks)?[1] ?? 'sukses';

  final iSistem = args.indexOf('--system-prompt-file');
  _diSamping('laporan_$mode.json').writeAsStringSync(
    jsonEncode({
      'args': args,
      'cwd': Directory.current.path,
      'env': Platform.environment.keys.toList(),
      'stdin': stdin0,
      'sistem': iSistem < 0 ? null : File(args[iSistem + 1]).readAsStringSync(),
    }),
  );
  final iSesi = args.indexWhere((a) => a == '--session-id' || a == '--resume');
  final sesi = args[iSesi + 1];
  final lanjut = args.contains('--resume');

  Future<void> mulai() =>
      _baris({'type': 'system', 'subtype': 'init', 'session_id': sesi});
  Future<void> selesai(String hasil) => _baris({
    'type': 'result',
    'subtype': 'success',
    'is_error': false,
    'result': hasil,
    'session_id': sesi,
  });
  Future<Never> sesiHilang() async {
    await _baris({
      'type': 'result',
      'subtype': 'error_during_execution',
      'is_error': true,
      'errors': ['No conversation found with session ID: $sesi'],
      'startup_failure_reason': 'resume_target_not_found',
    });
    stderr.add(utf8.encode('No conversation found with session ID: $sesi'));
    await stderr.flush();
    exit(1);
  }

  switch (mode) {
    case 'utf8':
      await mulai();
      final byte = utf8.encode('${jsonEncode(_delta('turun −2 ▲'))}\n');
      // Potong di tengah huruf tiga byte.
      final potong = byte.indexOf(0xe2) + 1;
      await _tulisByte(byte.sublist(0, potong));
      await _jeda();
      await _tulisByte(byte.sublist(potong));
      await selesai('turun −2 ▲');
    case 'gantung':
      await mulai();
      await _baris(_delta('setengah'));
      await Future<void>.delayed(const Duration(minutes: 5));
    case 'gantung_anak':
      final anak = await Process.start(Platform.resolvedExecutable, ['--anak']);
      _diSamping('anak.pid').writeAsStringSync('${anak.pid}');
      await mulai();
      await _baris(_delta('setengah'));
      await Future<void>.delayed(const Duration(minutes: 5));
    case 'keluar3':
      stderr.add(utf8.encode('galat palsu'));
      await stderr.flush();
      exit(3);
    case 'login':
      stderr.add(utf8.encode('Not logged in · Please run /login'));
      await stderr.flush();
      exit(1);
    case 'tanpa_result':
      await mulai();
      await _baris(_delta('setengah'));
    case 'sesi_hilang' when lanjut:
      await sesiHilang();
    case 'selalu_hilang':
      await sesiHilang();
    default:
      await mulai();
      for (final p in ['Satu ', 'dua ', 'tiga']) {
        await _baris(_delta(p));
        await _jeda();
      }
      await selesai('Satu dua tiga');
  }
}
