// M6: tanda BUY SELL di chart HP (MT6, MT10) dan susunan yang dipakai bersama.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/buy_sell/titik_balik.dart';
import 'package:zystock/features/detail/buy_sell/susunan_tanda.dart';
import 'package:zystock/features/seluler/tanda_chart.dart';

DataTanda tanda(SisiTitik s, int hari) => DataTanda(
  jenis: JenisTanda.pasti,
  sisi: s,
  tanggal: DateTime.utc(2026, 12, hari),
  harga: 6000,
);

KotakTandaHp kotak(DataTanda? t, Offset pusat) => (
  kotak: Rect.fromCenter(center: pusat, width: 40, height: 18),
  kolom: 0,
  tanda: t,
  teks: t?.teks ?? 'S',
  atas: false,
);

void main() {
  final a = tanda(SisiTitik.buy, 1), b = tanda(SisiTitik.sell, 2);

  test('MT6: area sentuh 44 x 44, di luar itu tidak kena', () {
    final k = [kotak(a, const Offset(100, 100))];
    expect(tandaDiHp(k, const Offset(100, 121)), a);
    expect(tandaDiHp(k, const Offset(100, 123)), isNull);
    expect(tandaDiHp(k, const Offset(123, 100)), isNull);
  });

  test('MT10: bertumpuk, pusat terdekat menang', () {
    final k = [
      kotak(a, const Offset(100, 100)),
      kotak(b, const Offset(120, 100)),
    ];
    expect(tandaDiHp(k, const Offset(108, 100)), a);
    expect(tandaDiHp(k, const Offset(113, 100)), b);
  });

  test('label Saham terkuat tidak bisa diketuk', () {
    expect(
      tandaDiHp([kotak(null, const Offset(10, 10))], const Offset(10, 10)),
      isNull,
    );
  });

  test('MT3: teks tanda menurut jenisnya', () {
    expect(a.teks, 'BUY');
    expect(
      DataTanda(
        jenis: JenisTanda.gugur,
        sisi: SisiTitik.sell,
        tanggal: DateTime.utc(2026, 12, 2),
        harga: 1,
      ).teks,
      '✕ SELL',
    );
    expect(kunciTanda(a), isNot(kunciTanda(b)));
  });
}
