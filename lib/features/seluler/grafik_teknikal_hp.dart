/// Grafik kartu Teknikal saham di HP (artboard 13). Datanya dari
/// `adaptorGrafik` yang sama dengan desktop; hanya gambarnya yang dibuat ulang
/// dengan warna dan ukuran HP. Painter desktop tidak dipakai karena terikat
/// tema desktop.
///
/// Stoch RSI dan MACD hanya menggambar panel indikatornya. Garis kunyit dan MA50
/// selalu putus-putus supaya warna bukan satu-satunya pembeda (aturan f). Tanpa
/// gerakan: angka ada di baris kartu.
library;

import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../ui/tema_seluler/huruf_seluler.dart';
import '../../ui/tema_seluler/warna_seluler.dart';
import '../teknikal/logika_teknikal.dart';
import '../teknikal/model_contoh_v2.dart';
import '../teknikal_saham/adaptor/adaptor_grafik.dart';
import '../teknikal_saham/domain/model_hasil.dart';

/// Tinggi bidang gambar.
const double tinggiGrafikTeknikalHp = 132;

/// Tinggi blok volume di kartu Volume.
const double _tinggiVolume = 36;

/// Kategori yang digambar sebagai panel indikator saja.
bool hanyaPanelHp(KategoriTeknikal k) =>
    k == KategoriTeknikal.stochRsi || k == KategoriTeknikal.macd;

/// Warna garis HP untuk token warna grafik. [ma50]: garis ini MA50, yang di HP
/// berwarna teks, bukan kunyit (TT4).
Color warnaGarisHp(WarnaContoh w, {bool ma50 = false}) => switch (w) {
  WarnaContoh.accent || WarnaContoh.ml => WarnaSeluler.lavender,
  WarnaContoh.warn => ma50 ? WarnaSeluler.teks : WarnaSeluler.kunyit,
  WarnaContoh.up => WarnaSeluler.naik,
  WarnaContoh.down => WarnaSeluler.turun,
  WarnaContoh.text => WarnaSeluler.teks,
  WarnaContoh.mute => WarnaSeluler.teks3,
};

/// Warna garis [w] di kartu [k]. Kunyit hanya untuk sinyal MACD dan %D
/// (TT6). MA50 jadi teks (TT4); garis tengah Bollinger dan rata-rata volume
/// jadi teks2 (TT4; warnanya USULAN).
Color warnaKartuHp(KategoriTeknikal k, WarnaContoh w) =>
    w == WarnaContoh.warn &&
        (k == KategoriTeknikal.bollinger || k == KategoriTeknikal.volumeAtr)
    ? WarnaSeluler.teks2
    : warnaGarisHp(w, ma50: k == KategoriTeknikal.ma);

/// Garis warn (dan MA50) putus-putus.
bool putusHp(WarnaContoh w) => w == WarnaContoh.warn;

/// Grafik satu kartu beserta legendanya.
class GrafikTeknikalHp extends StatelessWidget {
  /// Membuat grafik.
  const GrafikTeknikalHp({
    required this.data,
    required this.kategori,
    super.key,
  });

  /// Hasil adaptor.
  final GrafikKartu data;

  /// Kategori kartu.
  final KategoriTeknikal kategori;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      // Isi kartu sudah diringkas untuk pembaca layar.
      ExcludeSemantics(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
          decoration: BoxDecoration(
            color: WarnaSeluler.dasar,
            borderRadius: BorderRadius.circular(16),
          ),
          child: SizedBox(
            height: tinggiGrafikTeknikalHp,
            width: double.infinity,
            child: RepaintBoundary(
              child: CustomPaint(
                painter: PelukisTeknikalHp(
                  data: data,
                  hanyaPanel: hanyaPanelHp(kategori),
                  histogram: kategori == KategoriTeknikal.macd,
                  kategori: kategori,
                ),
              ),
            ),
          ),
        ),
      ),
      if (data.legenda.isNotEmpty) ...[
        const SizedBox(height: 8),
        Wrap(
          spacing: 14,
          runSpacing: 4,
          children: [
            for (final l in data.legenda)
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CustomPaint(
                    size: const Size(16, 6),
                    painter: _ContohGaris(
                      warnaKartuHp(kategori, l.warna),
                      putus: putusHp(l.warna),
                      ma50: kategori == KategoriTeknikal.ma,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      l.teks,
                      style: HurufSeluler.isi(12, warna: WarnaSeluler.teks3),
                    ),
                  ),
                ],
              ),
          ],
        ),
      ],
    ],
  );
}

