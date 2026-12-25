import 'package:flutter/material.dart';

import '../../../ui/komponen/penanda_jenuh.dart';
import '../../../ui/tema/zy_colors.dart';
import '../../../ui/tema/zy_text.dart';
import 'painter_chart.dart';
import 'scene_chart.dart';

/// JB14. Garis support putus-putus sepanjang hari kondisi berlaku, simbol di
/// hari kondisi mulai, dan label harga garis yang masih berlaku di sumbu
/// kanan. Hanya menggambar bila scene membawa data jenuh bawah (chart Detail).
class PainterJenuh extends CustomPainter {
  /// Membuat painter untuk [scene].
  const PainterJenuh(this.scene);

  /// Jendela yang digambar.
  final SceneChart scene;

  @override
  void paint(Canvas canvas, Size size) {
    final s = scene;
    if (s.jenuh == null || s.jumlah == 0) return;
    final area = s.tata.harga;

    canvas.save();
    canvas.clipRect(Rect.fromLTWH(0, area.atas, s.lebarPlot, area.tinggi));
    final garis = Paint()
      ..color = ZyColors.text
      ..strokeWidth = 1.6;
    for (final g in s.garisJenuh) {
      // USULAN: pola 4/3 supaya potongan satu hari pun tetap terbaca putus.
      garisPutus(
        canvas,
        Offset(g.x1, g.y),
        Offset(g.x2, g.y),
        garis,
        panjang: 4,
        jeda: 3,
      );
    }
    for (final t in s.tandaJenuh) {
      final gaya = ZyText.tag.copyWith(fontSize: 15, height: 1);
      // Garis luar gelap supaya simbol terbaca di atas candle dan garis.
      gambarTeks(
        canvas,
        t.kondisi.simbol,
        t.x,
        t.y,
        gaya.copyWith(
          foreground: Paint()
            ..color = ZyColors.panel
            ..style = PaintingStyle.stroke
            ..strokeWidth = 3,
        ),
        rata: 0,
      );
      gambarTeks(
        canvas,
        t.kondisi.simbol,
        t.x,
        t.y,
        gaya.copyWith(color: t.kondisi.warna),
        rata: 0,
      );
    }
    canvas.restore();

    final tag = s.tagJenuh;
    if (tag == null) return;
    final kotak = Rect.fromLTWH(s.lebarPlot + 2, tag.y - 6.5, 60, 13);
    canvas.drawRRect(
      RRect.fromRectAndRadius(kotak, const Radius.circular(2)),
      Paint()..color = ZyColors.text,
    );
    gambarTeks(
      canvas,
      teksSumbuHarga(s.data.kode, tag.harga),
      kotak.center.dx,
      kotak.center.dy,
      gayaSumbu.copyWith(color: ZyColors.bg0, fontWeight: FontWeight.w600),
      rata: 0,
    );
  }

  @override
  bool shouldRepaint(PainterJenuh old) => old.scene != scene;
}
