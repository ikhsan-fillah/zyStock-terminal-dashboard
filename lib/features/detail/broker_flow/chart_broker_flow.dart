/// Chart Broker flow (D3): garis net kumulatif di sumbu kiri, candle harga di
/// sumbu kanan. `CustomPainter` dengan scene bernilai.
library;

import 'dart:math' as math;

import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/material.dart';

import '../../../core/broker/flow/label_flow.dart';
import '../../../core/broker/flow/pilihan_flow.dart';
import '../../../core/broker/flow/seri_flow.dart';
import '../../../core/broker/flow/sumbu_flow.dart';
import '../../../core/broker/top5_kelompok.dart' show KelompokBroker;
import '../../../core/chart/label_sumbu.dart';
import '../../../core/chart/peta_koordinat.dart';
import '../../../core/format/format_angka.dart';
import '../../../core/format/format_ringkas.dart';
import '../../../data/models/price_bar.dart';
import '../../../ui/tema/zy_colors.dart';
import '../../../ui/tema/zy_text.dart';
import '../../utama/chart/painter_chart.dart' show gambarTeks;
import 'format_flow.dart';

/// Warna garis [garis]: tetap untuk kelompok, palet untuk broker.
Color warnaGaris(GarisFlow garis) => switch (garis.kelompok) {
  KelompokBroker.big => ZyColors.flowBig,
  KelompokBroker.ritel => ZyColors.flowRitel,
  _ => ZyColors.flowPalet[garis.warna!],
};

/// Satu garis yang digambar.
@immutable
class GarisScene {
  /// Membuat garis.
  const GarisScene({
    required this.nama,
    required this.warna,
    required this.tebal,
    required this.kumulatif,
  });

  /// Nama garis.
  final String nama;

  /// Warna garis.
  final Color warna;

  /// Tebal: 2,6 kelompok, 1,8 broker.
  final double tebal;

  /// Net kumulatif per hari; null memutus garis.
  final List<double?> kumulatif;

  @override
  bool operator ==(Object other) =>
      other is GarisScene &&
      other.nama == nama &&
      other.warna == warna &&
      other.tebal == tebal &&
      listEquals(other.kumulatif, kumulatif);

  @override
  int get hashCode =>
      Object.hash(nama, warna, tebal, Object.hashAll(kumulatif));
}

/// Harga satu hari.
typedef CandleFlow = ({double o, double h, double l, double c});

/// Semua yang digambar, sebagai nilai.
@immutable
class SceneFlow {
  const SceneFlow._({
    required this.tanggal,
    required this.adaData,
    required this.garis,
    required this.candle,
    required this.kiri,
    required this.kanan,
  });

  /// Menyusun scene dari [seri], garis [pilihan], dan [bar] harga. Candle dan
  /// sumbu kanan hanya bila [tampilHarga].
  factory SceneFlow.susun({
    required SeriBrokerFlow seri,
    required PilihanFlow pilihan,
    required List<PriceBar> bar,
    required bool tampilHarga,
  }) {
    DateTime hari(DateTime t) => DateTime.utc(t.year, t.month, t.day);
    final peta = {for (final b in bar) hari(b.tradeDate): b};
    final candle = <CandleFlow?>[
      for (final h in seri.hari)
        if (!tampilHarga)
          null
        else
          switch (peta[hari(h.tanggal)]) {
            PriceBar(:final open?, :final high?, :final low?, :final close?) =>
              (o: open, h: high, l: low, c: close),
            _ => null,
          },
    ];
    final garis = [
      for (final g in pilihan.garis)
        GarisScene(
          nama: g.nama,
          warna: warnaGaris(g),
          tebal: g.kelompok != null ? 2.6 : 1.8,
          kumulatif: kumulatif(g.netHarian(seri)),
        ),
    ];
    final kiri = sumbuNet([for (final g in garis) ...g.kumulatif]);
    final ada = candle.nonNulls;
    final kanan = ada.isEmpty
        ? null
        : sumbuHarga(
            hMin: ada.map((c) => c.l).reduce(math.min),
            hMax: ada.map((c) => c.h).reduce(math.max),
            selang: kiri.selang,
          );
    return SceneFlow._(
      tanggal: [for (final h in seri.hari) h.tanggal],
      adaData: [for (final h in seri.hari) h.lengkap],
      garis: garis,
      candle: candle,
      kiri: kiri,
      kanan: kanan,
    );
  }

