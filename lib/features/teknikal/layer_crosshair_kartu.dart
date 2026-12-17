/// Crosshair kartu contoh tab Teknikal (bagian 4.8 dokumen implementasi,
/// revisi Ikhsan 27 Nov 2026): garis vertikal putus-putus di bar yang
/// ditunjuk mouse, menembus candle, volume, dan panel indikator, lingkaran di
/// harga tutup dan di nilai indikator, plus baris angka di kepala kartu.
///
/// Pola meniru `lib/features/utama/chart/layer_crosshair.dart`: painter
/// mendengarkan satu `ValueNotifier<int?>` lewat `repaint:` di
/// RepaintBoundary sendiri, jadi gerak mouse tidak membangun ulang kartu dan
/// tidak menggambar ulang candle. Peta koordinat dari [SkalaKartu], sumber
/// yang sama dengan `PainterKartu`.
library;

import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter/rendering.dart';

import '../../core/format/format_angka.dart';
import '../../ui/tema/zy_colors.dart';
import 'logika_teknikal.dart';
import 'model_contoh.dart';
import 'painter_kartu.dart';

/// Warna garis crosshair: token terdekat dengan warna garis di artboard 7e
/// (bagian 4.8 dokumen implementasi).
const Color warnaGarisCrosshair = ZyColors.textBright;

/// Warna lingkaran crosshair: token teks paling terang.
const Color warnaLingkaranCrosshair = ZyColors.text;

/// Nilai indikator yang diberi lingkaran kedua di bar [i]: %K (Stoch RSI),
/// garis MACD, atau histogram (kartu histogram saja). Null untuk Chart dan
/// masa pemanasan.
double? nilaiIndikatorCrosshair(KartuContoh kartu, DeretKartu? deret, int i) =>
    switch (deret) {
      DeretStoch(:final hasil) => _ambil(hasil.k, i),
      DeretMacd(:final hasil) =>
        kartu.panel == JenisPanel.histogram
            ? _ambil(hasil.histogram, i)
            : _ambil(hasil.garis, i),
      null => null,
    };

double? _ambil(List<double?> d, int i) => i >= 0 && i < d.length ? d[i] : null;

/// Baris info kepala kartu untuk bar [i] (hari dihitung dari 1):
/// - Chart: `Hari i  B …  T …  R …  P …`
/// - Stoch RSI: `Hari i  P …  %K …  %D …`
/// - MACD dan histogram: `Hari i  P …  MACD …  Sinyal …  Hist …`
///
/// Harga dan MACD 2 desimal, %K dan %D 1 desimal, null "-".
String teksInfoCrosshair(KartuContoh kartu, DeretKartu? deret, int i) {
  final b = kartu.bar[i];
  final hari = 'Hari ${i + 1}';
  return switch (deret) {
    null =>
      '$hari  B ${formatDesimal(b.o, 2)}  T ${formatDesimal(b.h, 2)}  '
          'R ${formatDesimal(b.l, 2)}  P ${formatDesimal(b.c, 2)}',
    DeretStoch(:final hasil) =>
      '$hari  P ${formatDesimal(b.c, 2)}  '
          '%K ${formatDesimal(_ambil(hasil.k, i), 1)}  '
          '%D ${formatDesimal(_ambil(hasil.d, i), 1)}',
    DeretMacd(:final hasil) =>
      '$hari  P ${formatDesimal(b.c, 2)}  '
          'MACD ${formatDesimal(_ambil(hasil.garis, i), 2)}  '
          'Sinyal ${formatDesimal(_ambil(hasil.sinyal, i), 2)}  '
          'Hist ${formatDesimal(_ambil(hasil.histogram, i), 2)}',
  };
}

/// Painter lapisan crosshair satu kartu.
class PainterCrosshairKartu extends CustomPainter {
  /// Membuat painter untuk [kartu] dengan [deret] hasil `hitungDeret`.
  /// [indeks] adalah bar yang ditunjuk (null = tidak ada hover).
  PainterCrosshairKartu({
    required this.kartu,
    required this.deret,
    required this.indeks,
  }) : super(repaint: indeks);

  /// Kartu yang digambar.
  final KartuContoh kartu;

  /// Deret indikator (null untuk Chart).
  final DeretKartu? deret;

  /// Indeks bar yang ditunjuk.
  final ValueListenable<int?> indeks;

  SkalaKartu? _skala;

  /// Skala untuk [lebar], disimpan selama lebarnya sama.
  SkalaKartu skalaUntuk(double lebar) {
    final s = _skala;
    if (s != null && s.x.lebar == lebar) return s;
    return _skala = SkalaKartu.untuk(kartu, deret, lebar);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final i = indeks.value;
    if (i == null || i < 0 || i >= kartu.bar.length) return;
    final sk = skalaUntuk(size.width);
    final x = sk.x.x(i);
    final garis = Paint()
      ..color = warnaGarisCrosshair
      ..strokeWidth = 1
      ..style = PaintingStyle.stroke;
    final bawah = sk.ukuran.total;
    for (var y = 0.0; y < bawah; y += 5) {
      final akhir = y + 3 < bawah ? y + 3 : bawah;
      canvas.drawLine(Offset(x, y), Offset(x, akhir), garis);
    }

    final lingkaran = Paint()
      ..color = warnaLingkaranCrosshair
      ..strokeWidth = 1.3
      ..style = PaintingStyle.stroke;
    canvas.drawCircle(Offset(x, sk.harga.y(kartu.bar[i].c)), 3.2, lingkaran);
    final v = nilaiIndikatorCrosshair(kartu, deret, i);
    final si = sk.indikator;
    if (v != null && si != null) {
      canvas.drawCircle(Offset(x, si.y(v)), 3.2, lingkaran);
    }
  }

  @override
  bool shouldRepaint(PainterCrosshairKartu old) =>
      !identical(old.kartu, kartu) ||
      !identical(old.deret, deret) ||
      !identical(old.indeks, indeks);
}
