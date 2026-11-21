import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/data/models/json_helper.dart';

void main() {
  group('toDoubleOrNull: int, double, String', () {
    test('int', () => expect(toDoubleOrNull(9800), 9800.0));
    test('double', () => expect(toDoubleOrNull(9875.5), 9875.5));
    test('String angka', () {
      expect(toDoubleOrNull('9875.50'), 9875.5);
      expect(toDoubleOrNull(' 12 '), 12.0);
      expect(toDoubleOrNull('-0.03'), -0.03);
    });
    test('kosong menjadi null, 0 tetap 0', () {
      expect(toDoubleOrNull(null), isNull);
      expect(toDoubleOrNull(''), isNull);
      expect(toDoubleOrNull('   '), isNull);
      expect(toDoubleOrNull(0), 0.0);
      expect(toDoubleOrNull('0'), 0.0);
      expect(toDoubleOrNull(0), isNotNull);
    });
    test('NaN, tak hingga, sampah, tipe lain menjadi null', () {
      expect(toDoubleOrNull(double.nan), isNull);
      expect(toDoubleOrNull(double.infinity), isNull);
      expect(toDoubleOrNull('NaN'), isNull);
      expect(toDoubleOrNull('abc'), isNull);
      expect(toDoubleOrNull('1,5'), isNull);
      expect(toDoubleOrNull(true), isNull);
      expect(toDoubleOrNull([1]), isNull);
    });
  });

  group('toIntOrNull', () {
    test('int, double bulat, String', () {
      expect(toIntOrNull(10), 10);
      expect(toIntOrNull(10.0), 10);
      expect(toIntOrNull('10'), 10);
      expect(toIntOrNull('10.0'), 10);
      expect(toIntOrNull('98765432100'), 98765432100);
    });
    test('pecahan, kosong, sampah menjadi null; 0 tetap 0', () {
      expect(toIntOrNull(10.5), isNull);
      expect(toIntOrNull('10.5'), isNull);
      expect(toIntOrNull(null), isNull);
      expect(toIntOrNull(''), isNull);
      expect(toIntOrNull('x'), isNull);
      expect(toIntOrNull(double.nan), isNull);
      expect(toIntOrNull(0), 0);
    });
  });

  test('toBoolOrNull', () {
    expect(toBoolOrNull(true), isTrue);
    expect(toBoolOrNull(false), isFalse);
    expect(toBoolOrNull('TRUE'), isTrue);
    expect(toBoolOrNull('false'), isFalse);
    expect(toBoolOrNull(1), isTrue);
    expect(toBoolOrNull(0), isFalse);
    expect(toBoolOrNull(2), isNull);
    expect(toBoolOrNull('ya'), isNull);
    expect(toBoolOrNull(null), isNull);
  });

  test('toDateOrNull dan toDateTimeOrNull', () {
    expect(toDateOrNull('2026-11-17'), DateTime.utc(2026, 11, 17));
    expect(toDateOrNull('bukan tanggal'), isNull);
    expect(toDateOrNull(null), isNull);
    expect(toDateTimeOrNull('2026-11-17T13:05:00+00:00'),
        DateTime.utc(2026, 11, 17, 13, 5));
    expect(toDateTimeOrNull('2026-11-17T20:05:00+07:00'),
        DateTime.utc(2026, 11, 17, 13, 5));
    expect(toDateTimeOrNull('x'), isNull);
  });

  group('PembacaJson', () {
    PembacaJson baca(Map<String, dynamic> j) => PembacaJson('tabel_uji', j);

    test('kolom wajib hilang: ParsingGalat menyebut tabel dan kolom', () {
      expect(
        () => baca({}).teks('ticker'),
        throwsA(isA<ParsingGalat>()
            .having((e) => e.kolom, 'kolom', 'ticker')
            .having((e) => e.tabel, 'tabel', 'tabel_uji')
            .having((e) => e.toString(), 'pesan',
                allOf(contains('ticker'), contains('tabel_uji'), contains('tidak ada')))),
      );
    });

    test('kolom wajib null dibedakan dari hilang', () {
      expect(
        () => baca({'ticker': null}).teks('ticker'),
        throwsA(isA<ParsingGalat>()
            .having((e) => e.toString(), 'pesan', contains('null'))),
      );
    });

    test('opsional: hilang, null, kosong = null', () {
      final p = baca({'a': null, 'b': '', 'c': '  '});
      expect(p.desimalOpsional('a'), isNull);
      expect(p.desimalOpsional('b'), isNull);
      expect(p.desimalOpsional('c'), isNull);
      expect(p.desimalOpsional('tidak_ada'), isNull);
      expect(p.bulatOpsional('tidak_ada'), isNull);
      expect(p.tanggalOpsional('tidak_ada'), isNull);
    });

    test('opsional yang ADA tetapi sampah: ParsingGalat, bukan null diam-diam',
        () {
      expect(() => baca({'x': 'abc'}).desimalOpsional('x'),
          throwsA(isA<ParsingGalat>()));
      expect(() => baca({'x': 'abc'}).bulatOpsional('x'),
          throwsA(isA<ParsingGalat>()));
      expect(() => baca({'x': 'kemarin'}).tanggalOpsional('x'),
          throwsA(isA<ParsingGalat>()));
      expect(() => baca({'x': 'mungkin'}).boolOpsional('x'),
          throwsA(isA<ParsingGalat>()));
    });

    test('galat tidak membocorkan nilai data', () {
      try {
        baca({'x': 'NILAI-RAHASIA-123'}).desimalOpsional('x');
        fail('seharusnya melempar');
      } on ParsingGalat catch (e) {
        expect(e.toString(), isNot(contains('NILAI-RAHASIA-123')));
      }
    });

    test('0 sungguhan tetap 0, bukan null', () {
      expect(baca({'v': 0}).bulatOpsional('v'), 0);
      expect(baca({'v': 0}).desimal('v'), 0.0);
      expect(baca({'v': '0'}).desimalOpsional('v'), 0.0);
    });

    test('teks: angka (id numerik) diubah menjadi teks', () {
      expect(baca({'id': 7}).teks('id'), '7');
    });

    test('peta dan daftar: objek langsung atau teks JSON', () {
      expect(baca({'m': {'a': 1}}).petaOpsional('m'), {'a': 1});
      expect(baca({'m': '{"a":1}'}).petaOpsional('m'), {'a': 1});
      expect(baca({'l': [1, 2]}).daftarOpsional('l'), [1, 2]);
      expect(baca({'l': '[1,2]'}).daftarOpsional('l'), [1, 2]);
      expect(baca({'m': null}).petaOpsional('m'), isNull);
      expect(() => baca({'m': '{rusak'}).petaOpsional('m'),
          throwsA(isA<ParsingGalat>()));
      expect(() => baca({'m': [1]}).petaOpsional('m'),
          throwsA(isA<ParsingGalat>()));
    });
  });
}
