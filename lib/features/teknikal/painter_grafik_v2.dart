/// Painter satu grafik versi 2 (enam sub tab baru): candle, volume, garis
/// indikator, pita, level, anotasi, dan panel bawah dalam satu kanvas. Bagian
/// 3.2 `docs/teknikal-edukasi/implementasi-sub-tab-baru-2026-11-27.md`,
/// mengikuti artboard 7f sampai 7k.
///
/// Painter versi 1 (`painter_kartu.dart`) sengaja tidak diubah, jadi pembantu
/// teks dan garis putus di sini berdiri sendiri. Tanpa grid, sumbu harga, atau
/// tooltip.
library;

import 'dart:math' as math;

import 'package:flutter/rendering.dart';

import '../../core/chart/nada_histogram.dart';
import '../../ui/tema/zy_colors.dart';
import '../../ui/tema/zy_text.dart';
import 'logika_teknikal.dart';
import 'model_contoh.dart';
import 'model_contoh_v2.dart';

/// Token warna JSON ke `ZyColors` (semua punya padanan bernama sama).
Color warnaContoh(WarnaContoh w) => switch (w) {
  WarnaContoh.accent => ZyColors.accent,
  WarnaContoh.warn => ZyColors.warn,
  WarnaContoh.up => ZyColors.up,
  WarnaContoh.down => ZyColors.down,
  WarnaContoh.text => ZyColors.text,
  WarnaContoh.mute => ZyColors.mute,
  WarnaContoh.ml => ZyColors.ml,
};

/// Latar panel bawah: sedikit lebih gelap dari `panel`. USULAN: artboard
/// memakai warna yang tidak ada di ZyColors, `bg1` token terdekatnya.
const Color latarPanelBawahV2 = ZyColors.bg1;

const TextStyle _gayaMono = TextStyle(
  fontFamily: ZyText.mono,
  fontFamilyFallback: ZyText.cadangan,
  fontSize: 11,
  height: 1,
);

TextPainter _ukur(String teks, TextStyle gaya) => TextPainter(
  text: TextSpan(text: teks, style: gaya),
  textDirection: TextDirection.ltr,
)..layout();

/// Menggambar [teks] dengan garis dasar di [baseline]. [halo] memberi tepi 4 px
/// warna panel supaya terbaca di atas candle.
void _teks(
  Canvas c,
  String teks,
  double x,
  double baseline,
  Color warna, {
  RataLabel rata = RataLabel.kiri,
  bool halo = true,
}) {
  final isi = _ukur(teks, _gayaMono.copyWith(color: warna));
  final naik = isi.computeDistanceToActualBaseline(TextBaseline.alphabetic);
  final dx = switch (rata) {
    RataLabel.kiri => x,
    RataLabel.tengah => x - isi.width / 2,
    RataLabel.kanan => x - isi.width,
  };
  final pos = Offset(dx, baseline - naik);
  if (halo) {
    final tepi = _ukur(
      teks,
      _gayaMono.copyWith(
        foreground: Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4
          ..strokeJoin = StrokeJoin.round
          ..color = ZyColors.panel,
      ),
    );
    tepi.paint(c, pos);
    tepi.dispose();
  }
  isi.paint(c, pos);
  isi.dispose();
}

Paint _cat(Color warna, double lebar) => Paint()
  ..color = warna
  ..strokeWidth = lebar
  ..style = PaintingStyle.stroke
  ..isAntiAlias = true;

/// Menggambar [path] penuh, atau putus-putus mengikuti [pola] (garis, celah,
/// berulang).
void _jalur(Canvas c, Path path, Paint cat, [PolaPutus? pola]) {
  if (pola == null || pola.isEmpty) {
    c.drawPath(path, cat);
    return;
  }
  for (final m in path.computeMetrics()) {
    var d = 0.0;
    var k = 0;
    while (d < m.length) {
      final panjang = pola[k % pola.length];
      if (k.isEven) {
        c.drawPath(m.extractPath(d, math.min(d + panjang, m.length)), cat);
      }
      d += panjang;
      k++;
    }
  }
}

void _garis(Canvas c, Offset a, Offset b, Paint cat, [PolaPutus? pola]) =>
    _jalur(
      c,
      Path()
        ..moveTo(a.dx, a.dy)
        ..lineTo(b.dx, b.dy),
      cat,
      pola,
    );

/// WI1, WI2. Gaya pengganti untuk dua garis panel bawah: keduanya garis
/// penuh, garis pertama digambar di atas garis kedua.
class GayaDuaGaris {
  /// Membuat gaya.
  const GayaDuaGaris({
    required this.warna1,
    required this.tebal1,
    required this.warna2,
    required this.tebal2,
    this.warnaAcuan,
  });

