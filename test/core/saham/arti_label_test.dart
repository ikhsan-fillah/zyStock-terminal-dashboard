// Teks Arti label (DD45, DD46, DD48) disamakan dengan berkas ukuran 04*.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/saham/arti_label.dart';

/// Semua teks berkutip di berkas ukuran [nama], berurutan.
List<String> _teksUkuran(String nama, {String paket = '12-28/desain-desktop'}) {
  final pola = RegExp(r'"(.*)" · ');
  return [
    for (final baris in File(
      'docs/2026-$paket/ukuran/$nama.md',
    ).readAsLinesSync())
      if (pola.firstMatch(baris) case final m?) m.group(1)!,
  ];
}

/// Teks yang ditampilkan app untuk tab [tab], urutan sama dengan kanvas.
List<String> _teksApp(TabArti tab) => [
  judulArtiLabel,
  for (final t in TabArti.values) t.nama,
  for (final e in entriArti[tab]!) ...[
    e.judul,
    for (final g in e.tag) g.teks,
    e.isi,
    ?e.catatan,
    if (e.lihat case final l?) ...[awalanLihatDi, l.teks],
  ],
];

void main() {
  // LB11: tab Label saham dan Status data memakai ukuran paket BUY SELL.
  const bs = '12-29/buy-sell';

  test('LB11: Label saham sama persis', () {
    // LB11: dua tautan "Lihat di" sementara membuka tab BUY SELL; paket
    // catatan-maju yang memakai teks kanvas.
    const sementara = {
      'BUY SELL, Sementara hari ini',
      'BUY SELL, Calon hari ini',
    };
    expect(_teksApp(TabArti.label), [
      for (final t in _teksUkuran('04-arti-label', paket: bs))
        sementara.contains(t) ? 'Detail saham, tab BUY SELL' : t,
    ]);
  });

  test('LB11: Status data sama persis', () {
    expect(
      _teksApp(TabArti.status),
      _teksUkuran('04b-arti-status-data', paket: bs),
    );
  });

  test('DD45: Angka sama persis', () {
    expect(_teksApp(TabArti.angka), _teksUkuran('04c-arti-angka'));
  });

  test('DD48: kalimat keterbatasan ada', () {
    String semua(String id) {
      final e = cariEntriArti(id)!.$2;
      return '${e.isi} ${e.catatan}';
    }

    expect(semua('sinyal'), contains('belum di-backtest dan bukan prediksi'));
    expect(semua('jenuh'), contains('Ini kondisi, bukan sinyal beli'));
    expect(semua('jenuh'), contains('rugi setelah biaya'));
    expect(semua('probup'), contains('bukan peluang naik'));
  });

  test('tiap sel bar saham punya entri dan keterangan singkat', () {
    for (final id in [
      'sinyal',
      'big',
      'ritel',
      'jenuh',
      'perhatian',
      'swing',
    ]) {
      expect(cariEntriArti(id)?.$1, TabArti.label, reason: id);
    }
    expect(cariEntriArti('tidak-ada'), isNull);
    expect(keteranganSel['sinyal'], 'Skor aturan teknikal, bukan prediksi');
    expect(keteranganSel['big'], 'Kelompok broker besar');
    expect(keteranganSel['ritel'], 'Kelompok broker ritel');
    expect(keteranganSel['jenuh'], 'Kondisi, bukan sinyal beli');
  });

  test('id entri tidak ganda', () {
    final id = [
      for (final daftar in entriArti.values)
        for (final e in daftar) e.id,
    ];
    expect(id.toSet().length, id.length);
  });
}