  /// Hari bursa.
  final List<DateTime> tanggal;

  /// Apakah hari itu tertangkap lengkap (label tanggal diredupkan bila tidak).
  final List<bool> adaData;

  /// Garis terpilih.
  final List<GarisScene> garis;

  /// Candle per hari; null = tidak digambar.
  final List<CandleFlow?> candle;

  /// Sumbu net kumulatif.
  final SumbuFlow kiri;

  /// Sumbu harga, null bila candle tidak tampil.
  final SumbuFlow? kanan;

  /// Ringkasan teks untuk pembaca layar.
  String get ringkasan => [
    for (final g in garis)
      switch (titikAkhir(g.kumulatif)) {
        final t? => '${g.nama}: net kumulatif ${teksNetFlow(t.nilai)}',
        null => '${g.nama}: net kumulatif $teksKosong',
      },
  ].join('. ');

  @override
  bool operator ==(Object other) =>
      other is SceneFlow &&
      listEquals(other.tanggal, tanggal) &&
      listEquals(other.adaData, adaData) &&
      listEquals(other.garis, garis) &&
      listEquals(other.candle, candle) &&
      other.kiri == kiri &&
      other.kanan == kanan;

  @override
  int get hashCode => Object.hash(
    Object.hashAll(tanggal),
    Object.hashAll(adaData),
    Object.hashAll(garis),
    Object.hashAll(candle),
    kiri,
    kanan,
  );
}

/// Chart Broker flow.
class ChartBrokerFlow extends StatelessWidget {
  /// Membuat chart.
  const ChartBrokerFlow({required this.scene, super.key});

  /// Lebar kanvas (kanvas desain).
  static const double lebar = 576;

  /// Tinggi kanvas.
  static const double tinggi = 292;

  /// Isi gambar.
  final SceneFlow scene;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      label: scene.ringkasan,
      child: RepaintBoundary(
        child: CustomPaint(
          size: const Size(lebar, tinggi),
          painter: PainterBrokerFlow(scene),
        ),
      ),
    );
  }
}

/// Penggambar [SceneFlow].
class PainterBrokerFlow extends CustomPainter {
  /// Membuat painter.
  const PainterBrokerFlow(this.scene);

  /// Isi gambar.
  final SceneFlow scene;

  // Jarak tepi (piksel): label kiri berhenti 16 px dari plot, label ujung 9 px
  // dan skala harga 62 px dari akhir plot.
  static const double _kiri = 56;
  static const double _kananDenganHarga = 98;
  static const double _kananTanpaHarga = 62;
  static const double _atas = 8;
  static const double _bawah = 20;

  static final TextStyle _gayaSumbu = ZyText.isiTabelAngka.copyWith(
    fontSize: 9.5,
    color: ZyColors.mute,
    height: 1,
  );

  @override
  void paint(Canvas canvas, Size size) {
    final s = scene;
    final plot = Rect.fromLTRB(
      _kiri,
      _atas,
      size.width - (s.kanan == null ? _kananTanpaHarga : _kananDenganHarga),
      size.height - _bawah,
    );
    final x = PetaX(lebar: plot.width, jumlah: s.tanggal.length);
    double xHari(int i) => plot.left + x.xTengah(i);
    final yKiri = s.kiri.peta(atas: plot.top, tinggi: plot.height);

    _gambarSumbu(canvas, plot, yKiri);
    _gambarCandle(canvas, plot, x, xHari);
    _gambarGaris(canvas, yKiri, xHari);
    _gambarUjung(canvas, plot, yKiri, xHari);

    for (final i in indeksTanggalFlow(s.tanggal.length)) {
      gambarTeks(
        canvas,
        labelTanggalSumbu(s.tanggal[i]),
        xHari(i),
        plot.bottom + 11,
        s.adaData[i]
            ? _gayaSumbu
            : _gayaSumbu.copyWith(color: ZyColors.mute.withValues(alpha: 0.5)),
        rata: 0,
      );
    }
  }

