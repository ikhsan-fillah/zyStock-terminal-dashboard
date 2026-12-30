import 'package:flutter/material.dart';

import '../../../ui/tema/zy_colors.dart';
import '../../../ui/tema/zy_text.dart';
import '../../teknikal/logika_teknikal.dart' show tinggiGrafikV2;
import '../../teknikal/model_contoh_v2.dart';
import '../../teknikal/painter_grafik_v2.dart';
import '../adaptor/adaptor_grafik.dart';
import '../domain/model_hasil.dart';

/// WI1, WI2, WI6. Gaya desktop untuk kartu Stoch RSI dan MACD; kartu lain
/// null (digambar menurut adaptor). HP tidak memakai widget ini (WI9).
GayaDuaGaris? gayaKartu(KategoriTeknikal kategori) => switch (kategori) {
  KategoriTeknikal.stochRsi => const GayaDuaGaris(
    warna1: ZyColors.stochK,
    tebal1: ZyColors.tebalGarisUtama,
    warna2: ZyColors.stochD,
    tebal2: ZyColors.tebalGarisKedua,
    warnaAcuan: ZyColors.garisBatasStoch,
  ),
  KategoriTeknikal.macd => const GayaDuaGaris(
    warna1: ZyColors.macdGaris,
    tebal1: ZyColors.tebalGarisUtama,
    warna2: ZyColors.macdSinyal,
    tebal2: ZyColors.tebalGarisKedua,
  ),
  _ => null,
};

/// Grafik satu kartu, digambar `PainterGrafikV2` yang sama dengan tab
/// Teknikal edukasi. Kanvas tidak dibaca pembaca layar (`ExcludeSemantics`);
/// ringkasan teksnya ada di kartu.
class GrafikKartuWidget extends StatelessWidget {
  /// Membuat grafik.
  const GrafikKartuWidget(
    this.data, {
    this.denganLegenda = true,
    this.gaya,
    super.key,
  });

  /// Warna dan tebal dua garis panel bawah; null memakai warna adaptor.
  final GayaDuaGaris? gaya;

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
                  gaya: gaya,
                  histogram: gaya == null ? null : data.histogram,
                  histogramSebelum: data.histogramSebelum,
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
            children: [
              for (final (i, l) in data.legenda.indexed)
                switch (gaya) {
                  final g? when i < 2 => _Butir(
                    l,
                    warna: i == 0 ? g.warna1 : g.warna2,
                    tebal: i == 0 ? g.tebal1 : g.tebal2,
                  ),
                  _ => _Butir(l),
                },
            ],
          ),
        ],
      ],
    );
  }
}

class _Butir extends StatelessWidget {
  const _Butir(this.butir, {this.warna, this.tebal});

  final LegendaContoh butir;

  /// Pengganti warna dan tebal (garisnya lalu selalu penuh).
  final Color? warna;
  final double? tebal;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      CustomPaint(
        size: const Size(16, 6),
        painter: _ContohGaris(
          warna ?? warnaContoh(butir.warna),
          warna == null && butir.putus,
          tebal ?? 1.5,
        ),
      ),
      const SizedBox(width: 4),
      Text(butir.teks, style: ZyText.catatan),
    ],
  );
}

class _ContohGaris extends CustomPainter {
  _ContohGaris(this.warna, this.putus, this.tebal);

  final Color warna;
  final bool putus;
  final double tebal;

  @override
  void paint(Canvas canvas, Size size) {
    final cat = Paint()
      ..color = warna
      ..strokeWidth = tebal;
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
      old.warna != warna || old.putus != putus || old.tebal != tebal;
}