/// Isi dan jeda garis putus: MA50 6 dan 5 (TT4), selain itu 4 dan 3.
(double, double) _polaPutus({required bool ma50}) => ma50 ? (6, 5) : (4, 3);

void _jalur(
  Canvas c,
  Path path,
  Paint cat, {
  required bool putus,
  bool ma50 = false,
}) {
  if (!putus) {
    c.drawPath(path, cat);
    return;
  }
  final (isi, jeda) = _polaPutus(ma50: ma50);
  for (final m in path.computeMetrics()) {
    for (var d = 0.0; d < m.length; d += isi + jeda) {
      c.drawPath(m.extractPath(d, math.min(d + isi, m.length)), cat);
    }
  }
}

Paint _cat(Color warna, [double tebal = 1.4]) => Paint()
  ..color = warna
  ..strokeWidth = tebal
  ..style = PaintingStyle.stroke
  ..isAntiAlias = true;

class _ContohGaris extends CustomPainter {
  const _ContohGaris(this.warna, {required this.putus, this.ma50 = false});

  final Color warna;
  final bool putus;
  final bool ma50;

  @override
  void paint(Canvas canvas, Size size) => _jalur(
    canvas,
    Path()
      ..moveTo(0, size.height / 2)
      ..lineTo(size.width, size.height / 2),
    _cat(warna, 2),
    putus: putus,
    ma50: ma50 && putus,
  );

  @override
  bool shouldRepaint(_ContohGaris lama) =>
      lama.warna != warna || lama.putus != putus || lama.ma50 != ma50;
}

/// Pelukis grafik kartu.
class PelukisTeknikalHp extends CustomPainter {
  /// Membuat pelukis.
  const PelukisTeknikalHp({
    required this.data,
    required this.hanyaPanel,
    required this.histogram,
    required this.kategori,
  });

  /// Kategori kartu; menentukan warna garis warn.
  final KategoriTeknikal kategori;

  /// Garis warn di kartu ini adalah MA50 (TT4).
  bool get ma50 => kategori == KategoriTeknikal.ma;

  /// Hasil adaptor.
  final GrafikKartu data;

  /// Hanya panel indikator.
  final bool hanyaPanel;

  /// Gambar batang selisih dua deret panel (histogram MACD).
  final bool histogram;

  @override
  void paint(Canvas canvas, Size size) {
    final g = data.grafik;
    if (g.bar.isEmpty) return;
    final sx = SkalaX(lebar: size.width, jumlahBar: g.bar.length);
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    if (hanyaPanel) {
      _panel(canvas, size, sx);
    } else {
      _harga(canvas, size, sx);
    }
    canvas.restore();
  }

