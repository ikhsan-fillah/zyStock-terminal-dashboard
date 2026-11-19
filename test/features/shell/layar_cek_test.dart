import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/data/models/hasil_cek.dart';
import 'package:zystock/data/repositories/providers.dart';
import 'package:zystock/data/repositories/repositori_cek_koneksi.dart';
import 'package:zystock/data/repositories/repositori_cek_koneksi_contoh.dart';
import 'package:zystock/features/shell/layar_cek.dart';
import 'package:zystock/ui/tema/zy_theme.dart';

class _CekTiruan implements RepositoriCekKoneksi {
  _CekTiruan(this.hasil);
  final HasilCek hasil;
  int dipanggil = 0;

  @override
  Future<HasilCek> jalankan() async {
    dipanggil++;
    return hasil;
  }
}

Future<void> _tampilkan(WidgetTester tester, RepositoriCekKoneksi repo) async {
  tester.view.physicalSize = const Size(1100, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(ProviderScope(
    overrides: [repositoriCekKoneksiProvider.overrideWithValue(repo)],
    child: MaterialApp(theme: buatTemaZy(), home: const LayarCek()),
  ));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('menampilkan jumlah bar, tanggal terakhir, freshness, watchlist',
      (tester) async {
    await _tampilkan(tester, const RepositoriCekKoneksiContoh());
    expect(find.text('1.300'), findsNWidgets(2), reason: 'jumlah bar dan n_bars');
    expect(find.text('Sel 17 Nov 2026'), findsOneWidget);
    expect(find.text('ticker'), findsWidgets);
    expect(find.textContaining('SEGAR'), findsWidgets);
    expect(find.text('BBCA'), findsOneWidget);
  });

  testWidgets('tanpa baris: tulis 0 baris dan petunjuk RLS, bukan angka karangan',
      (tester) async {
    await _tampilkan(
      tester,
      _CekTiruan(const HasilCek(
        barIhsg: CekBerhasil(RingkasanBarIhsg(jumlahBar: 0), jumlahBaris: 0),
        freshness: CekBerhasil(null, jumlahBaris: 0),
        watchlist: CekBerhasil(null, jumlahBaris: 0),
      )),
    );
    expect(find.textContaining('kemungkinan RLS'), findsOneWidget);
    expect(find.textContaining('service_role'), findsOneWidget,
        reason: 'petunjuk: jangan diakali dengan service_role');
    expect(find.text('0 baris'), findsNWidgets(2));
    // Tanggal terakhir tidak ada = "-".
    expect(find.text('-'), findsWidgets);
  });

  testWidgets('langkah gagal menampilkan pesan dan tag GAGAL', (tester) async {
    await _tampilkan(
      tester,
      _CekTiruan(const HasilCek(
        barIhsg: CekGagal('42501: permission denied'),
        freshness: CekGagal('Gagal membaca (StateError)'),
        watchlist: CekBerhasil(
            RingkasanWatchlist(ticker: 'BBCA', isActive: true),
            jumlahBaris: 1),
      )),
    );
    expect(find.text('42501: permission denied'), findsOneWidget);
    expect(find.text('Gagal membaca (StateError)'), findsOneWidget);
    expect(find.text('GAGAL GATE'), findsNWidgets(2));
  });

  testWidgets('Ulangi menjalankan cek lagi', (tester) async {
    final repo = _CekTiruan(const HasilCek(
      barIhsg: CekBerhasil(RingkasanBarIhsg(jumlahBar: 5), jumlahBaris: 5),
      freshness: CekBerhasil(null, jumlahBaris: 0),
      watchlist: CekBerhasil(null, jumlahBaris: 0),
    ));
    await _tampilkan(tester, repo);
    expect(repo.dipanggil, 1);
    await tester.tap(find.text('Ulangi'));
    await tester.pumpAndSettle();
    expect(repo.dipanggil, 2);
  });
}
