/// Satu kartu contoh tab Teknikal: strip dan judul berwarna peran, grafik
/// (CustomPaint), penjelasan, dan (Chart) baris "Volume.".
library;

import 'package:flutter/material.dart';

import '../../ui/tema/zy_colors.dart';
import '../../ui/tema/zy_text.dart';
import 'data_teknikal.dart';
import 'model_contoh.dart';
import 'painter_kartu.dart';

/// Warna strip dan judul untuk [peran].
Color warnaPeran(PeranKartu peran) => switch (peran) {
  PeranKartu.naik => ZyColors.up,
  PeranKartu.turun => ZyColors.down,
  PeranKartu.netral => ZyColors.accent,
  PeranKartu.perhatian => ZyColors.warn,
};

/// Widget kartu contoh. Nama berbeda dari model `KartuContoh` supaya tidak
/// bentrok.
class TampilanKartuContoh extends StatelessWidget {
  /// Membuat kartu untuk [siap].
  const TampilanKartuContoh(this.siap, {super.key});

  /// Kartu dengan deret indikator yang sudah dihitung.
  final KartuSiap siap;

  @override
  Widget build(BuildContext context) {
    final k = siap.kartu;
    final warna = warnaPeran(k.peran);
    final volume = k.teksVolume;
    return Semantics(
      container: true,
      label: '${k.judul}. ${k.teks}',
      excludeSemantics: true,
      child: Container(
        key: ValueKey('kartu-teknikal-${k.id}'),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: ZyColors.panel,
          border: Border.all(color: ZyColors.line),
          borderRadius: BorderRadius.circular(5),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(width: 3, height: 14, color: warna),
                const SizedBox(width: 7),
                Expanded(
                  child: Text(
                    k.judul,
                    style: ZyText.isiTabel.copyWith(
                      color: warna,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.3,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            SizedBox(
              height: UkuranGrafik.untuk(k.panel).total,
              child: CustomPaint(
                painter: PainterKartu(
                  kartu: k,
                  deret: siap.deret,
                  lingkaran: siap.lingkaran,
                ),
                size: Size.infinite,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              k.teks,
              style: ZyText.isiTabelRapat.copyWith(
                color: ZyColors.textBright,
                height: 1.45,
              ),
            ),
            if (volume != null) ...[
              const SizedBox(height: 7),
              const SizedBox(
                height: 1,
                child: CustomPaint(painter: _PemisahPutus()),
              ),
              const SizedBox(height: 7),
              Text.rich(
                TextSpan(
                  children: [
                    const TextSpan(
                      text: 'Volume. ',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                    TextSpan(text: volume),
                  ],
                ),
                style: ZyText.isiTabelRapat.copyWith(
                  fontSize: 11,
                  color: ZyColors.dim,
                  height: 1.4,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Garis pemisah putus-putus 1 px selebar kartu.
class _PemisahPutus extends CustomPainter {
  const _PemisahPutus();

  @override
  void paint(Canvas canvas, Size size) {
    final cat = Paint()
      ..color = ZyColors.line
      ..strokeWidth = 1;
    for (var x = 0.0; x < size.width; x += 6) {
      canvas.drawLine(Offset(x, 0.5), Offset(x + 3, 0.5), cat);
    }
  }

  @override
  bool shouldRepaint(_PemisahPutus old) => false;
}
