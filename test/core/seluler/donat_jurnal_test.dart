// G10: hitungan donat Jurnal (DN1 sampai DN5).
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/seluler/donat_jurnal.dart';
import 'package:zystock/core/swing/jurnal/baris_jurnal.dart';
import 'package:zystock/core/swing/jurnal/ringkasan_jurnal.dart';
import 'package:zystock/core/swing/status_sentuh.dart';

RingkasanJurnal _ringkasan(Map<StatusSentuh?, int> cacah) =>
    RingkasanJurnal.dari([
      for (final MapEntry(key: s, value: n) in cacah.entries)
        for (var i = 0; i < n; i++)
          BarisJurnal.susun(
            ticker: 'AAAA',
            tanggal: DateTime(2026, 12, 1),
            hariAcuan: DateTime(2026, 12, 23),
            status: s,
          ),
    ]);

void main() {
  final contoh =
      (jsonDecode(
                File('docs/2026-12-25/hp-gerak-chat/contoh/gerak.json')
                    .readAsStringSync(),
              )['donat']
              as List)
          .cast<Map<String, Object?>>();

  final lengkap = _ringkasan({
    StatusSentuh.tp1Tersentuh: 5,
    StatusSentuh.tp2Tersentuh: 3,
    StatusSentuh.slTersentuh: 6,
    StatusSentuh.batalSebelumEntry: 3,
    StatusSentuh.terlewat: 2,
    StatusSentuh.kedaluwarsa: 2,
    // Yang belum selesai tidak ikut.
    StatusSentuh.menungguEntry: 4,
    StatusSentuh.entryTersentuh: 1,
    null: 2,
  });

  test('sama dengan contoh/gerak.json', () {
    final iris = irisanDonat(lengkap);
    expect(iris, hasLength(contoh.length));
    for (final (i, c) in contoh.indexed) {
      expect(iris[i].jenis.nama, c['nama']);
      expect(iris[i].jumlah, c['jumlah']);
      expect(iris[i].dari, closeTo(c['dari']! as num, 0.01));
      expect(iris[i].sampai, closeTo(c['sampai']! as num, 0.01));
      expect(iris[i].persen, c['persen']);
    }
    expect(iris.fold(0, (a, b) => a + b.jumlah), 21);
  });

  test('tanpa analisa selesai: tidak ada irisan', () {
    expect(irisanDonat(_ringkasan({StatusSentuh.menungguEntry: 3})), isEmpty);
  });

  test('irisan di bawah jari', () {
    final iris = irisanDonat(lengkap);
    const lebar = 260.0;
    int? di(double derajat, [double r = 90]) => irisDiSudut(
      iris,
      r * math.cos(derajat * math.pi / 180),
      r * math.sin(derajat * math.pi / 180),
      lebar,
    );
    expect(di(-89), 0);
    expect(di(90), 1);
    expect(di(180), 2);
    // Melewati titik atas: dari Kedaluwarsa kembali ke TP kena.
    expect(di(-91), 4);
    expect(di(269), 4);
    // Terlalu dekat pusat: diabaikan.
    expect(di(90, lebar * 0.16 - 1), isNull);
  });

  test('pilihan yang jadi nol pindah ke irisan pertama yang berisi', () {
    final iris = irisanDonat(_ringkasan({StatusSentuh.slTersentuh: 2}));
    expect(pilihanSah(iris, 1), 1);
    expect(pilihanSah(iris, 0), 1);
    expect(pilihanSah(iris, null), 1);
    expect(iris[1].dari, closeTo(-90, 0.01));
    expect(iris[1].sampai, closeTo(270, 0.01));
    expect(pilihanSah(const [], 0), isNull);
  });
}
