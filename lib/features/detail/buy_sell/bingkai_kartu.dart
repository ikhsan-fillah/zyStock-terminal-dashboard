/// Bingkai dan potongan bersama kartu BUY SELL (acuan 06 dan 07).
library;

import 'package:flutter/material.dart';

import '../../../ui/komponen/zy_focusable.dart';
import '../../../ui/tema/zy_colors.dart';
import '../../../ui/tema/zy_text.dart';

const double lebarKartu = 372;

/// Bingkai kartu: kepala ([judul] dan tombol tutup) lalu [bagian] yang
/// dipisah garis.
class BingkaiKartu extends StatelessWidget {
  const BingkaiKartu({
    required this.judul,
    required this.bagian,
    this.onTutup,
    super.key,
  });

  final List<Widget> judul;
  final List<Widget> bagian;
  final VoidCallback? onTutup;

  @override
  Widget build(BuildContext context) {
    const garis = BoxDecoration(
      border: Border(bottom: BorderSide(color: ZyColors.line)),
    );
    return Container(
      width: lebarKartu,
      decoration: BoxDecoration(
        color: ZyColors.bg1,
        border: Border.all(color: ZyColors.beritaBatang),
        borderRadius: BorderRadius.circular(3),
      ),
      child: Material(
        type: MaterialType.transparency,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                height: 43,
                padding: const EdgeInsets.only(left: 14, right: 6),
                decoration: garis,
                child: Row(
                  children: [
                    ...judul,
                    const Spacer(),
                    if (onTutup != null)
                      ZyFocusable(
                        key: const Key('bs-kartu-tutup'),
                        semanticLabel: 'Tutup kartu',
                        radius: 3,
                        onTap: onTutup!,
                        builder: (context, hover, fokus) => const SizedBox(
                          width: 30,
                          height: 30,
                          child: Icon(
                            Icons.close,
                            size: 14,
                            color: ZyColors.textBright,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              for (final (i, b) in bagian.indexed)
                i == bagian.length - 1
                    ? b
                    : DecoratedBox(decoration: garis, child: b),
            ],
          ),
        ),
      ),
    );
  }
}

/// Bagian kartu dengan jarak dalam yang sama.
class BagianKartu extends StatelessWidget {
  const BagianKartu({required this.anak, this.latar = false, super.key});

  final List<Widget> anak;
  final bool latar;

  @override
  Widget build(BuildContext context) => Container(
    color: latar ? ZyColors.panel : null,
    padding: const EdgeInsets.fromLTRB(14, 10, 14, 11),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: anak,
    ),
  );
}

/// Dua kolom bergaris tengah.
class DuaKolom extends StatelessWidget {
  const DuaKolom({required this.kiri, required this.kanan, super.key});

  final List<Widget> kiri;
  final List<Widget> kanan;

  @override
  Widget build(BuildContext context) {
    Widget kolom(List<Widget> anak) => Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: anak,
      ),
    );
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(child: kolom(kiri)),
          const VerticalDivider(width: 1, thickness: 1, color: ZyColors.line),
          Expanded(child: kolom(kanan)),
        ],
      ),
    );
  }
}

/// Tag bergaris atau berlatar di kepala kartu.
class TagKartu extends StatelessWidget {
  const TagKartu(
    this.teks, {
    required this.warna,
    this.latar = Colors.transparent,
    this.putus = false,
    this.kecil = false,
    super.key,
  });

  /// Tag 16 px di dalam tabel.
  final bool kecil;

  final String teks;
  final Color warna;
  final Color latar;
  final bool putus;

  @override
  Widget build(BuildContext context) => CustomPaint(
    foregroundPainter: GarisKotak(warna, putus: putus),
    child: Container(
      height: kecil ? 16 : 20,
      color: latar,
      padding: const EdgeInsets.symmetric(horizontal: 6),
      // Tanpa `alignment`: tag selebar teksnya, juga di dalam Align.
      child: Center(
        widthFactor: 1,
        child: Text(
          teks,
          style: ZyText.isiTabel.copyWith(
            fontSize: kecil ? 10 : null,
            height: 1,
            color: warna,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    ),
  );
}

/// Garis tepi kotak, penuh atau putus-putus.
class GarisKotak extends CustomPainter {
  const GarisKotak(this.warna, {this.putus = false});

  final Color warna;
  final bool putus;

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = warna
      ..strokeWidth = 1
      ..style = PaintingStyle.stroke;
    final jalur = Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          (Offset.zero & size).deflate(0.5),
          const Radius.circular(2),
        ),
      );
    if (!putus) {
      canvas.drawPath(jalur, p);
      return;
    }
    for (final m in jalur.computeMetrics()) {
      for (var d = 0.0; d < m.length; d += 6) {
        canvas.drawPath(m.extractPath(d, d + 3), p);
      }
    }
  }

  @override
  bool shouldRepaint(GarisKotak lama) =>
      lama.warna != warna || lama.putus != putus;
}
