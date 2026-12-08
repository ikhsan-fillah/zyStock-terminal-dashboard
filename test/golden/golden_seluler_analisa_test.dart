// Golden tab Analisa dan Rincian HP, dengan isi mirip artboard 4 dan 6.
// Semua angka dan kode di sini data contoh.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/bersama/data_status.dart' show waktuSekarangProvider;
import 'package:zystock/core/data_contoh/bar_contoh.dart';
import 'package:zystock/core/swing/status_sentuh.dart';
import 'package:zystock/data/models/swing_analisa.dart';
import 'package:zystock/data/models/swing_status.dart';
import 'package:zystock/data/repositories/providers.dart';
import 'package:zystock/data/repositories/swing_repository.dart';
import 'package:zystock/features/seluler/app_seluler.dart';
import 'package:zystock/features/seluler/router_seluler.dart';

import '../features/seluler/pasang_seluler.dart';

final _bar = buatBarContoh('BBCA');
DateTime _hari(int n) => _bar[_bar.length - 1 - n].tanggal;
final double _tutup = _bar.last.close;
double _kali(double x) => (_tutup * x / 25).round() * 25;

SwingAnalisa _lain(String id, String kode, int umur, {double? batal}) =>
    SwingAnalisa(
      id: id,
      ticker: kode,
      tanggal: _hari(umur),
      arah: ArahSwing.turun,
      levelBatal: batal,
      keyakinan: 2,
    );

final _bbca = SwingAnalisa(
  id: 'a1',
  ticker: 'BBCA',
  tanggal: _hari(7),
  arah: ArahSwing.naik,
  menggantikanId: 'a0',
  zonaBawah: _kali(0.91),
  zonaAtas: _kali(0.93),
  sl: _kali(0.88),
  tp1: _kali(1.016),
  tp2: _kali(1.06),
  keyakinan: 3,
  argumen: const [
    ArgumenSwing(
      SumberArgumen.teknikal,
      'Contoh teks argumen: tutup di atas MA20, dan MA20 lebih tinggi '
      'daripada lima bar sebelumnya.',
    ),
    ArgumenSwing(SumberArgumen.konteks, 'Zona entry di area support lama.'),
  ],
  syaratBatal:
      'Tutup harian di bawah SL setelah entry, atau di bawah zona sebelum '
      'entry.',
);

final _semua = [
  _lain('m1', 'MMIX', 3, batal: 330),
  _lain('c1', 'COCO', 4),
  _lain('b1', 'CBRE', 12),
  _bbca,
  SwingAnalisa(
    id: 'a0',
    ticker: 'BBCA',
    tanggal: _hari(40),
    arah: ArahSwing.naik,
    hasil: HasilSwing.tp1,
    keyakinan: 4,
  ),
];

SwingStatus _status(
  String id,
  String kode,
  StatusSentuh s, {
  bool mendekati = false,
  DateTime? entry,
  DateTime? tp1,
  DateTime? batal,
}) => SwingStatus(
  swingId: id,
  ticker: kode,
  tanggalAcuan: _hari(7),
  status: s,
  entryTanggal: entry,
  tp1Tanggal: tp1,
  batalTanggal: batal,
  mendekatiLevel: mendekati,
  dievaluasiPada: DateTime.utc(
    _bar.last.tanggal.year,
    _bar.last.tanggal.month,
    _bar.last.tanggal.day,
    14,
    30,
  ),
);

class _Swing implements SwingRepository {
  @override
  Future<List<SwingAnalisa>> semua({int batas = 200}) async => _semua;

  @override
  Future<List<SwingStatus>> statusSemua() async => [
    _status('m1', 'MMIX', StatusSentuh.batalSebelumEntry, batal: _hari(1)),
    _status('c1', 'COCO', StatusSentuh.terlewat, tp1: _hari(2)),
    _status('b1', 'CBRE', StatusSentuh.kedaluwarsa),
    _status(
      'a1',
      'BBCA',
      StatusSentuh.entryTersentuh,
      mendekati: true,
      entry: _hari(5),
    ),
  ];
}

Future<void> _muatFontaHp(String keluarga, String berkas) async {
  final isi = File('assets/fonts/seluler/$berkas').readAsBytesSync();
  await (FontLoader(
    keluarga,
  )..addFont(Future.value(ByteData.sublistView(isi)))).load();
}

Future<void> _buka(WidgetTester tester, Size ukuran, String lokasi) async {
  await pasangSeluler(
    tester,
    ukuran: ukuran,
    overrides: [
      waktuSekarangProvider.overrideWith(
        (ref) => DateTime.utc(2026, 11, 17, 15),
      ),
      swingRepositoryProvider.overrideWithValue(_Swing()),
    ],
  );
  ProviderScope.containerOf(tester.element(find.byType(Navigator).first))
      .read(routerSelulerProvider)
      .go(lokasi);
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(() async {
    await _muatFontaHp('BricolageGrotesque', 'BricolageGrotesque-Variable.ttf');
    await _muatFontaHp('PlusJakartaSans', 'PlusJakartaSans-Variable.ttf');
  });

  testWidgets('golden tab Analisa HP', (tester) async {
    await _buka(tester, const Size(390, 1500), '/analisa');
    await expectLater(
      find.byType(ZyStockSeluler),
      matchesGoldenFile('goldens/seluler_analisa_390.png'),
    );
  });

  testWidgets('golden Rincian analisa HP', (tester) async {
    await _buka(tester, const Size(390, 3500), '/analisa?kode=BBCA');
    await expectLater(
      find.byType(ZyStockSeluler),
      matchesGoldenFile('goldens/seluler_rincian_390.png'),
    );
  });

  testWidgets('golden chart swing layar penuh dari Rincian', (tester) async {
    await _buka(tester, const Size(844, 390), '/analisa?kode=BBCA');
    final tombol = find.bySemanticsLabel('Chart layar penuh');
    await tester.scrollUntilVisible(
      tombol,
      100,
      scrollable: find.byType(Scrollable).first,
    );
    await Scrollable.ensureVisible(tester.element(tombol), alignment: 0.3);
    await tester.pumpAndSettle();
    await tester.tap(tombol);
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(ZyStockSeluler),
      matchesGoldenFile('goldens/seluler_chart_swing_844.png'),
    );
  });

  testWidgets('golden segmen Jurnal HP', (tester) async {
    await _buka(tester, const Size(390, 5600), '/analisa');
    await tester.tap(find.bySemanticsLabel('Segmen Jurnal'));
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(ZyStockSeluler),
      matchesGoldenFile('goldens/seluler_jurnal_390.png'),
    );
  });
}
