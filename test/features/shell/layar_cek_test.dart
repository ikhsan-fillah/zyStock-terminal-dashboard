import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/data/models/hasil_cek.dart';
import 'package:zystock/data/repositories/harga_repository_contoh.dart';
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

  group('tombol Muat 5 tahun BBCA (HargaRepository)', () {
    Future<void> tampilkan(WidgetTester tester) async {
      tester.view.physicalSize = const Size(1100, 1400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(ProviderScope(
        overrides: [
          repositoriCekKoneksiProvider
              .overrideWithValue(const RepositoriCekKoneksiContoh()),
          hargaRepositoryProvider
              .overrideWithValue(const HargaRepositoryContoh()),
        ],
        child: MaterialApp(theme: buatTemaZy(), home: const LayarCek()),
      ));
      await tester.pumpAndSettle();
    }

    testWidgets('awalnya hanya petunjuk, belum ada angka', (tester) async {
      await tampilkan(tester);
      expect(find.text('Muat 5 tahun BBCA'), findsOneWidget);
      expect(find.text('Bar dimuat'), findsNothing);
    });

    testWidgets('memuat 1.300 bar: lebih dari 1.000 dan sama dengan n_bars',
        (tester) async {
      await tampilkan(tester);
      await tester.tap(find.text('Muat 5 tahun BBCA'));
      await tester.pumpAndSettle();

      expect(find.text('Bar dimuat'), findsOneWidget);
      expect(find.text('Tanggal akhir'), findsOneWidget);
      expect(find.text('17 Nov 2026'), findsWidgets);
      expect(find.text('Tanggal awal'), findsOneWidget);
      expect(find.text('Sama dengan n_bars'), findsOneWidget);
      // 3 "ya": is_active (kartu watchlist), sama dengan n_bars, dan lebih dari
      // 1.000 bar (dua terakhir dari kartu HargaRepository).
      expect(find.text('ya'), findsNWidgets(3));
    });
  });
}
