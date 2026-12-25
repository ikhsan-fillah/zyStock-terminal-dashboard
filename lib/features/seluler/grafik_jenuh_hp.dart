/// Gambar bagian Jenuh bawah di HP: garis harga di atas lantai support (HJ4),
/// alat ukur batas dan tiga batang histogram (HJ5), dan pita riwayat (HJ6).
library;

import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../core/pemindai/jenuh_bawah.dart';
import '../../core/seluler/jenuh_hp.dart';
import '../../ui/tema_seluler/penanda_jenuh_seluler.dart';
import '../../ui/tema_seluler/warna_seluler.dart';

/// Garis harga tutup di atas blok support. [tinggi] dari [skalaGarisJenuh];
/// lantai ada di [yLantai] piksel dari atas kanvas.
class PainterLantai extends CustomPainter {
  /// Membuat pelukis.
  const PainterLantai({
    required this.tinggi,
    required this.yLantai,
    required this.warna,
    required this.indeksMulai,
    required this.kemajuan,
  });

  /// Tinggi tiap tutup, −1 sampai 1.
  final List<double> tinggi;

  /// Letak lantai.
  final double yLantai;

  /// Warna kondisi.
  final Color warna;

  /// Hari mulai kondisi di dalam [tinggi]; null bila tidak ada.
  final int? indeksMulai;

  /// HU3. 0 sampai 1.
  final double kemajuan;

  @override
  void paint(Canvas canvas, Size size) {
    if (tinggi.isEmpty) return;
    final n = tinggi.length;
    final lebar = size.width - 26;
    Offset titik(int i) => Offset(
      n == 1 ? lebar : lebar * i / (n - 1),
      math.min(yLantai - tinggi[i] * (yLantai - 14), size.height - 4),
    );
    final jalur = Path()..moveTo(titik(0).dx, titik(0).dy);
    for (var i = 1; i < n; i++) {
      jalur.lineTo(titik(i).dx, titik(i).dy);
    }
    canvas.drawPath(
      jalur,
      Paint()
        ..color = WarnaSeluler.teks
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.6
        ..strokeJoin = StrokeJoin.round
        ..strokeCap = StrokeCap.round,
    );
    final akhir = titik(n - 1);
    // Garis putus dari harga terakhir ke lantai.
    for (var y = akhir.dy + 9; y < yLantai; y += 7) {
      canvas.drawCircle(Offset(akhir.dx, y), 1.2, Paint()..color = warna);
    }
    if (indeksMulai case final i? when i >= 0 && i < n) {
      canvas
        ..drawCircle(titik(i), 6, Paint()..color = WarnaSeluler.permukaan)
        ..drawCircle(
          titik(i),
          6,
          Paint()
            ..color = warna
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.6,
        );
    }
    canvas
      ..drawCircle(akhir, 7.5, Paint()..color = WarnaSeluler.permukaan)
      ..drawCircle(akhir, 5.5, Paint()..color = WarnaSeluler.teks);
  }

  @override
  bool shouldRepaint(PainterLantai lama) =>
      !listEquals(lama.tinggi, tinggi) ||
      lama.warna != warna ||
      lama.indeksMulai != indeksMulai ||
      lama.kemajuan != kemajuan;
}

/// Alat ukur batas satu syarat.
class PainterUkur extends CustomPainter {
  /// Membuat pelukis.
  const PainterUkur(this.ukur, {required this.terpenuhi});

  /// Daerah dan posisi.
  final UkurBatas ukur;

  /// Titik penuh bila terpenuhi, cincin bila belum.
  final bool terpenuhi;