  void _harga(Canvas c, Size size, SkalaX sx) {
    final g = data.grafik;
    final denganVolume = g.tinggiVolume > 0;
    final tinggi = size.height - (denganVolume ? _tinggiVolume : 0);
    final sy = SkalaHargaLog(
      skalaLog: g.skalaLog,
      tengahLog: g.tengahLog,
      atas: 0,
      tinggi: tinggi,
    );
    final atas = data.deret.pitaAtas, bawah = data.deret.pitaBawah;
    if (atas != null && bawah != null) {
      final titik = [
        for (final (i, v) in atas.indexed)
          if (v != null) Offset(sx.x(i), sy.y(v)),
        for (var i = bawah.length - 1; i >= 0; i--)
          if (bawah[i] case final v?) Offset(sx.x(i), sy.y(v)),
      ];
      if (titik.length > 2) {
        c.drawPath(
          Path()..addPolygon(titik, true),
          Paint()..color = WarnaSeluler.lavender.withValues(alpha: 0.08),
        );
      }
    }
    for (final l in g.garisLevel) {
      final y = sy.y(l.harga);
      _jalur(
        c,
        Path()
          ..moveTo(0, y)
          ..lineTo(size.width, y),
        _cat(WarnaSeluler.teks3, 1),
        putus: true,
      );
    }
    for (final k in g.kotak) {
      var puncak = double.negativeInfinity, dasar = double.infinity;
      for (var i = k.i0; i <= k.i1; i++) {
        puncak = math.max(puncak, g.bar[i].h);
        dasar = math.min(dasar, g.bar[i].l);
      }
      _jalur(
        c,
        Path()..addRRect(
          RRect.fromLTRBR(
            sx.x(k.i0) - 0.6 * sx.slot,
            sy.y(puncak) - 5,
            sx.x(k.i1) + 0.6 * sx.slot,
            sy.y(dasar) + 5,
            const Radius.circular(3),
          ),
        ),
        _cat(WarnaSeluler.teks2, 1),
        putus: true,
      );
    }
    for (final m in g.garisMiring) {
      _jalur(
        c,
        Path()
          ..moveTo(sx.x(m.i0), sy.y(m.h0))
          ..lineTo(sx.x(m.i1), sy.y(m.h1)),
        _cat(WarnaSeluler.teks2, 1.2),
        putus: true,
      );
    }
    final badan = sx.lebarBadan;
    for (final (i, b) in g.bar.indexed) {
      final warna = b.c >= b.o ? WarnaSeluler.naik : WarnaSeluler.turun;
      final x = sx.x(i);
      c.drawLine(Offset(x, sy.y(b.h)), Offset(x, sy.y(b.l)), _cat(warna, 1));
      final a = sy.y(math.max(b.o, b.c));
      final z = sy.y(math.min(b.o, b.c));
      c.drawRect(
        Rect.fromLTRB(x - badan / 2, a, x + badan / 2, math.max(z, a + 1)),
        Paint()..color = warna,
      );
    }
    for (final pita in [atas, bawah]) {
      if (pita != null) {
        _deret(c, pita, sx, sy.y, _cat(WarnaSeluler.lavender, 1), putus: false);
      }
    }
    for (final (i, garis) in g.garis.indexed) {
      _deret(
        c,
        data.deret.garis[i],
        sx,
        sy.y,
        _cat(warnaKartuHp(kategori, garis.warna)),
        putus: putusHp(garis.warna),
        ma50: ma50 && putusHp(garis.warna),
      );
    }
    for (final l in g.lingkaran) {
      c.drawCircle(
        Offset(sx.x(l.i), sy.y(l.harga)),
        4,
        _cat(WarnaSeluler.teks),
      );
    }
    if (denganVolume) _volume(c, size, sx);
    _labelLevel(c, size, [
      for (final l in g.garisLevel) (l.label, sy.y(l.harga)),
    ]);
  }

  void _volume(Canvas c, Size size, SkalaX sx) {
    final g = data.grafik;
    final rata = data.deret.garisVolume;
    var maks = g.bar.fold<double>(0, (m, b) => math.max(m, b.v));
    for (final v in rata ?? const <double?>[]) {
      if (v != null) maks = math.max(maks, v);
    }
    if (maks <= 0) return;
    double y(double v) => size.height - v / maks * (_tinggiVolume - 6);
    final badan = sx.lebarBadan;
    for (final (i, b) in g.bar.indexed) {
      final x = sx.x(i);
      c.drawRect(
        Rect.fromLTRB(x - badan / 2, y(b.v), x + badan / 2, size.height),
        Paint()
          ..color = (b.c >= b.o ? WarnaSeluler.naik : WarnaSeluler.turun)
              .withValues(alpha: 0.45),
      );
    }
    if (rata != null) {
      // Kartu Volume: warnanya sama dengan legendanya.
      _deret(
        c,
        rata,
        sx,
        y,
        _cat(warnaKartuHp(KategoriTeknikal.volumeAtr, WarnaContoh.warn)),
        putus: true,
      );
    }
  }

