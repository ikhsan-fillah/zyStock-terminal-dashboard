import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/swing/status_sentuh.dart';
import 'package:zystock/data/models/swing_analisa.dart';
import 'package:zystock/data/models/swing_status.dart';
import 'package:zystock/features/seluler/data_analisa_hp.dart';
import 'package:zystock/features/seluler/dock_seluler.dart';
import 'package:zystock/features/seluler/layar_analisa_seluler.dart';
import 'package:zystock/features/swing/data_swing.dart';

import 'pasang_seluler.dart';

SwingAnalisa _analisa(String id, String kode) => SwingAnalisa(
  id: id,
  ticker: kode,
  tanggal: DateTime.utc(2026, 11, 10),
  arah: ArahSwing.naik,
  zonaBawah: 98,
  zonaAtas: 100,
  sl: 94,
  tp1: 106,
  tp2: 112,
  keyakinan: 3,
  argumen: [ArgumenSwing(SumberArgumen.teknikal, 'Argumen $id')],
  syaratBatal: 'Syarat batal $id',
);

SwingStatus _status(SwingAnalisa a, StatusSentuh s) => SwingStatus(
  swingId: a.id!,
  ticker: a.ticker,
  tanggalAcuan: a.tanggal,
  status: s,
  mendekatiLevel: false,
  dievaluasiPada: DateTime.utc(2026, 11, 17, 14, 30),
);

/// Satu saham per huruf: 'AAAA', 'BBBB', ...
List<SwingAnalisa> _banyak(int n) => [
  for (var i = 0; i < n; i++)
    _analisa('id$i', String.fromCharCodes(List.filled(4, 65 + i))),
];

ProviderContainer _wadah({
  required List<SwingAnalisa> semua,
  required Future<List<SwingStatus>> Function() status,
}) {
  final w = ProviderContainer(
    overrides: [
      swingSemuaProvider.overrideWithValue(AsyncData(semua)),
      swingStatusDasarProvider.overrideWith((ref) => status()),
    ],
  );
  addTearDown(w.dispose);
  return w;
}

Future<int?> _lencana(ProviderContainer w, {bool tunggu = true}) async {
  if (tunggu) {
    await w
        .read(swingStatusDasarProvider.future)
        .catchError((_) => <SwingStatus>[]);
  }
  return w.read(lencanaAnalisaProvider);
}

void main() {
  group('jumlah badge dari status swing', () {
    test('0: tidak ada yang menuntut keputusan', () async {
      final semua = _banyak(2);
      final w = _wadah(
        semua: semua,
        status: () async => [
          _status(semua[0], StatusSentuh.menungguEntry),
          _status(semua[1], StatusSentuh.entryTersentuh),
        ],
      );
      expect(await _lencana(w), 0);
    });

    test('1: satu analisa menuntut keputusan', () async {
      final semua = _banyak(3);
      final w = _wadah(
        semua: semua,
        status: () async => [
          _status(semua[0], StatusSentuh.menungguEntry),
          _status(semua[1], StatusSentuh.kedaluwarsa),
          _status(semua[2], StatusSentuh.entryTersentuh),
        ],
      );
      expect(await _lencana(w), 1);
    });

    test('10: jumlah sebenarnya; "9+" hanya di tampilan', () async {
      final semua = _banyak(10);
      final w = _wadah(
        semua: semua,
        status: () async => [
          for (final a in semua) _status(a, StatusSentuh.ambigu),
        ],
      );
      expect(await _lencana(w), 10);
    });

    test('status belum terambil: null (bukan 0)', () async {
      final semua = _banyak(2);
      final w = _wadah(
        semua: semua,
        status: () => Completer<List<SwingStatus>>().future,
      );
      expect(await _lencana(w, tunggu: false), isNull);
    });

    test('status gagal dibaca: null (bukan 0)', () async {
      final semua = _banyak(2);
      final w = _wadah(
        semua: semua,
        status: () async => throw StateError('gagal'),
      );
      w.listen(swingStatusDasarProvider, (_, _) {});
      expect(await _lencana(w), isNull);
    });

    test('analisa tanpa baris status tidak dihitung', () async {
      final semua = _banyak(2);
      final w = _wadah(
        semua: semua,
        status: () async => [_status(semua[0], StatusSentuh.ambigu)],
      );
      expect(await _lencana(w), 1);
    });
  });

  group('badge di dock', () {
    // Semantik dimatikan di akhir tiap uji (bukan lewat addTearDown, yang
    // berjalan setelah pemeriksaan akhir uji).
    Future<void> pasangDock(WidgetTester tester, int? jumlah) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Center(
              child: SizedBox(
                width: 360,
                child: DockSeluler(
                  aktif: 0,
                  onPilih: (_) {},
                  perluKeputusanAnalisa: jumlah,
                ),
              ),
            ),
          ),
        ),
      );
    }

    testWidgets('null dan 0: tanpa badge, label tab tetap "Analisa"', (
      tester,
    ) async {
      final semantik = tester.ensureSemantics();
      for (final j in <int?>[null, 0]) {
        await pasangDock(tester, j);
        expect(find.text('0'), findsNothing);
        expect(find.bySemanticsLabel('Analisa'), findsOneWidget);
      }
      semantik.dispose();
    });

    testWidgets('1: badge "1" dan label membacakan jumlahnya', (tester) async {
      final semantik = tester.ensureSemantics();
      await pasangDock(tester, 1);
      expect(find.text('1'), findsOneWidget);
      expect(
        find.bySemanticsLabel('Analisa, 1 perlu keputusan'),
        findsOneWidget,
      );
      semantik.dispose();
    });

    testWidgets('10: badge "9+" tetapi label menyebut 10', (tester) async {
      final semantik = tester.ensureSemantics();
      await pasangDock(tester, 10);
      expect(find.text('9+'), findsOneWidget);
      expect(find.text('10'), findsNothing);
      expect(
        find.bySemanticsLabel('Analisa, 10 perlu keputusan'),
        findsOneWidget,
      );
      semantik.dispose();
    });

    testWidgets('tab lain tidak berbadge', (tester) async {
      final semantik = tester.ensureSemantics();
      await pasangDock(tester, 3);
      expect(find.bySemanticsLabel('IHSG'), findsOneWidget);
      expect(find.bySemanticsLabel('Detail'), findsOneWidget);
      expect(find.text('3'), findsOneWidget);
      semantik.dispose();
    });
  });

  testWidgets('di app: badge sama dengan jumlah "Perlu keputusan" di tab', (
    tester,
  ) async {
    final semua = _banyak(3);
    await pasangSeluler(
      tester,
      overrides: [
        swingSemuaProvider.overrideWithValue(AsyncData(semua)),
        swingStatusDasarProvider.overrideWith(
          (ref) async => [
            _status(semua[0], StatusSentuh.ambigu),
            _status(semua[1], StatusSentuh.kedaluwarsa),
            _status(semua[2], StatusSentuh.menungguEntry),
          ],
        ),
      ],
    );
    await tester.pumpAndSettle();
    expect(find.text('2'), findsOneWidget);
    await tester.tap(tombolTab('Analisa, 2 perlu keputusan'));
    await tester.pumpAndSettle();
    expect(find.byType(LayarAnalisaSeluler), findsOneWidget);
  });
}
