import 'dart:math' as math;

import 'package:flutter/foundation.dart' show Listenable, ValueListenable;
import 'package:flutter/material.dart';

import '../../../ui/tema/zy_colors.dart';
import '../../../ui/tema/zy_text.dart';
import 'painter_chart.dart';
import 'scene_chart.dart';
import 'tooltip_chart.dart';

/// Lapisan crosshair dan tooltip. Digambar di RepaintBoundary tersendiri dan
/// hanya mendengarkan [indeks] dan [posisi], jadi gerak mouse tidak
/// membangun ulang pohon widget dan tidak menggambar ulang candle.
///
/// Memakai [scene] yang SAMA dengan painter (peta koordinat yang sama).
class PainterCrosshair extends CustomPainter {
  /// Membuat painter. [indeks] adalah indeks bar di jendela (null = tidak ada
  /// hover); [posisi] adalah posisi mouse di kanvas.
  PainterCrosshair({
    required this.scene,
    required this.indeks,
    required this.posisi,
  }) : super(repaint: Listenable.merge([indeks, posisi]));

  /// Jendela yang digambar.
  final SceneChart scene;

  /// Indeks bar yang ditunjuk (relatif jendela).
  final ValueListenable<int?> indeks;

  /// Posisi mouse di kanvas.
  final ValueListenable<Offset?> posisi;

  static final TextStyle _gayaTooltip = ZyText.isiTabelAngka.copyWith(
    fontSize: 11,
    color: ZyColors.text,
    height: 1.25,
  );

  @override
  void paint(Canvas canvas, Size size) {
    final s = scene;
    final i = indeks.value;
    if (i == null || i < 0 || i >= s.jumlah) return;
    final x = s.petaX.xTengah(i);
    final garis = Paint()
      ..color = ZyColors.dim.withValues(alpha: 0.55)
      ..strokeWidth = 1;
    final xPiksel = x.roundToDouble() + 0.5;
    canvas.drawLine(
      Offset(xPiksel, 0),
      Offset(xPiksel, s.tata.labelTanggalAtas),
      garis,
    );

    final p = posisi.value;
    final area = s.tata.harga;
    if (p != null && p.dy >= area.atas && p.dy <= area.bawah) {
      final y = p.dy.roundToDouble() + 0.5;
      canvas.drawLine(Offset(0, y), Offset(s.lebarPlot, y), garis);
      _tagSumbu(canvas, y, teksSumbuHarga(s.data.kode, s.petaHarga.harga(p.dy)));
    }
    _tooltip(canvas, s, i, x, p);
  }

  void _tagSumbu(Canvas canvas, double y, String teks) {
    final s = scene;
    final kotak = Rect.fromLTWH(s.lebarPlot + 2, y - 8, 60, 16);
    canvas.drawRRect(
      RRect.fromRectAndRadius(kotak, const Radius.circular(2)),
      Paint()..color = ZyColors.lineControl,
    );
    gambarTeks(
      canvas,
      teks,
      kotak.center.dx,
      kotak.center.dy,
      gayaSumbu.copyWith(color: ZyColors.text),
      rata: 0,
    );
  }

  void _tooltip(Canvas canvas, SceneChart s, int i, double x, Offset? p) {
    final isi = IsiTooltip.dari(
      s.data,
      s.global(i),
      kondisi: s.jenuh?.kondisi[s.global(i)], // JB10, JB14
    );
    final baris = isi.semuaBaris;
    final painters = <TextPainter>[];
    for (var k = 0; k < baris.length; k++) {
      final gaya = k == baris.length - 1
          ? _gayaTooltip.copyWith(
              color: isi.arah.warna,
              fontWeight: FontWeight.w600,
            )
          : k == 0
              ? _gayaTooltip.copyWith(fontWeight: FontWeight.w600)
              : _gayaTooltip;
      painters.add(TextPainter(
        text: TextSpan(text: baris[k], style: gaya),
        textDirection: TextDirection.ltr,
        maxLines: 1,
      )..layout());
    }
    final lebarIsi = painters.fold<double>(0, (m, t) => math.max(m, t.width));
    final tinggiIsi = painters.fold<double>(0, (m, t) => m + t.height);
    const pad = 8.0;
    final lebar = lebarIsi + pad * 2;
    final tinggi = tinggiIsi + pad * 2;

    // Di kanan kursor; pindah ke kiri bila tidak muat.
    var kiri = x + 14;
    if (kiri + lebar > s.lebarPlot) kiri = x - 14 - lebar;
    kiri = math.max(0, kiri);
    final atas = s.tata.harga.atas + 6;
    final kotak = Rect.fromLTWH(kiri, atas, lebar, tinggi);
    canvas.drawRRect(
      RRect.fromRectAndRadius(kotak, const Radius.circular(4)),
      Paint()..color = ZyColors.rowSel,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(kotak, const Radius.circular(4)),
      Paint()
        ..color = ZyColors.lineControl
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1,
    );
    var y = atas + pad;
    for (final t in painters) {
      t.paint(canvas, Offset(kiri + pad, y));
      y += t.height;
      t.dispose();
    }
  }

  @override
  bool shouldRepaint(PainterCrosshair old) => old.scene != scene;
}
