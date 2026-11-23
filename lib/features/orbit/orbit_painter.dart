import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../core/format/format_angka.dart';
import '../../core/orbit/orbit_model.dart';
import '../../ui/tema/zy_colors.dart';
import '../../ui/tema/zy_text.dart';
import '../ihsg/panel_pemindai.dart' show teksPersenArah;
import 'orbit_gerak.dart';
import 'orbit_scene.dart';
import 'orbit_state.dart';

/// Warna planet dan matahari menurut arah.
Color warnaOrbit(ArahWarna a) => switch (a) {
  ArahWarna.naik => ZyColors.up,
  ArahWarna.turun => ZyColors.down,
  ArahWarna.netral => ZyColors.dim,
};

/// Warna cincin sektor ke-[i].
Color warnaSektor(int i) =>
    ZyColors.sektorOrbit[i % ZyColors.sektorOrbit.length];

final Map<String, TextPainter> _cacheTeks = {};

/// TextPainter yang sudah di-layout, di-cache (label dan kapsul sama tiap
/// frame; membuatnya ulang 100 kali per frame boros).
TextPainter _teks(
  String teks,
  double ukuran,
  Color warna, {
  bool tebal = false,
  bool mono = true,
}) {
  final kunci = '$teks|$ukuran|${warna.toARGB32()}|$tebal|$mono';
  final ada = _cacheTeks[kunci];
  if (ada != null) return ada;
  if (_cacheTeks.length > 1500) _cacheTeks.clear();
  final tp = TextPainter(
    text: TextSpan(
      text: teks,
      style: TextStyle(
        fontFamily: mono ? ZyText.mono : ZyText.sans,
        fontFamilyFallback: ZyText.cadangan,
        fontSize: ukuran,
        fontWeight: tebal ? FontWeight.w700 : FontWeight.w400,
        color: warna,
        fontFeatures: const [FontFeature.tabularFigures()],
      ),
    ),
    textDirection: TextDirection.ltr,
    maxLines: 1,
  )..layout();
  return _cacheTeks[kunci] = tp;
}

/// Painter kanvas Orbit. Bodoh: menggambar [OrbitScene] yang dibangun dari
/// (data, state, kamera). Mendengarkan [gerak] lewat `repaint:` supaya
/// animasi tidak membangun ulang pohon widget.
class OrbitPainter extends CustomPainter {
  /// Membuat painter.
  OrbitPainter({
    required this.data,
    required this.state,
    required this.gerak,
    this.redup = false,
  }) : super(repaint: gerak);

  /// Data yang digambar.
  final OrbitSnapshot data;

  /// Keadaan tampilan.
  final OrbitViewState state;

  /// Gerak kamera.
  final OrbitGerak gerak;

  /// Data basi: planet diredupkan.
  final bool redup;

  @override
  void paint(Canvas canvas, Size size) {
    final scene = bangunScene(
      data: data,
      state: state,
      kamera: gerak.kamera,
      pisah: gerak.pisah,
      ukuran: size,
    );
    _latar(canvas, size);
    _cincin(canvas, scene);
    _benang(canvas, scene);
    final m = scene.matahari;
    var matahariDigambar = false;
    for (final p in scene.planet) {
      if (!matahariDigambar && p.z2 >= 0) {
        if (m != null) _matahari(canvas, m);
        matahariDigambar = true;
      }
      _planet(canvas, p, m);
    }
    if (!matahariDigambar && m != null) _matahari(canvas, m);
    for (final k in scene.kapsul) {
      _kapsul(canvas, k);
    }
  }

