import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/ui/komponen/zy_panel.dart';
import 'package:zystock/core/swing/jurnal/ringkasan_jurnal.dart';
import 'package:zystock/features/swing/jurnal/panel_kelompok_jurnal.dart';

import '../../../core/swing/jurnal/fixture_jurnal.dart';
import 'pasang_jurnal.dart';

void main() {
  testWidgets('DD14: judul panel Jurnal 35', (tester) async {
    await pasangJurnal(tester);
    final panel = tester.widgetList<ZyPanel>(find.byType(ZyPanel)).toList();
    expect(panel, isNotEmpty);
    for (final p in panel) {
      expect(p.tinggiJudul, 35, reason: p.judul);
    }
  });

  testWidgets('sub tab Jurnal: sumber, tag, banner, tile, dan tabel', (
    tester,
  ) async {
    await pasangJurnal(tester);
    expect(tester.takeException(), isNull);
    expect(find.text('Analisa'), findsWidgets);
    expect(find.text('HANYA BACA'), findsOneWidget);
    expect(find.text('Data nyata · -'), findsOneWidget);
    expect(find.textContaining('Contoh ilustrasi · 40'), findsOneWidget);
    expect(find.text('CONTOH ILUSTRASI'), findsOneWidget);
    expect(find.text('SAMPEL KECIL'), findsOneWidget);
    for (final judul in [
      'Analisa',
      'Berjalan',
      'TP1 tercapai',
      'TP2 tercapai',
      'Kena SL',
      'Terlewat',
      'Lainnya',
      'Win rate',
      'R rata-rata',
    ]) {
      expect(find.text(judul), findsWidgets, reason: judul);
    }
    expect(find.text('BELUM FINAL'), findsOneWidget);
    expect(find.text('Per arah'), findsOneWidget);
    expect(find.text('Per keyakinan Claude'), findsOneWidget);
    expect(find.text('5/5'), findsOneWidget);
  });

  testWidgets('lebar minimum 1264 tidak meluap', (tester) async {
    await pasangJurnal(tester, ukuran: const Size(1264, 640));
    expect(tester.takeException(), isNull);
  });

  group('sel tabel kelompok', () {
    test('jurnal kosong: semua "-"', () {
      final sel = selKelompok(RingkasanJurnal.dari(const []), adaData: false);
      expect(sel.toSet(), {'-'});
    });

    test('kelompok tanpa analisa: cacah 0, rasio "-"', () {
      final sel = selKelompok(RingkasanJurnal.dari(const []), adaData: true);
      expect(sel, ['0', '0', '0', '0', '0', '-', '-']);
    });

    test('belum satu pun dievaluasi: hanya n', () {
      final belum = fixtureJurnal().where((b) => b.status == null);
      final sel = selKelompok(RingkasanJurnal.dari(belum), adaData: true);
      expect(sel, ['2', '-', '-', '-', '-', '-', '-']);
    });

    test('angka Indonesia dan tanda bintang sampel kecil', () {
      final sel = selKelompok(
        RingkasanJurnal.dari(fixtureJurnal()),
        adaData: true,
      );
      expect(sel, ['32', '18', '8', '7', '3', '53,3%*', '▲ +0,73R*']);
    });
  });
}