  @override
  void paint(Canvas canvas, Size size) {
    const tebal = 9.0;
    final y = size.height / 2;
    void jalur(double a, double b, Color warna) => canvas.drawRRect(
      RRect.fromLTRBR(
        a * size.width,
        y - tebal / 2,
        b * size.width,
        y + tebal / 2,
        const Radius.circular(tebal / 2),
      ),
      Paint()..color = warna,
    );
    jalur(0, 1, WarnaSeluler.permukaan2);
    jalur(
      ukur.dari,
      ukur.sampai,
      terpenuhi
          ? WarnaSeluler.lavender.withValues(alpha: 0.6)
          : WarnaSeluler.permukaan3,
    );
    if (ukur.posisi case final p?) {
      final titik = Offset((p * size.width).clamp(8.0, size.width - 8), y);
      if (terpenuhi) {
        canvas.drawCircle(titik, 8, Paint()..color = WarnaSeluler.teks);
      } else {
        canvas
          ..drawCircle(titik, 8, Paint()..color = WarnaSeluler.permukaan)
          ..drawCircle(
            titik,
            6.5,
            Paint()
              ..color = WarnaSeluler.teks3
              ..style = PaintingStyle.stroke
              ..strokeWidth = 3,
          );
      }
    }
  }

  @override
  bool shouldRepaint(PainterUkur lama) =>
      lama.ukur != ukur || lama.terpenuhi != terpenuhi;
}

/// Satu batang histogram dari garis nol. [maks] = |nilai| terbesar ketiganya.
class PainterHist extends CustomPainter {
  /// Membuat pelukis. [nolDari] letak garis nol, 0 (atas) sampai 1 (bawah).
  const PainterHist({
    required this.nilai,
    required this.maks,
    required this.nolDari,
    required this.terakhir,
  });

  /// Nilai histogram.
  final double nilai;

  /// Skala bersama.
  final double maks;

  /// Letak garis nol.
  final double nolDari;

  /// Batang hari terakhir disorot.
  final bool terakhir;

  @override
  void paint(Canvas canvas, Size size) {
    final nol = size.height * nolDari;
    final ruang = nilai >= 0 ? nol : size.height - nol;
    final tinggi = maks <= 0 ? 2.0 : math.max(2.0, nilai.abs() / maks * ruang);
    canvas
      ..drawRRect(
        RRect.fromLTRBR(
          0,
          nilai >= 0 ? nol - tinggi : nol,
          size.width,
          nilai >= 0 ? nol : nol + tinggi,
          const Radius.circular(6),
        ),
        Paint()..color = terakhir ? WarnaSeluler.teks : WarnaSeluler.permukaan3,
      )
      ..drawRect(
        Rect.fromLTWH(0, nol - 0.75, size.width, 1.5),
        Paint()..color = WarnaSeluler.teks3,
      );
  }

  @override
  bool shouldRepaint(PainterHist lama) =>
      lama.nilai != nilai || lama.maks != maks || lama.terakhir != terakhir;
}

/// HJ6. Pita riwayat: Pantau pendek, Berbalik tinggi, Batal ke bawah; hari
/// tanpa kondisi hanya titik.
class PainterPita extends CustomPainter {
  /// Membuat pelukis.
  const PainterPita(this.kondisi);

  /// Kondisi tiap hari, terlama dulu.
  final List<KondisiJenuh?> kondisi;

  @override
  void paint(Canvas canvas, Size size) {
    if (kondisi.isEmpty) return;
    final lebar = size.width / kondisi.length;
    final nol = size.height * 0.62;
    final batang = math.max(1.5, lebar * 0.65);
    for (var i = 0; i < kondisi.length; i++) {
      final x = (i + 0.5) * lebar;
      final k = kondisi[i];
      if (k == null) {
        canvas.drawCircle(
          Offset(x, nol),
          1.4,
          Paint()..color = WarnaSeluler.permukaan3,
        );
        continue;
      }
      final (atas, bawah) = switch (k) {
        KondisiJenuh.pantau => (nol - size.height * 0.3, nol),
        KondisiJenuh.berbalik => (nol - size.height * 0.62, nol),
        KondisiJenuh.batal => (nol, nol + size.height * 0.36),
      };
      canvas.drawRRect(
        RRect.fromLTRBR(
          x - batang / 2,
          atas,
          x + batang / 2,
          bawah,
          const Radius.circular(2),
        ),
        Paint()..color = k.warnaHp,
      );
    }
  }

  @override
  bool shouldRepaint(PainterPita lama) => !listEquals(lama.kondisi, kondisi);
}
