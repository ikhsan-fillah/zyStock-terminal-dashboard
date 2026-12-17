import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/format/format_angka.dart';
import '../../core/swing/istilah_swing.dart';
import '../../core/swing/ringkasan_hasil.dart';
import '../../ui/tema/zy_colors.dart';
import '../../ui/tema/zy_text.dart';
import 'format_swing.dart';

/// Urutan hasil di donat dan legenda (yang selesai saja).
const List<HasilSwing> urutanDonat = [
  HasilSwing.tp1,
  HasilSwing.tp2,
  HasilSwing.sideways,
  HasilSwing.cutLoss,
];

/// Donat hasil analisa selesai: busur TP1 hijau, TP2 hijau muda, Sideways abu,
/// Cut loss merah; angka n di tengah dan kata "selesai". Hanya analisa SELESAI
/// yang dihitung. Tanpa analisa selesai donat menampilkan lingkaran garis
/// putus dengan "-" di tengah, bukan lingkaran berangka 0.
class DonatHasil extends StatelessWidget {
  /// Membuat donat dengan garis tengah [ukuran] (bawaan 120).
  const DonatHasil({required this.ringkasan, this.ukuran = 120, super.key});

  /// Ringkasan hasil.
  final RingkasanHasil ringkasan;

  /// Garis tengah donat.
  final double ukuran;

  @override
  Widget build(BuildContext context) {
    final n = ringkasan.selesai;
    final label = n == 0
        ? 'Hasil analisa selesai: belum ada'
        : 'Hasil analisa selesai, n = $n: '
              '${[for (final h in urutanDonat) '${h.label} ${ringkasan.cacah(h)}'].join(', ')}';
    return Semantics(
      label: label,
      excludeSemantics: true,
      child: SizedBox(
        width: ukuran,
        height: ukuran,
        child: Stack(
          alignment: Alignment.center,
          children: [
            CustomPaint(
              size: Size.square(ukuran),
              painter: _PainterDonat(ringkasan),
            ),
            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  n == 0 ? teksKosong : formatInt(n),
                  style: ZyText.hargaBesar.copyWith(fontSize: ukuran * 0.22),
                ),
                const Text('selesai', style: ZyText.catatan),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _PainterDonat extends CustomPainter {
  const _PainterDonat(this.ringkasan);

  final RingkasanHasil ringkasan;

  @override
  void paint(Canvas canvas, Size size) {
    final tebal = size.width * 0.13;
    final rect = Rect.fromCircle(
      center: size.center(Offset.zero),
      radius: size.width / 2 - tebal / 2,
    );
    final cat = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = tebal
      ..strokeCap = StrokeCap.butt;
    final n = ringkasan.selesai;
    if (n == 0) {
      cat
        ..color = ZyColors.lineControl
        ..strokeWidth = 2;
      const segmen = 36;
      for (var i = 0; i < segmen; i++) {
        canvas.drawArc(
          rect,
          i * 2 * math.pi / segmen,
          math.pi / segmen,
          false,
          cat,
        );
      }
      return;
    }
    var mulai = -math.pi / 2;
    for (final h in urutanDonat) {
      final c = ringkasan.cacah(h);
      if (c == 0) continue;
      final sapuan = 2 * math.pi * c / n;
      cat.color = warnaHasil(h);
      // Celah 1,5 derajat antarbusur supaya batas terlihat tanpa warna.
      final celah = ringkasan.cacah(h) == n ? 0.0 : math.pi / 120;
      canvas.drawArc(
        rect,
        mulai + celah / 2,
        math.max(0.0, sapuan - celah),
        false,
        cat,
      );
      mulai += sapuan;
    }
  }

  @override
  bool shouldRepaint(_PainterDonat lama) =>
      lama.ringkasan.tp1 != ringkasan.tp1 ||
      lama.ringkasan.tp2 != ringkasan.tp2 ||
      lama.ringkasan.sideways != ringkasan.sideways ||
      lama.ringkasan.cutLoss != ringkasan.cutLoss;
}

/// Legenda donat: simbol, nama hasil, cacah, dan persen. Warna hanya
/// pelengkap simbol dan teks.
class LegendaDonat extends StatelessWidget {
  /// Membuat legenda.
  const LegendaDonat({required this.ringkasan, super.key});

  /// Ringkasan hasil.
  final RingkasanHasil ringkasan;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final h in urutanDonat)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 2.5),
            child: Row(
              children: [
                // Kotak warna 10 px seperti kanvas; namanya ada di teks.
                Container(width: 10, height: 10, color: warnaHasil(h)),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    namaHasilLegenda(h),
                    style: ZyText.isiTabel.copyWith(
                      color: ZyColors.textBright,
                      fontSize: 11.5,
                    ),
                  ),
                ),
                SizedBox(
                  width: 26,
                  child: Text(
                    ringkasan.selesai == 0
                        ? teksKosong
                        : formatInt(ringkasan.cacah(h)),
                    textAlign: TextAlign.right,
                    style: ZyText.isiTabelAngka.copyWith(
                      fontSize: 11.5,
                      color: ZyColors.dim,
                    ),
                  ),
                ),
                SizedBox(
                  width: 42,
                  child: Text(
                    ringkasan.selesai == 0
                        ? teksKosong
                        : '${formatDesimal(ringkasan.persen(h), 0)}%',
                    textAlign: TextAlign.right,
                    style: ZyText.isiTabelAngka.copyWith(fontSize: 11.5),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