  /// Warna dan tebal garis pertama (%K atau MACD).
  final Color warna1;
  final double tebal1;

  /// Warna dan tebal garis kedua (%D atau sinyal).
  final Color warna2;
  final double tebal2;

  /// WI6. Warna garis acuan panel; null memakai warna bawaan.
  final Color? warnaAcuan;

  @override
  bool operator ==(Object other) =>
      other is GayaDuaGaris &&
      other.warna1 == warna1 &&
      other.tebal1 == tebal1 &&
      other.warna2 == warna2 &&
      other.tebal2 == tebal2 &&
      other.warnaAcuan == warnaAcuan;

  @override
  int get hashCode => Object.hash(warna1, tebal1, warna2, tebal2, warnaAcuan);
}

/// Painter satu grafik versi 2.
class PainterGrafikV2 extends CustomPainter {
  /// Membuat painter untuk [grafik] dengan [deret] hasil `hitungDeretGrafik`.
  PainterGrafikV2({
    required this.grafik,
    required this.deret,
    this.gaya,
    this.histogram,
    this.histogramSebelum,
  });

  /// Gaya dua garis panel bawah; null menggambar menurut [grafik].
  final GayaDuaGaris? gaya;

  /// WI3. Histogram sejajar bar, digambar dari garis nol; null tanpa batang.
  final List<double?>? histogram;

  /// WI4. Nilai histogram sebelum bar pertama.
  final double? histogramSebelum;

  /// Grafik yang digambar.
  final GrafikContoh grafik;

  /// Deret indikator hasil hitung app.
  final DeretGrafik deret;

  @override
  void paint(Canvas canvas, Size size) {
    final sx = SkalaX(lebar: size.width, jumlahBar: grafik.bar.length);
    final sy = SkalaHargaLog(
      skalaLog: grafik.skalaLog,
      tengahLog: grafik.tengahLog,
      atas: 0,
      tinggi: grafik.tinggiHarga,
    );
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    // Urutan gambar mengikuti bagian 3.2.
    _garisVertikal(canvas, size, sx);
    _kotak(canvas, sx, sy);
    _isiPita(canvas, sx, sy);
    _garisLevel(canvas, size, sy);
    _garisMiring(canvas, sx, sy);
    _candle(canvas, sx, sy);
    _garisIndikator(canvas, sx, sy);
    _lingkaranHarga(canvas, sx, sy);
    _volume(canvas, sx);
    _labelLevel(canvas, size, sy);
    _labelBar(canvas, sx, sy);
    _panelBawah(canvas, size, sx);
    canvas.restore();
  }

  void _garisVertikal(Canvas c, Size size, SkalaX sx) {
    final cat = _cat(ZyColors.text.withValues(alpha: 0.5), 1);
    final daftar = grafik.garisVertikal;
    for (final (n, g) in daftar.indexed) {
      final x = sx.x(g.i);
      _garis(c, Offset(x, 14), Offset(x, size.height), cat, const [2, 3]);
      final letak = letakLabelVertikal(
        urutan: n,
        jumlah: daftar.length,
        xGaris: x,
        lebar: size.width,
      );
      _teks(c, g.label, letak.x, 11, ZyColors.text, rata: letak.rata);
    }
  }

  void _kotak(Canvas c, SkalaX sx, SkalaNilai sy) {
    for (final (k, kotak) in grafik.kotak.indexed) {
      var tinggi = double.negativeInfinity;
      var rendah = double.infinity;
      for (var i = kotak.i0; i <= kotak.i1; i++) {
        tinggi = math.max(tinggi, grafik.bar[i].h);
        rendah = math.min(rendah, grafik.bar[i].l);
      }
      final kiri = sx.x(kotak.i0) - 0.55 * sx.slot;
      final kanan = sx.x(kotak.i1) + 0.55 * sx.slot;
      final persegi = RRect.fromLTRBR(
        kiri,
        sy.y(tinggi) - 6,
        kanan,
        sy.y(rendah) + 6,
        const Radius.circular(3),
      );
      c.drawRRect(
        persegi,
        Paint()..color = ZyColors.accent.withValues(alpha: 0.10),
      );
      _jalur(
        c,
        Path()..addRRect(persegi),
        _cat(ZyColors.accent.withValues(alpha: 0.7), 1),
        const [3, 2],
      );
      // Baris paling atas supaya label tidak menimpa candle.
      _teks(
        c,
        kotak.teks,
        kanan,
        13.0 + 12 * k,
        ZyColors.text,
        rata: RataLabel.kanan,
      );
    }
  }

