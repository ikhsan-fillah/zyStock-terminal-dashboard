import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/ui/tema_seluler/ikon_seluler.dart';
import 'package:zystock/ui/tema_seluler/penanda_arah.dart';

Future<void> _pasang(WidgetTester tester, Widget anak) => tester.pumpWidget(
  MaterialApp(
    home: Scaffold(body: Center(child: anak)),
  ),
);

JenisIkon _ikon(WidgetTester tester) =>
    tester.widget<IkonSeluler>(find.byType(IkonSeluler)).jenis;

void main() {
  test('arah dari selisih; tanpa data bukan netral (aturan d)', () {
    expect(ArahHarga.dari(0.84), ArahHarga.naik);
    expect(ArahHarga.dari(-1.2), ArahHarga.turun);
    expect(ArahHarga.dari(0), ArahHarga.netral);
    // Membulat ke nol pada dua desimal: netral, sama seperti angkanya.
    expect(ArahHarga.dari(-0.001), ArahHarga.netral);
    expect(ArahHarga.dari(null), isNull);
    expect(ArahHarga.dari(double.nan), isNull);
  });

  testWidgets('naik: ikon tren naik, tanda +, dan label "naik"', (
    tester,
  ) async {
    await _pasang(tester, const TeksPerubahan(persen: 0.84, selisih: 62.1));

    expect(_ikon(tester), JenisIkon.trenNaik);
    expect(find.text('+62,10 (+0,84%)'), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('naik')), findsOneWidget);
  });

  testWidgets('turun: ikon tren turun, minus sebenarnya, label "turun"', (
    tester,
  ) async {
    await _pasang(tester, const TeksPerubahan(persen: -1.5));

    expect(_ikon(tester), JenisIkon.trenTurun);
    expect(find.text('−1,50%'), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('turun')), findsOneWidget);
  });

  testWidgets('netral: bentuk belah ketupat', (tester) async {
    await _pasang(tester, const TeksPerubahan(persen: 0));

    expect(_ikon(tester), JenisIkon.netral);
    expect(find.text('0,00%'), findsOneWidget);
  });

  testWidgets('tanpa data: "-" tanpa ikon', (tester) async {
    await _pasang(tester, const TeksPerubahan(persen: null));

    expect(find.byType(IkonSeluler), findsNothing);
    expect(find.text('-'), findsOneWidget);
  });
}
