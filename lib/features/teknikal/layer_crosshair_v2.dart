/// Crosshair grafik versi 2 (bagian 3.5 dokumen sub tab baru, USULAN,
/// mengikuti crosshair versi 1): garis vertikal putus-putus di bar yang
/// ditunjuk, lingkaran di harga tutup, dan baris angka di kepala kartu. Tiap
/// grafik punya crosshair sendiri.
library;

import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter/rendering.dart';

import '../../core/format/format_angka.dart';
import 'logika_teknikal.dart';
import 'layer_crosshair_kartu.dart';
import 'model_contoh_v2.dart';

/// Nama pendek indikator di baris info.
String namaPendekIndikator(NamaIndikator n) => switch (n) {
  NamaIndikator.sma20 => 'MA20',
  NamaIndikator.sma50 => 'MA50',
  NamaIndikator.bollinger => 'Pita',
  NamaIndikator.bollingerTengah => 'Tengah',
  NamaIndikator.bandWidth => 'BandWidth',
  NamaIndikator.persenB => '%B',
  NamaIndikator.atr14 => 'ATR',
  NamaIndikator.rasioVolume => 'Rasio',
  NamaIndikator.rataVolume20 => 'Rata vol',
};

/// Info bar [i] (dihitung dari 1). Baris pertama: buka, tertinggi, terendah,
/// tutup. Baris kedua (bila ada indikator): nilai garis di panel harga dan
/// deret panel bawah. Grafik mingguan memakai kata "Minggu" (USULAN). Semua 2
/// desimal; null "-".
String teksInfoGrafikV2(GrafikContoh g, DeretGrafik d, int i) {
  final b = g.bar[i];
  final bagian = [
    '${g.hariPerMinggu.isEmpty ? 'Hari' : 'Minggu'} ${i + 1}',
    'B ${formatDesimal(b.o, 2)}',
    'T ${formatDesimal(b.h, 2)}',
    'R ${formatDesimal(b.l, 2)}',
    'P ${formatDesimal(b.c, 2)}',
  ];
  final indikator = <String>[];
  void tambah(NamaIndikator? nama, List<double?> nilai) {
    if (nama == null) return;
    indikator.add('${namaPendekIndikator(nama)} ${formatDesimal(nilai[i], 2)}');
  }

  for (final (k, garis) in g.garis.indexed) {
    tambah(garis.indikator, d.garis[k]);
  }
  final panel = g.panelBawah;
  if (panel != null) {
    for (final (k, deret) in panel.deret.indexed) {
      tambah(deret.indikator, d.panel[k]);
    }
    final batang = d.batang;
    if (batang != null) tambah(panel.batang?.indikator, batang);
  }
  return [
    bagian.join('  '),
    if (indikator.isNotEmpty) indikator.join('  '),
  ].join('\n');
}

/// Painter lapisan crosshair satu grafik versi 2.
class PainterCrosshairV2 extends CustomPainter {
  /// Membuat painter; [indeks] bar yang ditunjuk (null = tidak ada hover).
  PainterCrosshairV2({required this.grafik, required this.indeks})
    : super(repaint: indeks);

  /// Grafik yang digambar.
  final GrafikContoh grafik;

  /// Indeks bar yang ditunjuk.
  final ValueListenable<int?> indeks;

  @override
  void paint(Canvas canvas, Size size) {
    final i = indeks.value;
    if (i == null || i < 0 || i >= grafik.bar.length) return;
    final x = SkalaX(lebar: size.width, jumlahBar: grafik.bar.length).x(i);
    final garis = Paint()
      ..color = warnaGarisCrosshair
      ..strokeWidth = 1
      ..style = PaintingStyle.stroke;
    final bawah = tinggiGrafikV2(grafik);
    for (var y = 0.0; y < bawah; y += 5) {
      final akhir = y + 3 < bawah ? y + 3 : bawah;
      canvas.drawLine(Offset(x, y), Offset(x, akhir), garis);
    }
    final skala = SkalaHargaLog(
      skalaLog: grafik.skalaLog,
      tengahLog: grafik.tengahLog,
      atas: 0,
      tinggi: grafik.tinggiHarga,
    );
    canvas.drawCircle(
      Offset(x, skala.y(grafik.bar[i].c)),
      3.2,
      Paint()
        ..color = warnaLingkaranCrosshair
        ..strokeWidth = 1.3
        ..style = PaintingStyle.stroke,
    );
  }

  @override
  bool shouldRepaint(PainterCrosshairV2 old) =>
      !identical(old.grafik, grafik) || !identical(old.indeks, indeks);
}
