// A13 (R23, artboard 17): tiga tab pada 360x800 dan 412x915, teks 1,0, 1,3,
// 2,0. Tiap kombinasi digulir sampai bawah tanpa overflow, lalu bagian atasnya
// dicocokkan dengan golden. Font HP asli dimuat supaya lebar teks sebenarnya.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/bersama/data_status.dart' show waktuSekarangProvider;
import 'package:zystock/features/seluler/app_seluler.dart';
import 'package:zystock/ui/tema_seluler/penanda_arah.dart';

import '../features/seluler/pasang_seluler.dart';

Future<void> _muatFontaHp(String keluarga, String berkas) async {
  final isi = File('assets/fonts/seluler/$berkas').readAsBytesSync();
  await (FontLoader(
    keluarga,
  )..addFont(Future.value(ByteData.sublistView(isi)))).load();
}

/// Daftar utama yang sedang tampil (gulir tegak paling atas di pohon).
Finder _daftar() => find
    .byWidgetPredicate(
      (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
    )
    .hitTestable()
    .first;

/// Mencatat kata (termasuk angka) yang terbelah ke dua baris dan teks yang
/// dipotong; keduanya tidak terhitung overflow.
void _periksaKata(WidgetTester tester, Set<String> patah) {
  for (final p in tester.allRenderObjects.whereType<RenderParagraph>()) {
    if (!p.attached || !p.hasSize) continue;
    final teks = p.text.toPlainText(includeSemanticsLabels: false);
    if (p.didExceedMaxLines) patah.add('dipotong: $teks');
    for (final m in RegExp(r'\S+').allMatches(teks)) {
      final kotak = p.getBoxesForSelection(
        TextSelection(baseOffset: m.start, extentOffset: m.end),
      );
      // Patah sesudah tanda hubung adalah pemenggalan yang sah.
      if (kotak.length < 2 || m[0]!.contains('-')) continue;
      final tinggi = kotak.first.bottom - kotak.first.top;
      if (kotak.any((k) => (k.top - kotak.first.top).abs() > tinggi * 0.7)) {
        patah.add('patah: "${m[0]}" dalam "$teks"');
      }
    }
  }
}

/// Menggulir sampai habis; overflow di mana pun menjadi galat uji.
Future<void> _sampaiBawah(WidgetTester tester, Set<String> patah) async {
  final posisi = tester.state<ScrollableState>(_daftar()).position;
  for (var i = 0; i < 200 && posisi.pixels < posisi.maxScrollExtent; i++) {
    posisi.jumpTo(
      (posisi.pixels + 300).clamp(0, posisi.maxScrollExtent).toDouble(),
    );
    await tester.pump();
    expect(tester.takeException(), isNull);
    _periksaKata(tester, patah);
  }
  await tester.pumpAndSettle();
  posisi.jumpTo(0);
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(() async {
    await _muatFontaHp('BricolageGrotesque', 'BricolageGrotesque-Variable.ttf');
    await _muatFontaHp('PlusJakartaSans', 'PlusJakartaSans-Variable.ttf');
  });

  for (final ukuran in const [Size(360, 800), Size(412, 915)]) {
    for (final skala in const [1.0, 1.3, 2.0]) {
      final nama = '${ukuran.width.toInt()}_${(skala * 100).toInt()}';
      testWidgets('tiga tab $nama tanpa overflow', (tester) async {
        await pasangSeluler(
          tester,
          ukuran: ukuran,
          skalaTeks: skala,
          overrides: [
            waktuSekarangProvider.overrideWith(
              (ref) => DateTime.utc(2026, 11, 17, 13),
            ),
          ],
        );
        final patah = <String>{};
        for (final tab in ['IHSG', 'Detail', 'Analisa']) {
          if (tab != 'IHSG') {
            await tester.tap(tombolTab(tab));
            await tester.pumpAndSettle();
          }
          expect(tester.takeException(), isNull, reason: tab);
          await expectLater(
            find.byType(ZyStockSeluler),
            matchesGoldenFile(
              'goldens/seluler_ukuran_${tab.toLowerCase()}_$nama.png',
            ),
          );
          _periksaKata(tester, patah);
          await _sampaiBawah(tester, patah);
        }
        expect(patah, isEmpty, reason: patah.join('\n'));
      });
    }
  }

  testWidgets('pembaca layar: arah dan angka dalam satu butir', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: TeksPerubahan(persen: -1.2))),
    );
    expect(find.bySemanticsLabel('turun\n−1,20%'), findsOneWidget);
  });
}
