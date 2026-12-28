import 'package:flutter/material.dart';

import '../../../ui/tema/zy_text.dart';
import '../../teknikal/logika_teknikal.dart' show tinggiGrafikV2;
import '../../teknikal/model_contoh_v2.dart';
import '../../teknikal/painter_grafik_v2.dart';
import '../adaptor/adaptor_grafik.dart';

/// Grafik satu kartu, digambar `PainterGrafikV2` yang sama dengan tab
/// Teknikal edukasi. Kanvas tidak dibaca pembaca layar (`ExcludeSemantics`);
/// ringkasan teksnya ada di kartu.
class GrafikKartuWidget extends StatelessWidget {
  /// Membuat grafik.
  const GrafikKartuWidget(this.data, {this.denganLegenda = true, super.key});

  /// Legenda di bawah grafik.
  final bool denganLegenda;

  /// Hasil adaptor.
  final GrafikKartu data;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          height: tinggiGrafikV2(data.grafik),
          width: double.infinity,
          child: ExcludeSemantics(
            child: RepaintBoundary(
              child: CustomPaint(
                painter: PainterGrafikV2(
                  grafik: data.grafik,
                  deret: data.deret,
                ),
              ),
            ),
          ),
        ),
        if (denganLegenda && data.legenda.isNotEmpty) ...[
          const SizedBox(height: 6),
          Wrap(
            spacing: 12,
            runSpacing: 2,
            children: [for (final l in data.legenda) _Butir(l)],
          ),
        ],
      ],
    );
  }
}

class _Butir extends StatelessWidget {
  const _Butir(this.butir);

  final LegendaContoh butir;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      CustomPaint(
        size: const Size(16, 6),
        painter: _ContohGaris(warnaContoh(butir.warna), butir.putus),
      ),
      const SizedBox(width: 4),
      Text(butir.teks, style: ZyText.catatan),
    ],
  );
}

class _ContohGaris extends CustomPainter {
  _ContohGaris(this.warna, this.putus);

  final Color warna;
  final bool putus;

  @override
  void paint(Canvas canvas, Size size) {
    final cat = Paint()
      ..color = warna
      ..strokeWidth = 1.5;
    final y = size.height / 2;
    if (!putus) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), cat);
      return;
    }
    for (var x = 0.0; x < size.width; x += 6) {
      canvas.drawLine(
        Offset(x, y),
        Offset((x + 3).clamp(0, size.width), y),
        cat,
      );
    }
  }

  @override
  bool shouldRepaint(_ContohGaris old) =>
      old.warna != warna || old.putus != putus;
}