  void _latar(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = ui.Gradient.radial(
          rect.center,
          math.max(size.width, size.height) * 0.7,
          const [ZyColors.orbitLatarTengah, ZyColors.orbitLatar],
        ),
    );
    // Bintang dekoratif: 130 titik deterministik, bergeser pelan mengikuti yaw.
    final p = Paint()..color = ZyColors.text.withValues(alpha: 0.2);
    final geser = gerak.kamera.yaw * 24;
    final titik = <Offset>[];
    for (var i = 0; i < 130; i++) {
      final a = ((i * 7919 + 104729) % 1000) / 1000;
      final b = ((i * 15485 + 32452) % 1000) / 1000;
      final x = (a * size.width + geser * (0.4 + (i % 3) * 0.3)) % size.width;
      titik.add(Offset(x < 0 ? x + size.width : x, b * size.height));
    }
    canvas.drawPoints(ui.PointMode.points, titik, p..strokeWidth = 1.2);
  }

  void _cincin(Canvas canvas, OrbitScene s) {
    final m = s.matahari;
    if (m == null) return;
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = ZyColors.dim.withValues(alpha: 0.22);
    for (final c in s.cincin) {
      _lingkaranPutus(canvas, m.pos, c.radius, paint);
      final tp = _teks(c.label, 9.5, ZyColors.mute, mono: true);
      tp.paint(canvas, m.pos + Offset(c.radius + 4, -tp.height / 2));
    }
  }

  void _lingkaranPutus(Canvas canvas, Offset pusat, double r, Paint paint) {
    const segmen = 72;
    final path = Path();
    for (var i = 0; i < segmen; i += 2) {
      final a0 = i / segmen * 2 * math.pi;
      final a1 = (i + 1) / segmen * 2 * math.pi;
      path.moveTo(pusat.dx + r * math.cos(a0), pusat.dy + r * math.sin(a0));
      path.arcTo(Rect.fromCircle(center: pusat, radius: r), a0, a1 - a0, false);
    }
    canvas.drawPath(path, paint);
  }

  void _benang(Canvas canvas, OrbitScene s) {
    final m = s.matahari;
    if (m == null) return;
    final menyeret = gerak.menyeret;
    final aliran = (gerak.waktu * 28) % 14;
    final rMatahari = m.diameter / 2;
    for (final p in s.planet) {
      final vektor = p.pos - m.pos;
      final panjang = vektor.distance;
      if (panjang < 2) continue;
      final u = vektor / panjang;
      final geserAwal = math.min(rMatahari + 3, panjang * 0.8);
      final a = m.pos + u * geserAwal;
      final alpha =
          ((0.16 + p.mag * 0.5) *
                  p.depth *
                  (p.aktif ? 1 : 0.25) *
                  (p.terpilih ? 1.6 : 1))
              .clamp(0.0, 1.0);
      final paint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = 0.7 + p.mag * 1.6
        ..color = warnaOrbit(p.arah).withValues(alpha: alpha);
      if (!menyeret) {
        paint.maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.2);
      }
      if (p.volTinggi) {
        _garisPutus(canvas, a, p.pos, paint, aliran);
      } else {
        canvas.drawLine(a, p.pos, paint);
      }
    }
  }

  void _garisPutus(Canvas c, Offset a, Offset b, Paint paint, double geser) {
    final d = b - a;
    final panjang = d.distance;
    if (panjang < 1) return;
    final u = d / panjang;
    final path = Path();
    var pos = geser - 14;
    while (pos < panjang) {
      final mulai = math.max(0.0, pos);
      final akhir = math.min(panjang, pos + 7);
      if (akhir > mulai) {
        path.moveTo(a.dx + u.dx * mulai, a.dy + u.dy * mulai);
        path.lineTo(a.dx + u.dx * akhir, a.dy + u.dy * akhir);
      }
      pos += 14;
    }
    c.drawPath(path, paint);
  }

  void _matahari(Canvas canvas, MatahariScene m) {
    final warna = m.adaData ? warnaOrbit(m.arah) : ZyColors.dim;
    final denyut = gerak.kurangiGerak
        ? 1.0
        : 1 + 0.045 * (0.5 - 0.5 * math.cos(2 * math.pi * gerak.waktu / 3.2));
    final r = m.diameter / 2 * denyut;
    if (!gerak.menyeret) {
      for (final (blur, alpha) in const [
        (160.0, .18),
        (80.0, .35),
        (28.0, .55),
      ]) {
        canvas.drawCircle(
          m.pos,
          r,
          Paint()
            ..color = warna.withValues(alpha: alpha)
            ..maskFilter = MaskFilter.blur(BlurStyle.normal, blur / 2),
        );
      }
    }
    canvas.drawCircle(
      m.pos,
      r,
      Paint()
        ..shader = ui.Gradient.radial(
          m.pos,
          r,
          [ZyColors.bg0, ZyColors.bg0, warna.withValues(alpha: 0.25)],
          const [0, 0.7, 1],
        ),
    );
    canvas.drawCircle(
      m.pos,
      r,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = warna,
    );
    if (m.terpilih) {
      canvas.drawCircle(
        m.pos,
        r + 5,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..color = ZyColors.accent.withValues(alpha: 0.9),
      );
    }
    final judul = _teks('IHSG', 15, ZyColors.text, tebal: true);
    final tutup = _teks(
      m.tutup == null ? '-' : formatDesimal(m.tutup, 2),
      13,
      ZyColors.text,
    );
    final ubah = _teks(
      teksPersenArah(m.ubahPct),
      12,
      m.adaData ? warna : ZyColors.dim,
      tebal: true,
    );
    final total = judul.height + tutup.height + ubah.height;
    var y = m.pos.dy - total / 2;
    for (final t in [judul, tutup, ubah]) {
      t.paint(canvas, Offset(m.pos.dx - t.width / 2, y));
      y += t.height;
    }
  }

  void _planet(Canvas canvas, PlanetScene p, MatahariScene? m) {
    final base = (p.aktif ? 1.0 : 0.14) * (p.terpilih ? 1.0 : p.depth);
    final op = redup ? base * 0.6 : base;
    final warna = warnaOrbit(p.arah);
    final r = p.diameter / 2;
    if (p.aktif && !gerak.menyeret) {
      final gl = 4 + p.mag * 12;
      canvas.drawCircle(
        p.pos,
        r,
        Paint()
          ..color = warna.withValues(alpha: 0.5 * op)
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, gl),
      );
      canvas.drawCircle(
        p.pos,
        r,
        Paint()
          ..color = warna.withValues(alpha: 0.95 * op)
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, gl / 2),
      );
    }
    canvas.drawCircle(p.pos, r, Paint()..color = warna.withValues(alpha: op));
    canvas.drawCircle(
      p.pos,
      r + 1.5,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..color = warnaSektor(p.sektorIdx).withValues(alpha: 0.8 * op),
    );
    if (p.terpilih) {
      canvas.drawCircle(
        p.pos,
        r + 5,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3.5
          ..color = ZyColors.accent.withValues(alpha: 0.9),
      );
    }
    final label = p.label;
    if (label != null) {
      final ukuran = math.max(9.0, (9.5 * p.sc).roundToDouble());
      final tp = _teks(
        label,
        math.min(12.0, ukuran + 1),
        ZyColors.text.withValues(alpha: p.terpilih ? 1 : math.max(0.35, op)),
        tebal: true,
      );
      final tempat = p.pos + Offset(r + 6, -tp.height / 2);
      // Label yang menutupi matahari dilewati (kecuali yang dipilih).
      final kotak = tempat & tp.size;
      final tutupMatahari =
          m != null &&
          !p.terpilih &&
          kotak.overlaps(
            Rect.fromCircle(center: m.pos, radius: m.diameter / 2),
          );
      if (!tutupMatahari) tp.paint(canvas, tempat);
    }
  }

  void _kapsul(Canvas canvas, KapsulScene k) {
    final alpha = k.redup ? 0.3 : 1.0;
    final warna = warnaSektor(k.sektorIdx);
    final rr = RRect.fromRectAndRadius(k.kotak, const Radius.circular(11));
    canvas.drawRRect(
      rr,
      Paint()..color = ZyColors.orbitKaca.withValues(alpha: 0.82 * alpha),
    );
    canvas.drawRRect(
      rr,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = k.terpilih ? 2 : 1
        ..color = (k.terpilih ? ZyColors.accent : warna).withValues(
          alpha: 0.7 * alpha,
        ),
    );
    canvas.drawCircle(
      Offset(k.kotak.left + 11, k.pos.dy),
      3.5,
      Paint()..color = warna.withValues(alpha: alpha),
    );
    final ubah = k.rataUbahPct == null ? '-' : teksPersenArah(k.rataUbahPct);
    final nama = _teks(
      k.nama,
      10.5,
      ZyColors.text.withValues(alpha: alpha),
      mono: false,
    );
    nama.paint(canvas, Offset(k.kotak.left + 20, k.pos.dy - nama.height / 2));
    final warnaUbah = k.rataUbahPct == null
        ? ZyColors.dim
        : (k.rataUbahPct! > 0
              ? ZyColors.up
              : (k.rataUbahPct! < 0 ? ZyColors.down : ZyColors.dim));
    final tu = _teks(ubah, 10, warnaUbah.withValues(alpha: alpha));
    tu.paint(
      canvas,
      Offset(k.kotak.right - tu.width - 8, k.pos.dy - tu.height / 2),
    );
  }

  @override
  bool shouldRepaint(OrbitPainter old) =>
      old.data != data || old.state != state || old.redup != redup;
}