  void _panel(Canvas c, Size size, SkalaX sx) {
    final panel = data.grafik.panelBawah;
    if (panel == null) return;
    final deret = data.deret.panel;
    // Selisih MACD dan sinyal bisa lebih panjang dari kedua garisnya.
    final selisih = !histogram || deret.length < 2
        ? const <double?>[]
        : [
            for (var i = 0; i < deret[0].length; i++)
              if (deret[0][i] != null && deret[1][i] != null)
                deret[0][i]! - deret[1][i]!
              else
                null,
          ];
    var lo = panel.min, hi = panel.maks;
    for (final v in selisih) {
      if (v == null) continue;
      lo = math.min(lo, v);
      hi = math.max(hi, v);
    }
    final sy = SkalaY(min: lo, maks: hi, atas: 0, tinggi: size.height);
    final y0 = selisih.isEmpty ? 0.0 : sy.y(0);
    for (final (i, v) in selisih.indexed) {
      if (v == null) continue;
      final x = sx.x(i);
      final y = sy.y(v);
      c.drawRect(
        Rect.fromLTRB(
          x - sx.lebarBadan / 2,
          math.min(y, y0),
          x + sx.lebarBadan / 2,
          math.max(y, y0),
        ),
        Paint()
          ..color = (v >= 0 ? WarnaSeluler.naik : WarnaSeluler.turun)
              .withValues(alpha: 0.55),
      );
    }
    for (final a in panel.acuanGaris) {
      final y = sy.y(a.nilai);
      _jalur(
        c,
        Path()
          ..moveTo(0, y)
          ..lineTo(size.width, y),
        _cat(WarnaSeluler.permukaan3, 1),
        putus: true,
      );
    }
    for (final (i, d) in panel.deret.indexed) {
      _deret(
        c,
        deret[i],
        sx,
        sy.y,
        _cat(warnaGarisHp(d.warna)),
        putus: putusHp(d.warna),
      );
    }
    for (final l in panel.lingkaran) {
      c.drawCircle(
        Offset(sx.x(l.i), sy.y(l.nilai)),
        4,
        _cat(WarnaSeluler.teks),
      );
    }
    _labelLevel(c, size, [
      for (final a in panel.acuanGaris) (a.teks, sy.y(a.nilai)),
    ]);
  }

  /// Polyline; null memutus garis.
  void _deret(
    Canvas c,
    List<double?> nilai,
    SkalaX sx,
    double Function(double) y,
    Paint cat, {
    required bool putus,
    bool ma50 = false,
  }) {
    final path = Path();
    var terputus = true;
    for (final (i, v) in nilai.indexed) {
      if (v == null) {
        terputus = true;
        continue;
      }
      terputus ? path.moveTo(sx.x(i), y(v)) : path.lineTo(sx.x(i), y(v));
      terputus = false;
    }
    _jalur(c, path, cat, putus: putus, ma50: ma50);
  }

  /// Label di atas garisnya: tepi kanan, atau bergeser ke kiri bila menimpa
  /// label lain (level Fibonacci sering rapat). Yang tetap tidak muat tidak
  /// ditulis; angkanya ada di baris kartu.
  void _labelLevel(Canvas c, Size size, List<(String, double)> daftar) {
    final terisi = <Rect>[];
    for (final (teks, y) in daftar) {
      final t = TextPainter(
        text: TextSpan(
          text: teks,
          style: HurufSeluler.isi(
            10,
            warna: WarnaSeluler.teks2,
          ).copyWith(backgroundColor: WarnaSeluler.dasar),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      for (var kolom = 0; kolom < 4; kolom++) {
        final kotak = Rect.fromLTWH(
          size.width - (kolom + 1) * (t.width + 6) + 6,
          math.max(0, y - t.height),
          t.width,
          t.height,
        );
        if (kotak.left < 0 || terisi.any(kotak.overlaps)) continue;
        t.paint(c, kotak.topLeft);
        terisi.add(kotak);
        break;
      }
      t.dispose();
    }
  }

  @override
  bool shouldRepaint(PelukisTeknikalHp lama) =>
      !identical(lama.data, data) ||
      lama.hanyaPanel != hanyaPanel ||
      lama.histogram != histogram ||
      lama.ma50 != ma50;
}
