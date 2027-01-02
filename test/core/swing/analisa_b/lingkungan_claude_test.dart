import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/swing/analisa_b/lingkungan_claude.dart';

void main() {
  group('penyaring lingkungan claude (G7)', () {
    final induk = {
      'PATH': r'C:\Windows',
      'USERPROFILE': r'C:\Users\x',
      'ANTHROPIC_FOO': 'rahasia-1',
      'anthropic_bar': 'rahasia-2',
      'Anthropic_Baz': 'rahasia-3',
      'ANTHROPICX': 'bukan-awalan-lengkap',
      'LAIN': 'ok',
    };

    test('membuang semua variabel berawalan, tanpa membedakan huruf', () {
      final hasil = saringLingkunganClaude(induk);
      expect(hasil.keys.toSet(), {'PATH', 'USERPROFILE', 'ANTHROPICX', 'LAIN'});
      expect(hasil.values, isNot(contains('rahasia-1')));
    });

    test('tidak mengubah peta induk', () {
      final salinan = Map.of(induk);
      saringLingkunganClaude(induk);
      expect(induk, salinan);
    });

    test('lingkungan tanpa variabel terlarang tetap utuh', () {
      final e = {'PATH': 'a', 'X': 'b'};
      expect(saringLingkunganClaude(e), e);
      expect(adaVariabelTerlarangDiLingkungan(e), isFalse);
      expect(variabelTerlarangDiLingkungan(e), isEmpty);
    });

    test('pelapor peringatan: hanya nama, terurut, tanpa nilai', () {
      expect(adaVariabelTerlarangDiLingkungan(induk), isTrue);
      final nama = variabelTerlarangDiLingkungan(induk);
      expect(nama, ['ANTHROPIC_FOO', 'Anthropic_Baz', 'anthropic_bar']);
      expect(nama.join(), isNot(contains('rahasia')));
    });
  });
}