  void _isiPita(Canvas c, SkalaX sx, SkalaNilai sy) {
    final atas = deret.pitaAtas, bawah = deret.pitaBawah;
    if (atas == null || bawah == null) return;
    final titik = [
      for (var i = 0; i < atas.length; i++)
        if (atas[i] case final v?) Offset(sx.x(i), sy.y(v)),
      for (var i = bawah.length - 1; i >= 0; i--)
        if (bawah[i] case final v?) Offset(sx.x(i), sy.y(v)),
    ];
    if (titik.length < 3) return;
    c.drawPath(
      Path()..addPolygon(titik, true),
      Paint()..color = ZyColors.accent.withValues(alpha: 0.08),
    );
  }

  void _garisLevel(Canvas c, Size size, SkalaNilai sy) {
    final cat = _cat(ZyColors.warn, 1.3);
    for (final g in grafik.garisLevel) {
      final y = sy.y(g.harga);
      _garis(c, Offset(0, y), Offset(size.width, y), cat, const [5, 3]);
    }
  }

  void _garisMiring(Canvas c, SkalaX sx, SkalaNilai sy) {
    final cat = _cat(ZyColors.warn, 1.5);
    for (final g in grafik.garisMiring) {
      _garis(
        c,
        Offset(sx.x(g.i0), sy.y(g.h0)),
        Offset(sx.x(g.i1), sy.y(g.h1)),
        cat,
        const [5, 3],
      );
    }
  }