  void _gambarSumbu(Canvas canvas, Rect plot, PetaHarga yKiri) {
    final garisBantu = Paint()
      ..color = ZyColors.gridLine
      ..strokeWidth = 1;
    final nol = Paint()
      ..color = ZyColors.mute
      ..strokeWidth = 1;
    final kanan = scene.kanan;
    for (var k = 0; k <= scene.kiri.selang; k++) {
      final nilai = scene.kiri.tanda[k];
      final y = yKiri.y(nilai);
      if (nilai.abs() < 1e-9) {
        for (var d = plot.left; d < plot.right; d += 6) {
          canvas.drawLine(
            Offset(d, y),
            Offset(math.min(d + 3, plot.right), y),
            nol,
          );
        }
      } else {
        canvas.drawLine(
          Offset(plot.left, y),
          Offset(plot.right, y),
          garisBantu,
        );
      }
      gambarTeks(
        canvas,
        teksRingkas(nilai),
        plot.left - 16,
        y,
        _gayaSumbu,
        rata: 1,
      );
      if (kanan != null) {
        gambarTeks(
          canvas,
          formatHarga(kanan.tanda[k]),
          plot.right + 62,
          y,
          _gayaSumbu,
        );
      }
    }
  }

  void _gambarCandle(
    Canvas canvas,
    Rect plot,
    PetaX x,
    double Function(int) xHari,
  ) {
    final kanan = scene.kanan;
    if (kanan == null) return;
    final y = kanan.peta(atas: plot.top, tinggi: plot.height);
    // Badan lebar supaya antarhari tidak renggang (26 Nov 2026).
    final badan = (x.slot * 0.65).clamp(5.0, 28.0);
    for (var i = 0; i < scene.candle.length; i++) {
      final c = scene.candle[i];
      if (c == null) continue;
      final warna = c.c >= c.o ? ZyColors.up : ZyColors.down;
      final cx = xHari(i);
      canvas.drawLine(
        Offset(cx, y.y(c.h)),
        Offset(cx, y.y(c.l)),
        Paint()
          ..color = warna.withValues(alpha: 0.5)
          ..strokeWidth = 1,
      );
      final atas = y.y(math.max(c.o, c.c));
      final bawah = y.y(math.min(c.o, c.c));
      canvas.drawRect(
        Rect.fromLTRB(
          cx - badan / 2,
          atas,
          cx + badan / 2,
          math.max(bawah, atas + 1),
        ),
        Paint()..color = warna.withValues(alpha: 0.5),
      );
    }
  }

  void _gambarGaris(Canvas canvas, PetaHarga y, double Function(int) xHari) {
    for (final g in scene.garis) {
      final cat = Paint()
        ..color = g.warna
        ..style = PaintingStyle.stroke
        ..strokeWidth = g.tebal
        ..strokeJoin = StrokeJoin.round
        ..strokeCap = StrokeCap.round;
      final jalur = Path();
      var sedang = false;
      for (var i = 0; i < g.kumulatif.length; i++) {
        final v = g.kumulatif[i];
        if (v == null) {
          sedang = false;
          continue;
        }
        final titik = Offset(xHari(i), y.y(v));
        if (sedang) {
          jalur.lineTo(titik.dx, titik.dy);
        } else {
          jalur.moveTo(titik.dx, titik.dy);
          // Titik terpencil di antara dua hari hilang tetap terlihat.
          final sendiri =
              i + 1 >= g.kumulatif.length || g.kumulatif[i + 1] == null;
          if (sendiri) {
            canvas.drawCircle(titik, g.tebal, Paint()..color = g.warna);
          }
          sedang = true;
        }
      }
      canvas.drawPath(jalur, cat);
    }
  }

  void _gambarUjung(
    Canvas canvas,
    Rect plot,
    PetaHarga y,
    double Function(int) xHari,
  ) {
    final ujung = [
      for (final g in scene.garis)
        if (titikAkhir(g.kumulatif) case final t?) (garis: g, titik: t),
    ];
    final posisi = sebarLabel([
      for (final u in ujung) y.y(u.titik.nilai),
    ], batasBawah: plot.bottom);
    for (var i = 0; i < ujung.length; i++) {
      final u = ujung[i];
      canvas.drawCircle(
        Offset(xHari(u.titik.indeks), y.y(u.titik.nilai)),
        3,
        Paint()..color = u.garis.warna,
      );
      gambarTeks(
        canvas,
        labelUjung(u.garis.nama, u.titik.nilai),
        plot.right + 9,
        posisi[i],
        ZyText.isiTabelAngka.copyWith(
          fontSize: 10.5,
          fontWeight: FontWeight.w600,
          color: u.garis.warna,
          height: 1,
        ),
      );
    }
  }

  @override
  bool shouldRepaint(PainterBrokerFlow old) => old.scene != scene;
}
