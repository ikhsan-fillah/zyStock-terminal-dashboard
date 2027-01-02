// "claude" palsu untuk tes B3. Dikompilasi menjadi .exe oleh tes
// (`dart compile exe`), jadi proses anak sungguhan dengan penguraian argumen
// Windows yang sama seperti claude.exe. JANGAN memanggil claude sungguhan.
//
// Perilaku ditentukan baris pertama stdin: `MODE:<nama>[:<id>]`.
import 'dart:convert';
import 'dart:io';

Future<void> tulis(String s) async {
  stdout.add(utf8.encode(s));
  await stdout.flush();
}

File berkasDiSamping(String nama) => File(
  '${File(Platform.resolvedExecutable).parent.path}${Platform.pathSeparator}$nama',
);

Future<void> main(List<String> args) async {
  if (args.isNotEmpty && args.first == '--anak') {
    // Proses cucu: tidur lama. Dibunuh lewat pohon proses oleh penjalan.
    await Future<void>.delayed(const Duration(minutes: 5));
    return;
  }

  final stdin0 = await stdin.transform(utf8.decoder).join();
  final baris = stdin0.split('\n').first.trim();
  final bagian = baris.startsWith('MODE:')
      ? baris.substring(5).split(':')
      : [''];
  final mode = bagian.first;
  final id = bagian.length > 1 ? bagian[1] : 'x';

  final berkas = <String, String>{};
  for (final e in Directory.current.listSync()) {
    if (e is File) {
      berkas[e.uri.pathSegments.last] = e.readAsStringSync();
    }
  }
  final laporan = {
    'stdin': stdin0,
    'args': args,
    'cwd': Directory.current.path,
    'env': Platform.environment.keys.toList(),
    'berkas': berkas,
  };
  String sukses() => jsonEncode({
    'type': 'result',
    'is_error': false,
    'structured_output': {'arah': 'naik'},
    'laporan': laporan,
  });

  switch (mode) {
    case 'sukses':
      await tulis(sukses());
    case 'keluar3':
      stderr.add(utf8.encode('galat palsu'));
      await stderr.flush();
      exit(3);
    case 'rusak':
      await tulis('{bukan json');
    case 'kosong':
      break;
    case 'null_dua':
      await tulis(
        jsonEncode({
          'type': 'result',
          'is_error': false,
          'structured_output': null,
        }),
      );
    case 'null_sekali':
      final hitung = berkasDiSamping('hitung_$id.txt');
      final n = hitung.existsSync() ? int.parse(hitung.readAsStringSync()) : 0;
      hitung.writeAsStringSync('${n + 1}');
      if (n == 0) {
        await tulis(
          jsonEncode({
            'type': 'result',
            'is_error': false,
            'structured_output': null,
          }),
        );
      } else {
        await tulis(sukses());
      }
    case 'gantung':
      await tulis('mulai');
      await Future<void>.delayed(const Duration(minutes: 5));
    case 'gantung_anak':
      final anak = await Process.start(Platform.resolvedExecutable, ['--anak']);
      berkasDiSamping('anak_$id.pid').writeAsStringSync('${anak.pid}');
      await tulis('mulai');
      await Future<void>.delayed(const Duration(minutes: 5));
    default:
      await tulis(sukses());
  }
}