  void _candle(Canvas c, SkalaX sx, SkalaNilai sy) {
    final badan = sx.lebarBadan;
    for (final (i, b) in grafik.bar.indexed) {
      final warna = b.c >= b.o ? ZyColors.up : ZyColors.down;
      final x = sx.x(i);
      c.drawLine(Offset(x, sy.y(b.h)), Offset(x, sy.y(b.l)), _cat(warna, 1));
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

  /// Polyline [nilai]; null memutus garis.
  void _deret(
    Canvas c,
    List<double?> nilai,
    SkalaX sx,
    double Function(double) y,
    Paint cat, [
    PolaPutus? pola,
  ]) {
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
    _jalur(c, path, cat, pola);
  }

  void _garisIndikator(Canvas c, SkalaX sx, SkalaNilai sy) {
    final tepi = _cat(ZyColors.accent, 1.2);
    for (final pita in [deret.pitaAtas, deret.pitaBawah]) {
      if (pita != null) _deret(c, pita, sx, sy.y, tepi);
    }
    for (final (i, g) in grafik.garis.indexed) {
      _deret(
        c,
        deret.garis[i],
        sx,
        sy.y,
        _cat(warnaContoh(g.warna), g.tebal),
        g.putus,
      );
    }
  }

  void _lingkaranHarga(Canvas c, SkalaX sx, SkalaNilai sy) {
    final cat = _cat(ZyColors.text, 1.5);
    for (final l in grafik.lingkaran) {
      c.drawCircle(Offset(sx.x(l.i), sy.y(l.harga)), 6, cat);
    }
  }

  /// Volume rata bawah di blok volume; jarak 6 di atasnya bagian dari
  /// `tinggiVolume`. Warna `volUp`/`volDown` sudah redup seperti desain
  /// (naik atau turun dengan opasitas 0,45), sama dengan painter versi 1.
  void _volume(Canvas c, SkalaX sx) {
    final garis = deret.garisVolume;
    var maks = grafik.bar.fold<double>(0, (m, b) => math.max(m, b.v));
    for (final v in garis ?? const <double?>[]) {
      if (v != null) maks = math.max(maks, v);
    }
    if (maks <= 0) return;
    final dasar = grafik.tinggiHarga + grafik.tinggiVolume;
    final penuh = grafik.tinggiVolume - 6;
    double y(double v) => dasar - v / maks * penuh;
    final badan = sx.lebarBadan;
    for (final (i, b) in grafik.bar.indexed) {
      final x = sx.x(i);
      c.drawRect(
        Rect.fromLTRB(x - badan / 2, y(b.v), x + badan / 2, dasar),
        Paint()..color = b.c >= b.o ? ZyColors.volUp : ZyColors.volDown,
      );
    }
    final gv = grafik.garisVolume;
    if (garis != null && gv != null) {
      _deret(c, garis, sx, y, _cat(warnaContoh(gv.warna), 1.3), const [3, 2]);
    }
  }

  void _labelLevel(Canvas c, Size size, SkalaNilai sy) {
    for (final g in grafik.garisLevel) {
      final kanan = g.sisiLabel == SisiLabel.kanan;
      _teks(
        c,
        g.label,
        kanan ? size.width - 3 : 3,
        sy.y(g.harga) - 3,
        ZyColors.warn,
        rata: kanan ? RataLabel.kanan : RataLabel.kiri,
      );
    }
  }

  void _labelBar(Canvas c, SkalaX sx, SkalaNilai sy) {
    for (final l in grafik.label) {
      final ukuran = _ukur(l.teks, _gayaMono);
      final letak = letakLabelBar(sx, l.i, ukuran.width);
      ukuran.dispose();
      final bar = [for (final q in letak.bar) grafik.bar[q]];
      final baseline = switch (l.posisi) {
        PosisiLabel.atas => sy.y(bar.map((b) => b.h).reduce(math.max)) - 6,
        PosisiLabel.bawah => sy.y(bar.map((b) => b.l).reduce(math.min)) + 14,
      };
      _teks(c, l.teks, letak.x, baseline, ZyColors.text, rata: letak.rata);
    }
  }

  void _panelBawah(Canvas c, Size size, SkalaX sx) {
    final panel = grafik.panelBawah;
    if (panel == null) return;
    final atas = grafik.tinggiHarga + grafik.tinggiVolume + jarakPanelBawahV2;
    // Rentang tegak diperlebar bila histogram melewati min atau maks.
    var min = panel.min, maks = panel.maks;
    for (final v in histogram ?? const <double?>[]) {
      if (v == null) continue;
      min = math.min(min, v);
      maks = math.max(maks, v);
    }
    final skala = SkalaY(
      min: min,
      maks: maks,
      atas: atas,
      tinggi: panel.tinggi,
    );
    c.drawRect(
      Rect.fromLTWH(0, atas, size.width, panel.tinggi),
      Paint()..color = latarPanelBawahV2,
    );
    final catAcuan = _cat(gaya?.warnaAcuan ?? ZyColors.mute, 1);
    for (final a in panel.acuanGaris) {
      final y = skala.y(a.nilai);
      _garis(c, Offset(0, y), Offset(size.width, y), catAcuan, const [3, 3]);
      _teks(
        c,
        a.teks,
        size.width - 3,
        y - 2,
        ZyColors.mute,
        rata: RataLabel.kanan,
        halo: false,
      );
    }
    final batang = panel.batang;
    final nilaiBatang = deret.batang;
    if (batang != null && nilaiBatang != null) {
      final badan = sx.lebarBadan;
      final y0 = skala.y(0);
      for (final (i, v) in nilaiBatang.indexed) {
        if (v == null) continue;
        final x = sx.x(i);
        final y1 = skala.y(math.min(v, panel.maks));
        c.drawRect(
          Rect.fromLTRB(
            x - badan / 2,
            y1,
            x + badan / 2,
            y1 + math.max(1, y0 - y1),
          ),
          Paint()
            ..color = (v >= batang.ambang ? ZyColors.warn : ZyColors.mute)
                .withValues(alpha: 0.85),
        );
      }
    }
    _batangHistogram(c, sx, skala);
    final g = gaya;
    if (g != null && panel.deret.length == 2) {
      // Garis kedua dulu supaya garis pertama di atasnya.
      _deret(c, deret.panel[1], sx, skala.y, _cat(g.warna2, g.tebal2));
      _deret(c, deret.panel[0], sx, skala.y, _cat(g.warna1, g.tebal1));
    } else {
      for (final (i, d) in panel.deret.indexed) {
        _deret(
          c,
          deret.panel[i],
          sx,
          skala.y,
          _cat(warnaContoh(d.warna), 1.5),
          d.putus,
        );
      }
    }
    final catLingkaran = _cat(ZyColors.text, 1.4);
    for (final l in panel.lingkaran) {
      c.drawCircle(Offset(sx.x(l.i), skala.y(l.nilai)), 5, catLingkaran);
    }
    _teks(c, panel.judul, 4, atas + 12, ZyColors.mute, halo: false);
  }

  /// WI3, WI4. Batang histogram dari garis nol ke atas dan ke bawah.
  void _batangHistogram(Canvas c, SkalaX sx, SkalaY skala) {
    final nilai = histogram;
    if (nilai == null) return;
    final badan = sx.lebarBadan;
    final y0 = skala.y(0);
    for (final (i, v) in nilai.indexed) {
      if (v == null) continue;
      final x = sx.x(i);
      final y = skala.y(v);
      final sebelum = i > 0 ? nilai[i - 1] : histogramSebelum;
      c.drawRect(
        Rect.fromLTRB(
          x - badan / 2,
          math.min(y, y0),
          x + badan / 2,
          math.max(y, y0),
        ),
        Paint()..color = ZyColors.histogram(nadaHistogram(v, sebelum)),
      );
    }
  }

  /// Gambar ulang hanya bila grafik atau deretnya berganti; perubahan ukuran
  /// sudah memicu gambar ulang sendiri.
  @override
  bool shouldRepaint(PainterGrafikV2 old) =>
      !identical(old.grafik, grafik) ||
      !identical(old.deret, deret) ||
      old.gaya != gaya ||
      !identical(old.histogram, histogram) ||
      old.histogramSebelum != histogramSebelum;
}
