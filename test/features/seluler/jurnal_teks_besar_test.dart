// Jurnal pada teks 2x: potongan dan tumpukan yang tidak memicu galat overflow.
// Memakai fonta HP asli, karena hasilnya bergantung pada lebar huruf.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/swing/istilah_swing.dart';
import 'package:zystock/core/swing/jurnal/baris_jurnal.dart';
import 'package:zystock/core/swing/jurnal/ringkasan_jurnal.dart';
import 'package:zystock/core/swing/status_sentuh.dart';
import 'package:zystock/features/seluler/ringkasan_jurnal_hp.dart';
import 'package:zystock/features/seluler/router_seluler.dart';
import 'package:zystock/features/swing/jurnal/data_jurnal.dart';
import 'package:zystock/ui/tema_seluler/komponen_seluler.dart';

import 'pasang_seluler.dart';

Future<void> _muat(String keluarga, String berkas) async {
  final bytes = await File('assets/fonts/seluler/$berkas').readAsBytes();
  await (FontLoader(
    keluarga,
  )..addFont(Future.value(ByteData.view(bytes.buffer)))).load();
}

final _acuan = DateTime.utc(2026, 11, 17);

BarisJurnal _baris(StatusSentuh status, int hariLalu) {
  final tanggal = _acuan.subtract(Duration(days: hariLalu));
  final kena = tanggal.add(const Duration(days: 2));
  return BarisJurnal.susun(
    ticker: 'BBCA',
    tanggal: tanggal,
    hariAcuan: _acuan,
    id: 'BBCA-$hariLalu',
    arah: ArahSwing.naik,
    keyakinan: 3,
    zonaBawah: 98,
    zonaAtas: 102,
    sl: 90,
    tp1: 120,
    tp2: 130,
    status: status,
    entryTanggal: kena,
    tp1Tanggal: null,
    tp2Tanggal: status == StatusSentuh.tp2Tersentuh ? kena : null,
    slTanggal: status == StatusSentuh.slTersentuh ? kena : null,
  );
}

/// [menang] TP2 dan [kalah] SL.
List<BarisJurnal> _hasil(int menang, int kalah) => [
  for (var i = 0; i < menang + kalah; i++)
    _baris(
      i < menang ? StatusSentuh.tp2Tersentuh : StatusSentuh.slTersentuh,
      3 + i,
    ),
];

Future<void> _buka(
  WidgetTester tester,
  List<BarisJurnal> baris, {
  double skala = 2,
}) async {
  await pasangSeluler(
    tester,
    ukuran: const Size(360, 16000),
    skalaTeks: skala,
    overrides: [
      jurnalProvider.overrideWithValue(
        AsyncData(
          DataJurnal(
            baris: baris,
            hariAcuan: _acuan,
            contoh: false,
            evaluasiBasi: false,
            evaluasiTerakhir: DateTime.utc(2026, 11, 16, 14),
          ),
        ),
      ),
    ],
  );
  ProviderScope.containerOf(
    tester.element(find.byType(Navigator).first),
  ).read(routerSelulerProvider).go('/analisa');
  await tester.pumpAndSettle();
  await tester.tap(find.bySemanticsLabel('Segmen Jurnal'));
  await tester.pumpAndSettle();
}

Finder _diPetak(String teks) =>
    find.descendant(of: find.byType(PetakWinRate), matching: find.text(teks));

void main() {
  setUpAll(() async {
    await _muat('PlusJakartaSans', 'PlusJakartaSans-Variable.ttf');
    await _muat('BricolageGrotesque', 'BricolageGrotesque-Variable.ttf');
  });

  for (final skala in const [1.0, 2.0]) {
    testWidgets('skala Wilson: "0" dan "100" tidak menimpa angka batas, teks '
        '${skala}x', (tester) async {
      for (final (menang, kalah) in const [
        (6, 5),
        (9, 2),
        (2, 9),
        (11, 0),
        (0, 11),
      ]) {
        final baris = _hasil(menang, kalah);
        await _buka(tester, baris, skala: skala);
        final selang = RingkasanJurnal.dari(baris).selang!;
        final bawah = tester.getRect(
          _diPetak('${(selang.bawah * 100).round()}%'),
        );
        final atas = tester.getRect(
          _diPetak('${(selang.atas * 100).round()}%'),
        );
        final alasan = '$menang menang, $kalah kalah';
        if (_diPetak('0').evaluate().isNotEmpty) {
          expect(
            tester.getRect(_diPetak('0')).right,
            lessThanOrEqualTo(bawah.left),
            reason: alasan,
          );
        }
        if (_diPetak('100').evaluate().isNotEmpty) {
          expect(
            tester.getRect(_diPetak('100')).left,
            greaterThanOrEqualTo(atas.right),
            reason: alasan,
          );
        }
        await tester.pumpWidget(const SizedBox());
      }
    });
  }

  testWidgets('skala Wilson: "0" dan "100" tetap ditulis bila ada tempat', (
    tester,
  ) async {
    await _buka(tester, _hasil(6, 5), skala: 1);
    expect(_diPetak('0'), findsOneWidget);
    expect(_diPetak('100'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());

    await _buka(tester, _hasil(2, 9));
    expect(_diPetak('100'), findsOneWidget);
  });

  testWidgets('chip panjang yang melipat tidak terpotong lengkung pil', (
    tester,
  ) async {
    const label = 'Batal / kedaluwarsa / ambigu';
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 328,
              child: Wrap(
                children: [
                  ChipPil(label: label, terpilih: false, onTekan: () {}),
                ],
              ),
            ),
          ),
        ),
      ),
    );

    final bentuk = tester
        .widget<Material>(
          find.descendant(
            of: find.byType(ChipPil),
            matching: find.byType(Material),
          ),
        )
        .shape!;
    final jalur = bentuk.getOuterPath(tester.getRect(find.byType(ChipPil)));
    final teks = tester.getRect(find.text(label));
    final baris = teks.height / 3;
    expect(baris, greaterThan(40), reason: 'harus melipat tiga baris di 2x');
    // Tepi kiri huruf pada baris pertama dan terakhir.
    for (final y in [teks.top + baris * 0.3, teks.bottom - baris * 0.3]) {
      expect(jalur.contains(Offset(teks.left, y)), isTrue, reason: 'y=$y');
    }
  });
}
