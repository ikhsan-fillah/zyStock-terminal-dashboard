/// Batang pendapatan dan laba bersih per kuartal dengan garis margin (D6).
library;

import 'dart:math' as math;

import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/material.dart';

import '../../core/format/format_ringkas.dart';
import '../../core/fundamental/fundamental_format.dart';
import '../../core/status/freshness_status.dart';
import '../../data/models/fundamental_models.dart';
import '../../ui/tema/zy_colors.dart';
import '../../ui/tema/zy_text.dart';
import '../utama/chart/painter_chart.dart' show gambarTeks;
import 'panel_status_fundamental.dart';

/// "2026-Q3" menjadi "Q3 2026"; bentuk lain apa adanya.
String labelKuartal(String periodeKode) {
  final m = RegExp(r'^(\d{4})-(Q\d)$').firstMatch(periodeKode);
  return m == null ? periodeKode : '${m.group(2)} ${m.group(1)}';
}

/// Ringkasan teks satu kuartal (pembaca layar).
String ringkasanKuartal(KuartalLaba q) =>
    '${labelKuartal(q.periodeKode)}: pendapatan ${teksRingkas(q.pendapatan)}, '
    'laba bersih ${teksRingkas(q.labaBersih)}, '
    'margin ${teksPersenPecahan(q.margin)}';

/// Panel grafik kuartal.
class PanelKuartal extends StatelessWidget {
  /// Membuat panel.
  const PanelKuartal({
    required this.kode,
    required this.status,
    required this.kuartal,
    super.key,
  });

  /// Kode saham.
  final String kode;

  /// Status data kuartal.
  final FreshnessStatus status;

  /// Kuartal urut naik.
  final List<KuartalLaba> kuartal;

  /// Tinggi grafik.
  static const double tinggiGrafik = 240;

  @override
  Widget build(BuildContext context) {
    return PanelStatusFundamental(
      judul: 'Pendapatan dan laba bersih · 8 kuartal',
      status: status,
      kosong:
          'Belum ada laporan kuartalan untuk $kode. Tidak ada batang yang '
          'digambar dan tidak ada angka pengisi.',
      builder: (context) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Wrap(
            spacing: 12,
            children: [
              _Legenda(ZyColors.fundPendapatan, 'Pendapatan'),
              _Legenda(ZyColors.fundLaba, 'Laba bersih'),
              _Legenda(ZyColors.fundRugi, 'Rugi (bertanda −)'),
              _Legenda(ZyColors.warn, 'Margin laba bersih (dihitung app)'),
            ],
          ),
          const SizedBox(height: 4),
          Semantics(
            container: true,
            label: kuartal.map(ringkasanKuartal).join('. '),
            child: SizedBox(
              height: tinggiGrafik,
              child: CustomPaint(
                size: Size.infinite,
                painter: PainterKuartal(kuartal),
              ),
            ),
          ),
          const Text(
            'Perkiraan: angka terminal dibulatkan. Kuartal tanpa laporan tidak '
            'digambar.',
            style: ZyText.catatan,
          ),
        ],
      ),
    );
  }
}

class _Legenda extends StatelessWidget {
  const _Legenda(this.warna, this.teks);

  final Color warna;
  final String teks;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(width: 8, height: 8, color: warna),
      const SizedBox(width: 4),
      Text(teks, style: ZyText.catatan),
    ],
  );
}

/// Penggambar grafik kuartal: pita margin di atas, batang di bawahnya.
class PainterKuartal extends CustomPainter {
  /// Membuat painter. [denganMargin] false (widget ringkas) hanya batang.
  const PainterKuartal(this.kuartal, {this.denganMargin = true});

  /// Apakah pita garis margin digambar.
  final bool denganMargin;

  /// Kuartal urut naik.
  final List<KuartalLaba> kuartal;

  static const double _tinggiMargin = 52;
  static const double _ruangLabel = 14;
  static const double _tinggiPeriode = 16;

  static final TextStyle _gaya = ZyText.isiTabelAngka.copyWith(
    fontSize: 9.5,
    color: ZyColors.dim,
    height: 1,
  );

