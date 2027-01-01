import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/bersama/data_status.dart' show waktuSekarangProvider;
import 'package:zystock/bersama/saham_terpilih.dart';
import 'package:zystock/core/seluler/riwayat_cari.dart';
import 'package:zystock/data/seluler/providers_seluler.dart';
import 'package:zystock/features/seluler/data_tab_ihsg.dart';
import 'package:zystock/features/seluler/dock_seluler.dart';
import 'package:zystock/features/seluler/lembar_cari.dart';

import 'pasang_seluler.dart';

final DateTime _sekarang = DateTime.utc(2026, 12, 11, 12);

class _RiwayatAwal extends RiwayatCariNotifier {
  @override
  RiwayatCari build() => const RiwayatCari()
      .tambah('BBCA', _sekarang.subtract(const Duration(days: 2)))
      .tambah('DOOH', _sekarang.subtract(const Duration(hours: 3)))
      .tambah('CUAN', _sekarang.subtract(const Duration(minutes: 5)));
}

Future<ProviderContainer> _bukaLembar(
  WidgetTester tester, {
  bool denganRiwayat = true,
}) async {
  await pasangSeluler(
    tester,
    overrides: [
      ...overridePenyimpanan(cache: null, pengaturan: null),
      waktuSekarangProvider.overrideWithValue(_sekarang),
      daftarWatchlist, // MD7
      kodeWatchlistSayaProvider.overrideWithValue(
        const AsyncData(['BBCA', 'CUAN', 'DOOH']),
      ),
      if (denganRiwayat) riwayatCariProvider.overrideWith(_RiwayatAwal.new),
    ],
  );
  final konteks = tester.element(find.byType(DockSeluler));
  final wadah = ProviderScope.containerOf(konteks);
  unawaited(bukaLembarCari(konteks));
  await tester.pumpAndSettle();
  return wadah;
}

void main() {
  testWidgets('kolom kosong: chip Watchlist saya lalu Terakhir dibuka', (
    tester,
  ) async {
    await _bukaLembar(tester);
    expect(find.text('Terakhir dibuka'), findsOneWidget);
    for (final k in ['BBCA', 'CUAN', 'DOOH']) {
      expect(find.bySemanticsLabel('Buka $k'), findsOneWidget);
    }
    // Terbaru di atas, dengan waktu relatif.
    expect(find.text('5 menit lalu'), findsOneWidget);
    expect(find.text('3 jam lalu'), findsOneWidget);
    expect(find.text('2 hari lalu'), findsOneWidget);
    final y = [
      for (final w in ['5 menit lalu', '3 jam lalu', '2 hari lalu'])
        tester.getTopLeft(find.text(w)).dy,
    ];
    expect(y, orderedEquals([...y]..sort()));
    expect(find.text('Hapus riwayat'), findsOneWidget);
  });

  testWidgets('ketuk chip memilih saham dan mencatatnya di riwayat', (
    tester,
  ) async {
    final wadah = await _bukaLembar(tester);
    await tester.tap(find.bySemanticsLabel('Buka DOOH'));
    await tester.pumpAndSettle();
    expect(wadah.read(sahamTerpilihProvider), 'DOOH');
    // DOOH sudah ada di riwayat: pindah ke atas, tidak menggandakan.
    expect(wadah.read(riwayatCariProvider).kode, ['DOOH', 'CUAN', 'BBCA']);
    expect(find.text('Terakhir dibuka'), findsNothing, reason: 'lembar tutup');
  });

  testWidgets('ketuk baris riwayat membuka saham itu', (tester) async {
    final wadah = await _bukaLembar(tester);
    await tester.tap(find.text('2 hari lalu'));
    await tester.pumpAndSettle();
    expect(wadah.read(sahamTerpilihProvider), 'BBCA');
    expect(wadah.read(riwayatCariProvider).kode.first, 'BBCA');
  });

  testWidgets('Hapus riwayat mengosongkan riwayat, chip tetap ada', (
    tester,
  ) async {
    final wadah = await _bukaLembar(tester);
    await tester.tap(find.text('Hapus riwayat'));
    await tester.pumpAndSettle();
    expect(wadah.read(riwayatCariProvider).kosong, isTrue);
    expect(find.text('Belum ada saham yang dibuka.'), findsOneWidget);
    expect(find.text('Hapus riwayat'), findsNothing);
    expect(find.bySemanticsLabel('Buka BBCA'), findsOneWidget);
  });

  testWidgets('riwayat kosong: keterangan, bukan bagian hilang', (
    tester,
  ) async {
    await _bukaLembar(tester, denganRiwayat: false);
    expect(find.text('Terakhir dibuka'), findsOneWidget);
    expect(find.text('Belum ada saham yang dibuka.'), findsOneWidget);
  });

  testWidgets('mengetik menyembunyikan chip dan riwayat', (tester) async {
    await _bukaLembar(tester);
    await tester.enterText(find.byType(TextField), 'BB');
    await tester.pumpAndSettle();
    expect(find.text('Terakhir dibuka'), findsNothing);
    expect(find.bySemanticsLabel('Buka BBCA'), findsNothing);
    expect(find.text('Hapus riwayat'), findsNothing);
  });

  testWidgets('saham yang dibuka dari mana pun masuk riwayat, batas 5', (
    tester,
  ) async {
    final wadah = await _bukaLembar(tester, denganRiwayat: false);
    final pilih = wadah.read(sahamTerpilihProvider.notifier);
    for (final k in ['AAAA', 'BBBB', 'CCCC', 'DDDD', 'EEEE', 'FFFF']) {
      pilih.pilih(k);
    }
    pilih.pilih('^JKSE'); // indeks tidak dicatat
    expect(wadah.read(riwayatCariProvider).kode, [
      'FFFF',
      'EEEE',
      'DDDD',
      'CCCC',
      'BBBB',
    ]);
  });
}
