import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// LB6: app HP memberi kabar lewat `PesanSeluler`, bukan `SnackBar`.
void main() {
  test('kode HP tidak memakai SnackBar', () {
    final pola = RegExp(r'SnackBar\s*\(|ScaffoldMessenger');
    final bocor = <String>[];
    for (final folder in ['lib/features/seluler', 'lib/ui/tema_seluler']) {
      for (final f in Directory(folder).listSync(recursive: true)) {
        if (f is! File || !f.path.endsWith('.dart')) continue;
        if (pola.hasMatch(f.readAsStringSync())) bocor.add(f.path);
      }
    }
    expect(bocor, isEmpty);
  });
}