  @override
  void paint(Canvas canvas, Size size) {
    if (kuartal.isEmpty) return;
    final slot = size.width / kuartal.length;
    double tengah(int i) => (i + 0.5) * slot;

    if (denganMargin) _gambarMargin(canvas, tengah);

    var maksPositif = 0.0, maksNegatif = 0.0;
    for (final q in kuartal) {
      for (final v in [q.pendapatan, q.labaBersih]) {
        if (v == null) continue;
        maksPositif = math.max(maksPositif, v);
        maksNegatif = math.max(maksNegatif, -v);
      }
    }
    final atas = (denganMargin ? _tinggiMargin : 0) + _ruangLabel;
    final bawah =
        size.height -
        _tinggiPeriode -
        (maksNegatif > 0 ? _ruangLabel : 0);
    final rentang = maksPositif + maksNegatif;
    final skala = rentang <= 0 ? 0.0 : (bawah - atas) / rentang;
    final nol = atas + maksPositif * skala;

    canvas.drawLine(
      Offset(0, nol),
      Offset(size.width, nol),
      Paint()..color = ZyColors.lineControl,
    );

    final lebar = math.min(22.0, slot * 0.28);
    for (var i = 0; i < kuartal.length; i++) {
      final q = kuartal[i];
      _batang(
        canvas,
        tengah(i) - lebar - 1,
        lebar,
        nol,
        skala,
        q.pendapatan,
        ZyColors.fundPendapatan,
        -1,
      );
      final laba = q.labaBersih;
      _batang(
        canvas,
        tengah(i) + 1,
        lebar,
        nol,
        skala,
        laba,
        (laba ?? 0) < 0 ? ZyColors.fundRugi : ZyColors.fundLaba,
        1,
        batasKanan: size.width,
      );
      gambarTeks(
        canvas,
        labelKuartal(q.periodeKode),
        tengah(i),
        size.height - _tinggiPeriode / 2,
        _gaya,
        rata: 0,
      );
    }
  }

  /// Satu batang dari garis nol. [sisi] -1 label rata kanan di tepi kanan
  /// batang kiri, 1 label rata kiri, supaya dua label tidak bertumpuk.
  void _batang(
    Canvas canvas,
    double x,
    double lebar,
    double nol,
    double skala,
    double? nilai,
    Color warna,
    int sisi, {
    double? batasKanan,
  }) {
    var xLabel = sisi < 0 ? x + lebar : x;
    if (batasKanan != null) {
      // Label rata kiri digeser bila akan melewati tepi kanan.
      final ukur = TextPainter(
        text: TextSpan(text: teksRingkas(nilai), style: _gaya),
        textDirection: TextDirection.ltr,
      )..layout();
      xLabel = math.min(xLabel, batasKanan - ukur.width);
      ukur.dispose();
    }
    final rata = sisi < 0 ? 1 : -1;
    if (nilai == null) {
      gambarTeks(canvas, '-', xLabel, nol - 8, _gaya, rata: rata);
      return;
    }
    final ujung = nol - nilai * skala;
    canvas.drawRect(
      Rect.fromLTRB(x, math.min(nol, ujung), x + lebar, math.max(nol, ujung)),
      Paint()..color = warna,
    );
    gambarTeks(
      canvas,
      teksRingkas(nilai),
      xLabel,
      nilai < 0 ? ujung + 8 : ujung - 8,
      _gaya,
      rata: rata,
    );
  }

  void _gambarMargin(Canvas canvas, double Function(int) tengah) {
    final margin = [for (final q in kuartal) q.margin];
    final ada = margin.nonNulls;
    if (ada.isEmpty) return;
    final lo = math.min(0.0, ada.reduce(math.min));
    final hi = math.max(0.0, ada.reduce(math.max));
    final rentang = hi - lo <= 0 ? 1.0 : hi - lo;
    double y(double m) => 14 + (hi - m) / rentang * (_tinggiMargin - 18);

    final garis = Paint()
      ..color = ZyColors.warn
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    final jalur = Path();
    var sedang = false;
    for (var i = 0; i < margin.length; i++) {
      final m = margin[i];
      if (m == null) {
        sedang = false;
        continue;
      }
      final titik = Offset(tengah(i), y(m));
      sedang
          ? jalur.lineTo(titik.dx, titik.dy)
          : jalur.moveTo(titik.dx, titik.dy);
      sedang = true;
      canvas.drawCircle(titik, 2.5, Paint()..color = ZyColors.warn);
      gambarTeks(
        canvas,
        teksPersenPecahan(m),
        titik.dx,
        titik.dy - 8,
        _gaya.copyWith(color: ZyColors.warn),
        rata: 0,
      );
    }
    canvas.drawPath(jalur, garis);
  }

  @override
  bool shouldRepaint(PainterKuartal old) =>
      old.denganMargin != denganMargin || !listEquals(old.kuartal, kuartal);
}
