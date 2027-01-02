// Menu busur (BS1, BS2). Angka acuan: contoh/gerak.json.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/seluler/busur.dart';

const _contoh = 'docs/2026-12-25/hp-gerak-chat/contoh/gerak.json';

const _nama = ['Cari saham', 'Minta analisa', 'Tanya Claude'];

void main() {
  final isi = jsonDecode(File(_contoh).readAsStringSync()) as Map;

  test('letak butir sama dengan contoh/gerak.json (busur)', () {
    final daftar = (isi['busur'] as List).cast<Map<String, dynamic>>();
    expect(daftar, hasLength(sudutBusur.length));
    for (var i = 0; i < daftar.length; i++) {
      final b = daftar[i];
      expect(b['nama'], _nama[i]);
      expect(sudutBusur[i], b['sudut']);
      final (dx, dy) = posisiBusur(i);
      expect(dx, closeTo(b['dx'] as num, 0.01), reason: '$b');
      expect(dy, closeTo(b['dy'] as num, 0.01), reason: '$b');
    }
  });

  test('butir yang disorot sama dengan contoh/gerak.json (busur_kena)', () {
    final daftar = (isi['busur_kena'] as List).cast<Map<String, dynamic>>();
    expect(daftar, isNotEmpty);
    for (final b in daftar) {
      final i = busurKena(
        (b['x'] as num).toDouble(),
        (b['y'] as num).toDouble(),
      );
      expect(i == null ? null : _nama[i], b['kena'], reason: '$b');
    }
  });

  test('gerak butir: skala 0,3 ke 1, label menyusul, tirai 0,7', () {
    expect(skalaButirBusur(0), 0.3);
    expect(skalaButirBusur(1), 1);
    expect(skalaButirBusur(-1), 0.01);
    expect(opasitasButirBusur(0.5), closeTo(0.8, 1e-9));
    expect(opasitasButirBusur(1.2), 1);
    expect(opasitasLabelBusur(0.6), 0);
    expect(opasitasLabelBusur(0.8), closeTo(0.5, 1e-9));
    expect(opasitasLabelBusur(1), 1);
    expect(opasitasTiraiBusur(1.3), 0.7);
    expect(opasitasTiraiBusur(-0.2), 0);
  });
}
