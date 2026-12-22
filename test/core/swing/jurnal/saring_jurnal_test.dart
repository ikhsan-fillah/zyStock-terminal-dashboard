import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/swing/istilah_swing.dart';
import 'package:zystock/core/swing/jurnal/saring_jurnal.dart';

import 'fixture_jurnal.dart';

void main() {
  final baris = fixtureJurnal();
  List<String> kode(SaringJurnal s, [UrutJurnal u = const UrutJurnal()]) => [
    for (final b in saringDanUrut(baris, s, u)) b.ticker,
  ];

  test('tanpa saringan memuat semua', () {
    expect(kode(const SaringJurnal()).length, baris.length);
  });

  test('saringan status mengikuti kelompok', () {
    int n(SaringStatus s) => kode(SaringJurnal(status: s)).length;
    expect(n(SaringStatus.berjalan), 5);
    expect(n(SaringStatus.tp), 8);
    expect(n(SaringStatus.sl), 7);
    expect(n(SaringStatus.terlewat), 3);
    expect(n(SaringStatus.lain), 6);
  });

  test('arah, umur, dan awalan kode bisa digabung', () {
    expect(kode(const SaringJurnal(arah: ArahSwing.naik)).length, 7);
    expect(kode(const SaringJurnal(umurMaks: 5)), isEmpty);
    expect(kode(const SaringJurnal(umurMaks: 20)).length, baris.length - 1);
    expect(kode(const SaringJurnal(kode: 'aa')), ['AAAA']);
    expect(
      kode(
        const SaringJurnal(arah: ArahSwing.turun, status: SaringStatus.sl),
      ).length,
      7,
    );
  });

  test('bawaan: tanggal terbaru dulu', () {
    final d = saringDanUrut(baris, const SaringJurnal(), const UrutJurnal());
    for (var i = 1; i < d.length; i++) {
      expect(d[i].tanggal.isAfter(d[i - 1].tanggal), isFalse);
    }
  });

  test('urut R: nilai kosong selalu di bawah', () {
    for (final naik in [true, false]) {
      final d = saringDanUrut(
        baris,
        const SaringJurnal(),
        UrutJurnal(kolom: KolomUrutJurnal.r, naik: naik),
      );
      expect(d.take(13).every((b) => b.r != null), isTrue);
      expect(d.skip(13).every((b) => b.r == null), isTrue);
      expect(d.first.r, naik ? -1 : 3.5);
    }
  });

  test('klik judul kolom', () {
    var u = const UrutJurnal();
    u = u.klik(KolomUrutJurnal.tanggal);
    expect((u.kolom, u.naik), (KolomUrutJurnal.tanggal, true));
    u = u.klik(KolomUrutJurnal.kode);
    expect((u.kolom, u.naik), (KolomUrutJurnal.kode, true));
    u = u.klik(KolomUrutJurnal.r);
    expect((u.kolom, u.naik), (KolomUrutJurnal.r, false));
  });

  test('sedang berjalan: menunggu, entry, TP1, tertua dulu', () {
    final d = sedangBerjalan(baris);
    expect(d.length, 8);
    expect(d.first.ticker, 'RRRR');
  });
}
