// Golden tab IHSG app HP, halaman penuh dengan data contoh. Lebar 412 dp seperti
// artboard 2; tingginya dibuat panjang supaya seluruh daftar tergambar.
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/bersama/data_status.dart' show waktuSekarangProvider;
import 'package:zystock/features/seluler/app_seluler.dart';

import '../features/seluler/pasang_seluler.dart';

Future<void> _muatFontaHp(String keluarga, String berkas) async {
  final isi = File('assets/fonts/seluler/$berkas').readAsBytesSync();
  await (FontLoader(
    keluarga,
  )..addFont(Future.value(ByteData.sublistView(isi)))).load();
}

void main() {
  setUpAll(() async {
    await _muatFontaHp('BricolageGrotesque', 'BricolageGrotesque-Variable.ttf');
    await _muatFontaHp('PlusJakartaSans', 'PlusJakartaSans-Variable.ttf');
  });

  testWidgets('golden tab IHSG HP halaman penuh', (tester) async {
    await pasangSeluler(
      tester,
      ukuran: const Size(412, 3600),
      overrides: [
        waktuSekarangProvider.overrideWith(
          (ref) => DateTime.utc(2026, 11, 17, 13),
        ),
      ],
    );
    await expectLater(
      find.byType(ZyStockSeluler),
      matchesGoldenFile('goldens/seluler_ihsg_412.png'),
    );
  });
}
