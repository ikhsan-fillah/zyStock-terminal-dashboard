/// Painter satu kartu contoh tab Teknikal: candle, volume, panel Stoch RSI
/// atau MACD, dan anotasi (garis level, garis tren, label, lingkaran
/// persilangan, divergensi, garis vertikal). Mengikuti artboard 7b, 7c, 7d.
/// Pola menggambar meniru `lib/features/utama/chart/painter_chart.dart`
/// tanpa mengubahnya.
///
/// Tanpa grid, sumbu harga, atau tooltip (USULAN, sama dengan desain): kartu
/// bersifat ilustrasi dan harganya tanpa satuan.
library;

import 'dart:math' as math;

import 'dart:ui' show PointMode;

import 'package:flutter/rendering.dart';

import '../../ui/tema/zy_colors.dart';
import '../../ui/tema/zy_text.dart';
import 'logika_teknikal.dart';
import 'model_contoh.dart';

/// Ukuran grafik satu kartu (piksel logis, dari artboard lebar 1440).
class UkuranGrafik {
  const UkuranGrafik._(this.tinggiHarga, this.tinggiVolume, this.tinggiBawah);

  /// Ukuran untuk [panel]: Chart 150 (volume 36 di dalamnya), Stoch RSI 150
  /// (volume 30) + 78, MACD 120 + 100.
  factory UkuranGrafik.untuk(JenisPanel panel) => switch (panel) {
    JenisPanel.volume => const UkuranGrafik._(150, 36, 0),
    JenisPanel.stochRsi => const UkuranGrafik._(150, 30, 78),
    JenisPanel.macd ||
    JenisPanel.histogram => const UkuranGrafik._(120, 0, 100),
  };

  /// Tinggi panel harga, termasuk pita volume di bawah candle.
  final double tinggiHarga;

  /// Tinggi pita volume (0 bila tidak ada).
  final double tinggiVolume;

  /// Tinggi panel indikator di bawah (0 bila tidak ada).
  final double tinggiBawah;

  /// Jarak antara panel harga dan panel indikator.
  static const double jarak = 6;

  /// Jarak candle ke pita volume.
  static const double jarakVolume = 4;

  /// Tinggi seluruh grafik.
  double get total => tinggiHarga + (tinggiBawah > 0 ? jarak + tinggiBawah : 0);

  /// Tinggi area candle.
  double get tinggiCandle =>
      tinggiHarga - (tinggiVolume > 0 ? tinggiVolume + jarakVolume : 0);

  /// y atas panel indikator.
  double get atasBawah => tinggiHarga + jarak;
}

/// Gaya teks anotasi (mono, tanpa warna; warna diberi saat menggambar).
const TextStyle _gayaMono = TextStyle(
  fontFamily: ZyText.mono,
  fontFamilyFallback: ZyText.cadangan,
  fontSize: 10,
  height: 1,
);

enum _Rata { kiri, tengah, kanan }

