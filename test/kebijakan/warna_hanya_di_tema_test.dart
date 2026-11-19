import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Kebijakan P2: tidak ada warna hex di luar lib/ui/tema/zy_colors.dart.
void main() {
  test('tidak ada literal warna di luar zy_colors.dart', () {
    final pola = <String, RegExp>{
      'Color(0x...)': RegExp(r'Color\(\s*0x', caseSensitive: false),
      'Color.fromARGB/RGBO': RegExp(r'Color\.from(ARGB|RGBO)'),
      'literal 0xRRGGBB': RegExp(r'0x[0-9A-Fa-f]{6,8}\b'),
      '#RRGGBB': RegExp(r'#[0-9A-Fa-f]{6}\b'),
      'Colors.<nama> selain transparent':
          RegExp(r'(?<![A-Za-z])Colors\.(?!transparent\b)\w+'),
    };
    final pelanggaran = <String>[];
    final berkasDart = Directory('lib')
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.dart'));
    for (final berkas in berkasDart) {
      final jalur = berkas.path.replaceAll('\\', '/');
      if (jalur.endsWith('lib/ui/tema/zy_colors.dart')) continue;
      final baris = berkas.readAsLinesSync();
      for (var i = 0; i < baris.length; i++) {
        pola.forEach((nama, re) {
          if (re.hasMatch(baris[i])) {
            pelanggaran.add('$jalur:${i + 1} ($nama): ${baris[i].trim()}');
          }
        });
      }
    }
    expect(pelanggaran, isEmpty, reason: pelanggaran.join('\n'));
  });
}
