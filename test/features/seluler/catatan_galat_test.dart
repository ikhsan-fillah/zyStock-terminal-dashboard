import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart'
    show AuthRetryableFetchException;
import 'package:zystock/data/seluler/catatan_galat.dart';

void main() {
  test('galat segarkan token: jawaban server dan jaringan dibedakan', () {
    expect(
      CatatanGalat.jenis(AuthRetryableFetchException(statusCode: '504')),
      'server (auth) 504',
    );
    expect(
      CatatanGalat.jenis(AuthRetryableFetchException()),
      'jaringan (auth)',
    );
  });

  test('pesan galat tidak ikut tertulis', () {
    final galat = AuthRetryableFetchException(
      message: '<html>isi jawaban</html>',
      statusCode: '502',
    );
    expect(CatatanGalat.jenis(galat), 'server (auth) 502');
  });
}