/// Menggambar [teks] dengan garis dasar di [baseline]. [halo] menggambar
/// tepi 4 px warna panel dulu supaya terbaca di atas candle (pengganti
/// `paint-order: stroke` di artboard).
void _teks(
  Canvas c,
  String teks,
  double x,
  double baseline,
  Color warna, {
  double ukuran = 10,
  _Rata rata = _Rata.kiri,
  bool halo = true,
}) {
  final gaya = _gayaMono.copyWith(fontSize: ukuran);
  final isi = TextPainter(
    text: TextSpan(
      text: teks,
      style: gaya.copyWith(color: warna),
    ),
    textDirection: TextDirection.ltr,
  )..layout();
  final naik = isi.computeDistanceToActualBaseline(TextBaseline.alphabetic);
  final dx = switch (rata) {
    _Rata.kiri => x,
    _Rata.tengah => x - isi.width / 2,
    _Rata.kanan => x - isi.width,
  };
  final pos = Offset(dx, baseline - naik);
  if (halo) {
    final tepi = TextPainter(
      text: TextSpan(
        text: teks,
        style: gaya.copyWith(
          foreground: Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 4
            ..strokeJoin = StrokeJoin.round
            ..color = ZyColors.panel,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tepi.paint(c, pos);
    tepi.dispose();
  }
  isi.paint(c, pos);
  isi.dispose();
}

/// Garis putus-putus sepanjang [titik] (pola [panjang]-[jeda] menyambung
/// antarsegmen).
void _polyPutus(
  Canvas c,
  List<Offset> titik,
  Paint cat, {
  required double panjang,
  required double jeda,
}) {
  if (titik.length < 2) return;
  final path = Path()..moveTo(titik.first.dx, titik.first.dy);
  for (final t in titik.skip(1)) {
    path.lineTo(t.dx, t.dy);
  }
  for (final m in path.computeMetrics()) {
    var d = 0.0;
    while (d < m.length) {
      c.drawPath(m.extractPath(d, math.min(d + panjang, m.length)), cat);
      d += panjang + jeda;
    }
  }
}

void _putus(
  Canvas c,
  Offset a,
  Offset b,
  Paint cat, {
  double panjang = 4,
  double jeda = 3,
}) => _polyPutus(c, [a, b], cat, panjang: panjang, jeda: jeda);

Paint _garis(Color warna, double lebar) => Paint()
  ..color = warna
  ..strokeWidth = lebar
  ..style = PaintingStyle.stroke
  ..strokeCap = StrokeCap.butt
  ..isAntiAlias = true;

/// Painter kartu contoh.
class PainterKartu extends CustomPainter {
  /// Membuat painter untuk [kartu] dengan [deret] indikator hasil
  /// `hitungDeret` dan [lingkaran] hasil `persilanganKartu`.
  PainterKartu({
    required this.kartu,
    required this.deret,
    required this.lingkaran,
  });

  /// Kartu yang digambar.
  final KartuContoh kartu;

  /// Deret indikator (null untuk Chart).
  final DeretKartu? deret;

  /// Indeks persilangan yang dilingkari.
  final List<int> lingkaran;

  @override
  void paint(Canvas canvas, Size size) {
    final u = UkuranGrafik.untuk(kartu.panel);
    final sx = SkalaX(lebar: size.width, jumlahBar: kartu.bar.length);
    final pad = kartu.panel == JenisPanel.volume
        ? (bawah: 0.10, atas: 0.14)
        : (bawah: 0.06, atas: 0.06);
    final r = rentangHarga(kartu.bar, padBawah: pad.bawah, padAtas: pad.atas);
    final sy = SkalaY(
      min: r.min,
      maks: r.maks,
      atas: 0,
      tinggi: u.tinggiCandle,
    );

    canvas.save();
    canvas.clipRect(Offset.zero & size);
    _candle(canvas, sx, sy);
    if (u.tinggiVolume > 0) _volume(canvas, sx, u);
    if (kartu.panel == JenisPanel.volume) _anotasiChart(canvas, size, sx, sy);

    switch (deret) {
      case DeretStoch(:final hasil):
        _stoch(canvas, size, sx, sy, u, hasil.k, hasil.d);
      case DeretMacd(:final hasil):
        _macd(
          canvas,
          size,
          sx,
          sy,
          u,
          hasil.garis,
          hasil.sinyal,
          hasil.histogram,
        );
      case null:
        break;
    }
    canvas.restore();
  }

  void _candle(Canvas c, SkalaX sx, SkalaY sy) {
    final badan = sx.lebarBadan;
    for (var i = 0; i < kartu.bar.length; i++) {
      final b = kartu.bar[i];
      final warna = b.c >= b.o ? ZyColors.up : ZyColors.down;
      final x = sx.x(i);
      c.drawLine(Offset(x, sy.y(b.h)), Offset(x, sy.y(b.l)), _garis(warna, 1));
      final atas = sy.y(math.max(b.o, b.c));
      final bawah = sy.y(math.min(b.o, b.c));
      c.drawRect(
        Rect.fromLTRB(
          x - badan / 2,
          atas,
          x + badan / 2,
          math.max(bawah, atas + 1),
        ),
        Paint()..color = warna,
      );
    }
  }

  void _volume(Canvas c, SkalaX sx, UkuranGrafik u) {
    final maks = kartu.bar.fold<double>(0, (m, b) => math.max(m, b.v));
    if (maks <= 0) return;
    final dasar = u.tinggiHarga;
    final badan = sx.lebarBadan;
    for (var i = 0; i < kartu.bar.length; i++) {
      final b = kartu.bar[i];
      final t = b.v / maks * u.tinggiVolume;
      final x = sx.x(i);
      c.drawRect(
        Rect.fromLTRB(x - badan / 2, dasar - t, x + badan / 2, dasar),
        Paint()..color = b.c >= b.o ? ZyColors.volUp : ZyColors.volDown,
      );
    }
  }

  void _anotasiChart(Canvas c, Size size, SkalaX sx, SkalaY sy) {
    final cat = _garis(ZyColors.warn, 1);
    for (final g in kartu.garisLevel) {
      final y = sy.y(g.harga);
      _putus(c, Offset(0, y), Offset(size.width, y), cat);
      _teks(c, g.label, 3, y - 3, ZyColors.warn, ukuran: 9.5);
    }
    for (final g in kartu.garisMiring) {
      _putus(
        c,
        Offset(sx.x(g.i0), sy.y(g.h0)),
        Offset(sx.x(g.i1), sy.y(g.h1)),
        cat,
      );
    }
    for (final l in kartu.label) {
      final x = sx
          .x(l.i)
          .clamp(14.0, math.max(14.0, size.width - 14))
          .toDouble();
      final baseline = switch (l.posisi) {
        PosisiLabel.atas => sy.y(tertinggiSekitar(kartu.bar, l.i)) - 5,
        PosisiLabel.bawah => sy.y(terendahSekitar(kartu.bar, l.i)) + 12,
      };
      _teks(c, l.teks, x, baseline, ZyColors.text, rata: _Rata.tengah);
    }
  }

  /// Garis tidak putus kecuali di nilai null.
  List<List<Offset>> _ruas(
    List<double?> nilai,
    SkalaX sx,
    double Function(double) y,
  ) {
    final hasil = <List<Offset>>[];
    var kini = <Offset>[];
    for (var i = 0; i < nilai.length; i++) {
      final v = nilai[i];
      if (v == null) {
        if (kini.isNotEmpty) hasil.add(kini);
        kini = <Offset>[];
      } else {
        kini.add(Offset(sx.x(i), y(v)));
      }
    }
    if (kini.isNotEmpty) hasil.add(kini);
    return hasil;
  }

  void _penuh(Canvas c, List<List<Offset>> ruas, Paint cat) {
    for (final r in ruas) {
      if (r.length < 2) continue;
      c.drawPoints(PointMode.polygon, r, cat);
    }
  }

  void _stoch(
    Canvas c,
    Size size,
    SkalaX sx,
    SkalaY sy,
    UkuranGrafik u,
    List<double?> k,
    List<double?> d,
  ) {
    final si = SkalaY(
      min: 0,
      maks: 100,
      atas: u.atasBawah,
      tinggi: u.tinggiBawah,
    );
    final batas = _garis(ZyColors.mute, 1);
    for (final v in const [80.0, 20.0]) {
      final y = si.y(v);
      _putus(
        c,
        Offset(0, y),
        Offset(size.width, y),
        batas,
        panjang: 3,
        jeda: 3,
      );
      _teks(
        c,
        v.toInt().toString(),
        size.width - 2,
        y - 2,
        ZyColors.mute,
        ukuran: 8.5,
        rata: _Rata.kanan,
        halo: false,
      );
    }
    for (final r in _ruas(d, sx, si.y)) {
      _polyPutus(c, r, _garis(ZyColors.warn, 1.5), panjang: 4, jeda: 2);
    }
    _penuh(c, _ruas(k, sx, si.y), _garis(ZyColors.accent, 1.5));
    _lingkaran(c, k, sx, si.y, 4.5);
    _divergensi(c, sx, sy, si, u, k, '%K');
  }

  void _macd(
    Canvas c,
    Size size,
    SkalaX sx,
    SkalaY sy,
    UkuranGrafik u,
    List<double?> garis,
    List<double?> sinyal,
    List<double?> histogram,
  ) {
    final hanyaHistogram = kartu.panel == JenisPanel.histogram;
    final maks = maksSimetris(
      hanyaHistogram ? [histogram] : [garis, sinyal, histogram],
    );
    final si = SkalaY(
      min: -maks,
      maks: maks,
      atas: u.atasBawah,
      tinggi: u.tinggiBawah,
    );
    final y0 = si.y(0);
    _putus(
      c,
      Offset(0, y0),
      Offset(size.width, y0),
      _garis(ZyColors.mute, 1),
      panjang: 3,
      jeda: 3,
    );
    _teks(
      c,
      '0',
      size.width - 2,
      y0 - 2,
      ZyColors.mute,
      ukuran: 8.5,
      rata: _Rata.kanan,
      halo: false,
    );

    final badan = sx.lebarBadan;
    for (var i = 0; i < histogram.length; i++) {
      final h = histogram[i];
      if (h == null) continue;
      final x = sx.x(i);
      final y = si.y(h);
      c.drawRect(
        Rect.fromLTRB(
          x - badan / 2,
          math.min(y, y0),
          x + badan / 2,
          math.max(y, y0),
        ),
        Paint()
          ..color = (h >= 0 ? ZyColors.up : ZyColors.down).withValues(
            alpha: 0.55,
          ),
      );
    }
    if (!hanyaHistogram) {
      _penuh(c, _ruas(garis, sx, si.y), _garis(ZyColors.accent, 1.3));
      for (final r in _ruas(sinyal, sx, si.y)) {
        _polyPutus(c, r, _garis(ZyColors.warn, 1.3), panjang: 3, jeda: 2);
      }
      _lingkaran(c, garis, sx, si.y, 4);
      _divergensi(c, sx, sy, si, u, garis, 'MACD');
    }
    _garisVertikal(c, size, sx);
  }

  void _lingkaran(
    Canvas c,
    List<double?> nilai,
    SkalaX sx,
    double Function(double) y,
    double radius,
  ) {
    final cat = _garis(ZyColors.text, 1.3);
    for (final i in lingkaran) {
      final v = i < nilai.length ? nilai[i] : null;
      if (v == null) continue;
      c.drawCircle(Offset(sx.x(i), y(v)), radius, cat);
    }
  }

  void _divergensi(
    Canvas c,
    SkalaX sx,
    SkalaY sy,
    SkalaY si,
    UkuranGrafik u,
    List<double?> ind,
    String namaInd,
  ) {
    final d = kartu.divergensi;
    if (d == null) return;
    final cat = _garis(ZyColors.text, 1.5);
    final puncak = d.jenis == JenisDivergensi.puncak;
    double harga(int i) => puncak ? kartu.bar[i].h : kartu.bar[i].l;

    final p0 = Offset(sx.x(d.hargaI0), sy.y(harga(d.hargaI0)));
    final p1 = Offset(sx.x(d.hargaI1), sy.y(harga(d.hargaI1)));
    c.drawLine(p0, p1, cat);
    final labelHarga = d.labelHarga;
    if (labelHarga != null) {
      final m = (p0 + p1) / 2;
      _teks(
        c,
        'harga: $labelHarga',
        m.dx,
        puncak ? m.dy - 7 : m.dy + 14,
        ZyColors.text,
        rata: _Rata.tengah,
      );
    }

    final v0 = ind[d.indI0];
    final v1 = ind[d.indI1];
    if (v0 == null || v1 == null) return;
    final q0 = Offset(sx.x(d.indI0), si.y(v0));
    final q1 = Offset(sx.x(d.indI1), si.y(v1));
    c.drawLine(q0, q1, cat);
    final labelInd = d.labelIndikator;
    if (labelInd != null) {
      final m = (q0 + q1) / 2;
      // Garis di separuh bawah panel: label di atasnya; sebaliknya di bawah.
      final diBawah = m.dy > u.atasBawah + u.tinggiBawah / 2;
      _teks(
        c,
        '$namaInd: $labelInd',
        m.dx,
        diBawah ? m.dy - 6 : m.dy + 13,
        ZyColors.text,
        rata: _Rata.tengah,
      );
    }
  }

  void _garisVertikal(Canvas c, Size size, SkalaX sx) {
    final cat = _garis(ZyColors.text.withValues(alpha: 0.6), 1);
    final daftar = kartu.garisVertikal;
    for (var n = 0; n < daftar.length; n++) {
      final g = daftar[n];
      final x = sx.x(g.i);
      _putus(c, Offset(x, 0), Offset(x, size.height), cat, panjang: 2, jeda: 3);
      final dekatKanan = x > size.width - 70;
      final rata = daftar.length > 1
          ? (n == 0 ? _Rata.kanan : _Rata.kiri)
          : (dekatKanan ? _Rata.kanan : _Rata.kiri);
      final dx = rata == _Rata.kanan ? x - 3 : x + 3;
      _teks(c, g.label, dx, 10, ZyColors.text, rata: rata);
    }
  }

  @override
  bool shouldRepaint(PainterKartu old) =>
      !identical(old.kartu, kartu) || !identical(old.deret, deret);
}
