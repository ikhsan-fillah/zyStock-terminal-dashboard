// Keadaan pertama kali (artboard 2): belum ada saham berbintang. Diuji di
// app lengkap supaya tombolnya benar-benar berpindah halaman.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/bersama/saham_terpilih.dart';
import 'package:zystock/data/models/freshness_row.dart';
import 'package:zystock/data/models/price_bar.dart';
import 'package:zystock/data/repositories/harga_repository.dart';
import 'package:zystock/data/repositories/harga_repository_contoh.dart';
import 'package:zystock/data/repositories/providers.dart';
import 'package:zystock/data/repositories/watchlist_repository_contoh.dart';
import 'package:zystock/features/seluler/layar_detail_seluler.dart';
import 'package:zystock/features/seluler/layar_ihsg_seluler.dart';
import 'package:zystock/features/seluler/layar_peta_panas.dart';
import 'package:zystock/features/seluler/lembar_cari.dart';
import 'package:zystock/features/seluler/panel_peta_panas_ihsg.dart';

import 'pasang_seluler.dart';

const _judul = 'Watchlist masih kosong';

/// Pemeriksaan satu bar (dipakai lembar Cari) ditahan sampai [tahan] selesai.
class _HargaLambat implements HargaRepository {
  final tahan = Completer<void>();
  final _asli = const HargaRepositoryContoh();

  @override
  Future<List<PriceBar>> bar(String ticker, {int jumlah = 1300}) async {
    if (jumlah == 1) await tahan.future;
    return _asli.bar(ticker, jumlah: jumlah);
  }

  @override
  Future<FreshnessRow?> kesegaran(String ticker) => _asli.kesegaran(ticker);
}

/// WL15. Watchlist contoh bawaan tidak membintangi saham apa pun, jadi bagian
/// "Watchlist saya" kosong walau daftar sahamnya berisi.
Future<void> _pasang(
  WidgetTester tester, {
  Size ukuran = const Size(360, 2400),
  double skala = 1,
  HargaRepository? harga,
}) => pasangSeluler(
  tester,
  ukuran: ukuran,
  skalaTeks: skala,
  overrides: [
    daftarWatchlist, // MD1
    watchlistRepositoryProvider.overrideWithValue(WatchlistRepositoryContoh()),
    if (harga != null) hargaRepositoryProvider.overrideWithValue(harga),
  ],
);

Future<void> _tekan(WidgetTester tester, String label) async {
  final tombol = find.bySemanticsLabel(label);
  await tester.ensureVisible(tombol);
  await tester.pumpAndSettle();
  await tester.tap(tombol);
  await tester.pumpAndSettle();
}

ProviderContainer _wadah(WidgetTester tester) =>
    ProviderScope.containerOf(tester.element(find.byType(Navigator).first));

void main() {
  testWidgets('tampil di atas Peta panas, tanpa tombol tambah atau hapus', (
    tester,
  ) async {
    final semantik = tester.ensureSemantics();
    await _pasang(tester);

    expect(find.text(_judul), findsOneWidget);
    expect(
      find.textContaining('dengan bintang di app desktop'),
      findsOneWidget,
    );
    expect(find.bySemanticsLabel('Buka Cari'), findsOneWidget);
    expect(find.bySemanticsLabel('Buka Peta panas'), findsOneWidget);
    // Label tombol diawali kata kerjanya; kalimat penjelas tidak dihitung.
    expect(
      find.bySemanticsLabel(RegExp('^(tambah|hapus)', caseSensitive: false)),
      findsNothing,
    );
    expect(
      tester.getRect(find.text(_judul)).bottom,
      lessThan(tester.getRect(find.byType(BagianPetaPanas)).top),
    );
    semantik.dispose();
  });

  testWidgets('tidak tampil bila sudah ada saham berbintang', (tester) async {
    await pasangSeluler(
      tester,
      ukuran: const Size(360, 2400),
      overrides: [daftarWatchlist],
    );

    // Kontrol positif: bagiannya memang tampil dan berisi.
    // MD1, MD8: judul bagian dan jumlah di segmen.
    expect(find.text('Daftar saham'), findsOneWidget);
    expect(
      find.textContaining(RegExp(r'^Watchlist [1-9]\d*$')),
      findsOneWidget,
    );
    expect(find.text(_judul), findsNothing);
    expect(find.text('Buka Cari'), findsNothing);
    expect(find.text('Buka Peta panas'), findsNothing);
  });

  testWidgets('Buka Cari: lembar Cari, memilih saham membuka Detail', (
    tester,
  ) async {
    await _pasang(tester);
    await _tekan(tester, 'Buka Cari');
    expect(find.byType(LembarCari), findsOneWidget);

    final baris = find.descendant(
      of: find.byType(LembarCari),
      matching: find.text('TLKM'),
    );
    await tester.scrollUntilVisible(
      baris,
      200,
      scrollable: find
          .descendant(
            of: find.byType(LembarCari),
            matching: find.byType(Scrollable),
          )
          .last,
    );
    await tester.tap(baris.first);
    await tester.pumpAndSettle();

    expect(find.byType(LembarCari), findsNothing);
    expect(find.byType(LayarDetailSeluler), findsOneWidget);
    expect(_wadah(tester).read(sahamTerpilihProvider), 'TLKM');
  });

  testWidgets('Buka Cari lalu ditutup: tetap di IHSG', (tester) async {
    await _pasang(tester);
    await _tekan(tester, 'Buka Cari');
    await _tekan(tester, 'Tutup');

    expect(find.byType(LembarCari), findsNothing);
    expect(find.byType(LayarIhsgSeluler), findsOneWidget);
    expect(find.byType(LayarDetailSeluler), findsNothing);
  });

  testWidgets('lembar ditutup saat kode masih diperiksa: jawaban telat '
      'diabaikan', (tester) async {
    final harga = _HargaLambat();
    await _pasang(tester, harga: harga);
    final sebelum = _wadah(tester).read(sahamTerpilihProvider);
    await _tekan(tester, 'Buka Cari');
    await tester.enterText(find.byType(TextField), 'BBRI');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pump();

    await tester.tap(find.bySemanticsLabel('Tutup'));
    // Jawaban datang selagi lembar masih beranimasi menutup.
    await tester.pump(const Duration(milliseconds: 30));
    harga.tahan.complete();
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.byType(LembarCari), findsNothing);
    expect(find.byType(LayarIhsgSeluler), findsOneWidget);
    expect(_wadah(tester).read(sahamTerpilihProvider), sebelum);
  });

  testWidgets('Buka Peta panas: ke halaman peta', (tester) async {
    await _pasang(tester);
    await _tekan(tester, 'Buka Peta panas');

    expect(find.byType(LayarPetaPanas), findsOneWidget);
  });

  testWidgets('muat di 360 dp, teks 2x', (tester) async {
    await _pasang(tester, ukuran: const Size(360, 9000), skala: 2);

    expect(find.text(_judul), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
