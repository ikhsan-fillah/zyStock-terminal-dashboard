import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Kebijakan gerak dan getar (G1):
/// - GD5: `HapticFeedback` hanya dipanggil di satu berkas, yang memeriksa
///   sakelar "Getar";
/// - GD1: pegas hanya dibuat di `gerak_seluler.dart`.
const _berkasGetar = 'lib/features/seluler/gerak_getar.dart';
const _berkasPegas = 'lib/ui/tema_seluler/gerak_seluler.dart';

final _getar = RegExp(r'\bHapticFeedback\.');
final _pegas = RegExp(
  r'\b(CupertinoMotion|MaterialSpringMotion|SpringMotion|'
  r'SpringDescription|SpringSimulation)\b',
);

List<String> _memakai(RegExp pola) => [
  for (final f in Directory('lib').listSync(recursive: true).whereType<File>())
    if (f.path.endsWith('.dart') && pola.hasMatch(f.readAsStringSync()))
      f.path.replaceAll('\\', '/'),
];

void main() {
  test('HapticFeedback hanya dipanggil di satu berkas (GD5)', () {
    expect(_memakai(_getar), [_berkasGetar]);
  });

  test('pegas hanya dibuat di gerak_seluler.dart (GD1)', () {
    expect(_memakai(_pegas), [_berkasPegas]);
  });
}
