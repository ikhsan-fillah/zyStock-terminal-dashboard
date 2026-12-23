import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Batas impor sejak A1 (app HP):
/// - kode HP tidak mengimpor `features/shell` (shell desktop);
/// - `lib/bersama` tidak mengimpor widget desktop;
/// - tidak ada `Platform.isAndroid` yang tersebar.
Iterable<File> _dart(String folder) =>
    Directory(folder)
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.dart'));

/// Impor dan ekspor di [berkas] sebagai jalur relatif akar repo.
Iterable<String> _impor(File berkas) sync* {
  final pola = RegExp(
    r'''^\s*(?:import|export)\s+['"]([^'"]+)['"]''',
    multiLine: true,
  );
  final folder = berkas.parent.path.replaceAll('\\', '/');
  for (final m in pola.allMatches(berkas.readAsStringSync())) {
    final uri = m.group(1)!;
    if (uri.startsWith('package:zystock/')) {
      yield 'lib/${uri.substring('package:zystock/'.length)}';
    } else if (!uri.contains(':')) {
      yield Uri.parse('$folder/').resolve(uri).path;
    }
  }
}

List<String> _langgar(Iterable<File> berkas, bool Function(String) terlarang) =>
    [
      for (final f in berkas)
        for (final i in _impor(f))
          if (terlarang(i)) '${f.path} -> $i',
    ];

void main() {
  final kodeSeluler = [
    ..._dart('lib/features/seluler'),
    ..._dart('lib/ui/tema_seluler'),
    if (Directory('lib/data/seluler').existsSync())
      ..._dart('lib/data/seluler'),
    File('lib/main_android.dart'),
  ];

  test('pemeriksa impor mengenali jalur relatif', () {
    expect(_impor(File('lib/main.dart')), contains('lib/bootstrap.dart'));
  });

  test('kode HP tidak mengimpor shell desktop atau tema desktop', () {
    expect(
      _langgar(
        kodeSeluler,
        (i) =>
            i.startsWith('lib/features/shell/') ||
            i.startsWith('lib/ui/tema/') ||
            i.startsWith('lib/ui/komponen/') ||
            i == 'lib/app.dart',
      ),
      isEmpty,
    );
  });

  test('lib/bersama tidak mengimpor widget atau tema desktop', () {
    expect(
      _langgar(
        _dart('lib/bersama'),
        (i) =>
            i.startsWith('lib/features/shell/') ||
            i.startsWith('lib/ui/') ||
            i.split('/').last.startsWith('panel_') ||
            i.split('/').last.startsWith('layar_'),
      ),
      isEmpty,
    );
  });

  test('tidak ada pemeriksaan Platform.isAndroid yang tersebar', () {
    final pelanggaran = [
      for (final f in _dart('lib'))
        if (f.readAsStringSync().contains('Platform.isAndroid')) f.path,
    ];
    expect(pelanggaran, isEmpty);
  });

  test('paket gambar desktop tidak sampai ke rantai impor app HP', () {
    final dilihat = <String>{};
    final antre = ['lib/main_android.dart'];
    final pelanggaran = <String>[];
    while (antre.isNotEmpty) {
      final jalur = antre.removeLast();
      final f = File(jalur);
      if (!dilihat.add(jalur) || !f.existsSync()) continue;
      final teks = f.readAsStringSync();
      if (teks.contains('package:pasteboard/') ||
          teks.contains('package:file_selector/')) {
        pelanggaran.add(jalur);
      }
      antre.addAll(_impor(f).where((i) => i.startsWith('lib/')));
    }
    expect(dilihat.length, greaterThan(20));
    expect(pelanggaran, isEmpty);
  });
}
