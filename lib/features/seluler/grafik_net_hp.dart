/// Grafik batang net per hari (H2, HB5 sampai HB8): satu batang tiap hari di
/// sekitar garis nol, hari terpilih disorot. ○ bolong, × janggal (tidak
/// dihitung), ! perlu cek (tetap dihitung).
library;

import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../core/seluler/broker_hp.dart';
import '../../ui/tema_seluler/warna_seluler.dart';

/// Pelukis satu grafik. [nilai] dan [tanda] sejajar, satu per hari.
class PainterNetHp extends CustomPainter {
  /// Membuat pelukis.
  const PainterNetHp({
    required this.nilai,
    required this.tanda,
    required this.skala,
    required this.sorot,
  });

  /// Angka tiap hari; null = tidak digambar (bukan 0).
  final List<double?> nilai;

  /// Penanda tiap hari.
  final List<TandaNetHp?> tanda;

  /// |nilai| setinggi setengah grafik.
  final double skala;

  /// Indeks hari terpilih.
  final int? sorot;

  @override
  void paint(Canvas canvas, Size size) {
    if (nilai.isEmpty) return;
    final lebar = size.width / nilai.length;
    final nol = size.height / 2;
    final batang = math.max(2.0, math.min(22.0, lebar * 0.68));

    if (sorot case final i?) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(i * lebar, 0, lebar, size.height),
          const Radius.circular(6),
        ),
        Paint()..color = WarnaSeluler.permukaan2,
      );
    }
    canvas.drawRect(
      Rect.fromLTWH(0, nol - 0.75, size.width, 1.5),
      Paint()..color = WarnaSeluler.permukaan3,
    );

    for (var i = 0; i < nilai.length; i++) {
      final x = (i + 0.5) * lebar;
      final v = nilai[i];
      if (v != null) {
        // Nol sungguhan: garis tipis netral, supaya beda dari hari kosong.
        final tinggi = v == 0 || skala <= 0
            ? 2.0
            : math.max(2.0, v.abs() / skala * (nol - 4));
        final warna = v == 0
            ? WarnaSeluler.teks2
            : (v > 0 ? WarnaSeluler.naik : WarnaSeluler.turun);
        final atas = v > 0 ? nol - tinggi : (v < 0 ? nol : nol - 1);
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(x - batang / 2, atas, batang, tinggi),
            const Radius.circular(3),
          ),
          Paint()..color = i == sorot ? warna : warna.withValues(alpha: 0.55),
        );
      }
      final jari = math.min(4.0, lebar * 0.4);
      switch (tanda[i]) {
        case TandaNetHp.bolong:
          canvas.drawCircle(
            Offset(x, nol),
            jari,
            Paint()..color = WarnaSeluler.permukaan,
          );
          canvas.drawCircle(
            Offset(x, nol),
            jari,
            Paint()
              ..color = WarnaSeluler.teks2
              ..style = PaintingStyle.stroke
              ..strokeWidth = 1.5,
          );
        case TandaNetHp.janggal:
          final garis = Paint()
            ..color = WarnaSeluler.kunyit
            ..strokeWidth = 1.8;
          canvas.drawLine(
            Offset(x - jari, nol - jari),
            Offset(x + jari, nol + jari),
            garis,
          );
          canvas.drawLine(
            Offset(x - jari, nol + jari),
            Offset(x + jari, nol - jari),
            garis,
          );
        case TandaNetHp.perluCek:
          // Di seberang batang, supaya keduanya terbaca.
          final arah = (v ?? 0) < 0 ? -1.0 : 1.0;
          final cat = Paint()
            ..color = WarnaSeluler.kunyit
            ..strokeWidth = 2
            ..strokeCap = StrokeCap.round;
          canvas.drawLine(
            Offset(x, nol + arah * 5),
            Offset(x, nol + arah * 11),
            cat,
          );
          canvas.drawCircle(Offset(x, nol + arah * 15), 1.2, cat);
        case null:
          break;
      }
    }
  }

  @override
  bool shouldRepaint(PainterNetHp lama) =>
      lama.skala != skala ||
      lama.sorot != sorot ||
      !listEquals(lama.nilai, nilai) ||
      !listEquals(lama.tanda, tanda);
}
