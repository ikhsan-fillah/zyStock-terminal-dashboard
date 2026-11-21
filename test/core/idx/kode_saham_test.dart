import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/idx/kode_saham.dart';

void main() {
  group('validasiKode', () {
    test('4 huruf dinormalkan ke huruf besar', () {
      final h = validasiKode('bbca');
      expect(h, isA<KodeValid>());
      expect((h as KodeValid).kode, 'BBCA');
    });

    test('spasi di ujung diabaikan, huruf campuran diterima', () {
      expect((validasiKode('  TlKm ') as KodeValid).kode, 'TLKM');
    });

    for (final buruk in [
      '', 'BBC', 'BBCAA', 'BB1A', 'BB-A', 'BB A', '^JKSE', '1234', 'BBCÀ',
    ]) {
      test('"$buruk" ditolak dengan pesan desain', () {
        final h = validasiKode(buruk);
        expect(h, isA<KodeTidakValid>());
        expect((h as KodeTidakValid).pesan, 'Kode IDX harus 4 huruf.');
      });
    }
  });

  test('pesanTidakAdaData', () {
    expect(pesanTidakAdaData('ABCD'),
        'ABCD belum ada datanya di zyStock (harus ada dari Yahoo).');
  });

  test('IHSG dan indeks', () {
    expect(kodeIhsgYahoo, '^JKSE');
    expect(labelIhsg, 'IHSG');
    expect(isIndeks('^JKSE'), isTrue);
    expect(isIndeks('BBCA'), isFalse);
    expect(isIndeks(''), isFalse);
    expect(labelKode('^JKSE'), 'IHSG');
    expect(labelKode('BBCA'), 'BBCA');
  });
}
