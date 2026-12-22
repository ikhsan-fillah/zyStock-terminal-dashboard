import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Kebijakan P2: tidak ada warna hex di luar berkas token warna:
/// lib/ui/tema/zy_colors.dart (desktop) dan, sejak A1,
/// lib/ui/tema_seluler/warna_seluler.dart (app HP, tema terpisah).
const List<String> _berkasToken = [
  'lib/ui/tema/zy_colors.dart',
  'lib/ui/tema_seluler/warna_seluler.dart',
];

void main() {
  test('tidak ada literal warna di luar berkas token warna', () {
    final pola = <String, RegExp>{
      'Color(0x...)': RegExp(r'Color\(\s*0x', caseSensitive: false),
      'Color.fromARGB/RGBO': RegExp(r'Color\.from(ARGB|RGBO)'),
      '#RRGGBB': RegExp(r'#[0-9A-Fa-f]{6}\b'),
      'Colors.<nama> selain transparent':
          RegExp(r'(?<![A-Za-z])Colors\.(?!transparent\b)\w+'),
    };
    // Literal heks mentah dilarang di luar tema, tetapi lib/core (murni Dart,
    // tanpa UI) boleh memakainya untuk konstanta hash/PRNG.
    final heks = RegExp(r'0x[0-9A-Fa-f]{6,8}');
    final pelanggaran = <String>[];
    final berkasDart = Directory('lib')
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.dart'));
    for (final berkas in berkasDart) {
      final jalur = berkas.path.replaceAll('\\', '/');
      if (_berkasToken.any(jalur.endsWith)) continue;
      final baris = berkas.readAsLinesSync();
      final dalamCore = jalur.startsWith('lib/core/');
      for (var i = 0; i < baris.length; i++) {
        if (!dalamCore && heks.hasMatch(baris[i])) {
          pelanggaran.add('$jalur:${i + 1} (literal 0xRRGGBB): ${baris[i].trim()}');
        }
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
