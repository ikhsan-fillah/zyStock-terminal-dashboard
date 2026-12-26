/// Pelukis chart candle HP. Geometrinya `SceneChart` yang sama dengan desktop;
/// hanya warna, huruf, dan label yang memakai tema HP (painter desktop memakai
/// tema desktop, yang dilarang di kode HP).
///
/// Warna bukan satu-satunya penanda: candle turun berongga, MA50 putus-putus,
/// dan tiap garis berlabel teks di tepi kanan.
library;

import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/chart/label_sumbu.dart';
import '../../core/chart/tata_letak_chart.dart';
import '../../core/format/format_angka.dart';
import '../../core/seluler/detail_saham.dart';
import '../../core/seluler/garis_putus.dart';
import '../../core/seluler/teks_ringkasan.dart';
import '../../data/models/swing_analisa.dart';
import '../../ui/tema_seluler/huruf_seluler.dart';
import '../../ui/tema_seluler/warna_seluler.dart';
import '../utama/chart/scene_chart.dart';

/// Level S/R per sisi yang digambar di HP (USULAN: layar sempit).
const int _levelSrHp = 2;

/// Harga level analisa swing, untuk rentang sumbu.
List<double> levelSwing(SwingAnalisa? a) =>
    a == null ? const [] : [?a.zonaBawah, ?a.zonaAtas, ?a.sl, ?a.tp1, ?a.tp2];

typedef _Label = ({double y, String teks, Color latar, Color warna});

/// Menggambar jalur putus-putus.
void _putus(
  Canvas c,
  Path jalur,
  Paint cat, {
  double isi = 6,
  double jeda = 5,
}) {
  for (final m in jalur.computeMetrics()) {
    for (var d = 0.0; d < m.length; d += isi + jeda) {
      c.drawPath(m.extractPath(d, math.min(d + isi, m.length)), cat);
    }
  }
}

Paint _garis(Color warna, [double tebal = 1.8]) => Paint()
  ..color = warna
  ..style = PaintingStyle.stroke
  ..strokeWidth = tebal
  ..strokeJoin = StrokeJoin.round;

/// Chart candle beserta garis, level, dan panel indikator.
class PelukisCandle extends CustomPainter {
  /// Membuat pelukis.
  const PelukisCandle({
    required this.scene,
    this.swing,
    this.skalaTeks = TextScaler.noScaling,
    this.redup = false,
  });

  /// SC2: candle setengah tampak selama susur.
  final bool redup;

  /// Jendela yang digambar.
  final SceneChart scene;

  /// Analisa swing untuk garis level.
  final SwingAnalisa? swing;

  /// Skala teks sistem (dibatasi supaya label tetap muat).
  final TextScaler skalaTeks;

  double get _ukuranLabel => skalaTeks.scale(11).clamp(11, 14.5);

  TextPainter _teks(String teks, Color warna, [FontWeight? berat]) =>
      TextPainter(
        text: TextSpan(
          text: teks,
          style: HurufSeluler.isi(
            _ukuranLabel,
            berat: berat ?? FontWeight.w700,
            warna: warna,
            tinggi: 1.2,
          ),
        ),
        textDirection: TextDirection.ltr,
        maxLines: 1,
      )..layout();

  void _tulis(
    Canvas c,
    String teks,
    Offset kiriTengah,
    Color warna, {
    bool rataKanan = false,
  }) {
    final t = _teks(teks, warna);
    t.paint(
      c,
      Offset(
        rataKanan ? kiriTengah.dx - t.width : kiriTengah.dx,
        kiriTengah.dy - t.height / 2,
      ),
    );
    t.dispose();
  }

  void _deret(
    Canvas c,
    List<double?> nilai,
    double Function(double) y,
    Paint cat, {
    bool putus = false,
  }) {
    // Deret dipecah di bar yang nilainya null: garisnya putus, tidak disambung.
    final ruas = <List<TitikGaris>>[[]];
    for (var i = 0; i < scene.jumlah; i++) {
      final v = nilai[scene.global(i)];
      if (v == null) {
        ruas.add([]);
        continue;
      }
      ruas.last.add((x: scene.petaX.xTengah(i), y: y(v)));
    }
    // TT4: pola putus melekat pada data, tidak merayap saat chart digeser.
    final asalX = scene.global(0) * scene.petaX.slot;
    for (final titik in ruas) {
      if (putus) {
        for (final g in potonganPutus(titik, asalX: asalX)) {
          c.drawLine(Offset(g.x1, g.y1), Offset(g.x2, g.y2), cat);
        }
      } else if (titik.isNotEmpty) {
        final jalur = Path()..moveTo(titik.first.x, titik.first.y);
        for (final t in titik.skip(1)) {
          jalur.lineTo(t.x, t.y);
        }
        c.drawPath(jalur, cat);
      }
    }
  }

  /// Nilai terakhir deret di jendela, null bila belum terhitung.
  double? _ujung(List<double?> nilai) =>
      scene.jumlah == 0 ? null : nilai[scene.global(scene.jumlah - 1)];

  bool _terlihat(double v) =>
      v >= scene.petaHarga.terendah && v <= scene.petaHarga.tertinggi;

  void _mendatar(Canvas c, double v, Color warna) {
    if (!_terlihat(v)) return;
    final y = scene.petaHarga.y(v);
    _putus(
      c,
      Path()
        ..moveTo(0, y)
        ..lineTo(scene.lebarPlot, y),
      _garis(warna, 1.4),
    );
  }

  @override
  void paint(Canvas canvas, Size size) {
    final s = scene;
    if (s.jumlah == 0) return;
    final area = s.tata.harga;
    final a = swing;
    final labels = <_Label>[];
    void label(double? v, String teks, Color latar, Color warna) {
      if (v == null || !_terlihat(v)) return;
      labels.add((y: s.petaHarga.y(v), teks: teks, latar: latar, warna: warna));
    }

    canvas.save();
    canvas.clipRect(Rect.fromLTWH(0, area.atas, s.lebarPlot, area.tinggi));

    // Zona entry di belakang candle.
    final bawah = a?.zonaBawah, atas = a?.zonaAtas;
    if (bawah != null && atas != null) {
      canvas.drawRect(
        Rect.fromLTRB(
          0,
          s.petaHarga.y(math.max(bawah, atas)),
          s.lebarPlot,
          math.max(
            s.petaHarga.y(math.min(bawah, atas)),
            s.petaHarga.y(math.max(bawah, atas)) + 2,
          ),
        ),
        Paint()..color = WarnaSeluler.permukaan3,
      );
    }

    if (s.konfig.bollinger) {
      final cat = _garis(WarnaSeluler.teks3, 1);
      _deret(canvas, s.data.bollingerAtas, s.petaHarga.y, cat);
      _deret(canvas, s.data.bollingerTengah, s.petaHarga.y, cat, putus: true);
      _deret(canvas, s.data.bollingerBawah, s.petaHarga.y, cat);
    }

    final lebar = s.petaX.lebarBadan;
    for (var i = 0; i < s.jumlah; i++) {
      final b = s.data.bar[s.global(i)];
      final naik = b.close! > b.open!;
      final turun = b.close! < b.open!;
      final dasar = naik
          ? WarnaSeluler.naik
          : turun
          ? WarnaSeluler.turun
          : WarnaSeluler.teks2;
      // SC2: selama susur candle diredupkan.
      final warna = redup ? dasar.withValues(alpha: 0.5) : dasar;
      final x = s.petaX.xTengah(i);
      final yb = s.petaHarga.y(b.open!);
      final yt = s.petaHarga.y(b.close!);
      final atasBadan = math.min(yb, yt);
      final bawahBadan = math.max(math.max(yb, yt), atasBadan + 1);
      final sumbu = _garis(warna, 1);
      canvas.drawLine(
        Offset(x, s.petaHarga.y(b.high!)),
        Offset(x, atasBadan),
        sumbu,
      );
      canvas.drawLine(
        Offset(x, bawahBadan),
        Offset(x, s.petaHarga.y(b.low!)),
        sumbu,
      );
      final badan = Rect.fromLTRB(
        x - lebar / 2,
        atasBadan,
        x + lebar / 2,
        bawahBadan,
      );
      // Turun berongga bila badan cukup lebar untuk terlihat rongganya.
      if (turun && lebar >= 3) {
        canvas.drawRect(badan.deflate(0.5), sumbu);
      } else {
        canvas.drawRect(badan, Paint()..color = warna);
      }
    }

    if (s.konfig.ma50) {
      _deret(
        canvas,
        s.data.ma50,
        s.petaHarga.y,
        _garis(WarnaSeluler.teks), // TT4
        putus: true,
      );
      label(
        _ujung(s.data.ma50),
        'MA50',
        WarnaSeluler.permukaan2,
        WarnaSeluler.teks,
      );
    }
    if (s.konfig.ma20) {
      _deret(canvas, s.data.ma20, s.petaHarga.y, _garis(WarnaSeluler.lavender));
      label(
        _ujung(s.data.ma20),
        'MA20',
        WarnaSeluler.permukaan2,
        WarnaSeluler.lavender,
      );
    }

    // HJ3: support jenuh bawah, hanya sepanjang hari kondisinya berlaku. Di
    // luar sumbu tidak digambar (sudah disaring `garisJenuh`).
    for (final g in s.garisJenuh) {
      canvas.drawLine(
        Offset(g.x1, g.y),
        Offset(g.x2, g.y),
        _garis(WarnaSeluler.teks, 2),
      );
    }

    final sr = s.sr;
    if (s.konfig.sr && sr != null) {
      for (final (awalan, daftar) in [('R', sr.resist), ('S', sr.support)]) {
        for (final l in daftar.take(_levelSrHp)) {
          _mendatar(canvas, l.harga, WarnaSeluler.teks3);
          label(
            l.harga,
            '$awalan ${formatInt(l.harga)}',
            WarnaSeluler.permukaan2,
            WarnaSeluler.teks,
          );
        }
      }
    }

    if (a != null) {
      for (final (nama, v, warna, latar) in [
        ('TP1', a.tp1, WarnaSeluler.naik, WarnaSeluler.permukaan2),
        ('TP2', a.tp2, WarnaSeluler.naik, WarnaSeluler.permukaan2),
        ('SL', a.sl, WarnaSeluler.turun, WarnaSeluler.permukaan2),
      ]) {
        if (v == null) continue;
        _mendatar(canvas, v, warna);
        label(v, '$nama ${teksHarga(v)}', latar, warna);
      }
      if (bawah != null && atas != null) {
        label(
          (bawah + atas) / 2,
          'Entry',
          WarnaSeluler.lavender,
          WarnaSeluler.dasar,
        );
      }
    }
    canvas.restore();

    final terakhir = s.data.bar[s.global(s.jumlah - 1)].close!;
    label(
      terakhir,
      s.data.kode.startsWith('^')
          ? formatDesimal(terakhir, 2)
          : formatHarga(terakhir),
      WarnaSeluler.teks,
      WarnaSeluler.dasar,
    );
    _gambarLabel(canvas, size, labels, area);
    _gambarMacd(canvas, size);
    _gambarStoch(canvas, size);
    _gambarTanggal(canvas);
  }

  void _gambarLabel(
    Canvas canvas,
    Size size,
    List<_Label> labels,
    AreaChart area,
  ) {
    final tinggi = _ukuranLabel * 1.2 + 4;
    final y = susunLabel(
      [for (final l in labels) l.y],
      tinggi: tinggi + 1,
      atas: area.atas,
      bawah: area.bawah,
    );
    for (var i = 0; i < labels.length; i++) {
      final l = labels[i];
      final t = _teks(l.teks, l.warna);
      final kotak = Rect.fromLTWH(
        size.width - t.width - 10,
        y[i] - tinggi / 2,
        t.width + 10,
        tinggi,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(kotak, Radius.circular(tinggi / 2)),
        Paint()..color = l.latar,
      );
      t.paint(canvas, Offset(kotak.left + 5, y[i] - t.height / 2));
      t.dispose();
    }
  }

  void _judulArea(Canvas c, String teks, AreaChart a) => _tulis(
    c,
    teks,
    Offset(0, a.atas - TataLetakChart.jarakAntarArea / 2),
    WarnaSeluler.teks3,
  );

  void _gambarMacd(Canvas canvas, Size size) {
    final s = scene;
    final area = s.tata.macd;
    final peta = s.petaMacd;
    if (area == null || peta == null) return;
    _judulArea(canvas, 'MACD 12 26 9 (garis, sinyal putus-putus)', area);
    final lebar = s.petaX.lebarBadan;
    for (var i = 0; i < s.jumlah; i++) {
      final h = s.data.macdHistogram[s.global(i)];
      if (h == null) continue;
      final x = s.petaX.xTengah(i);
      canvas.drawRect(
        Rect.fromLTRB(
          x - lebar / 2,
          math.min(peta.y(h), peta.nol),
          x + lebar / 2,
          math.max(peta.y(h), peta.nol),
        ),
        Paint()..color = h >= 0 ? WarnaSeluler.naik : WarnaSeluler.turun,
      );
    }
    _deret(canvas, s.data.macdGaris, peta.y, _garis(WarnaSeluler.teks, 1.4));
    _deret(
      canvas,
      s.data.macdSinyal,
      peta.y,
      _garis(WarnaSeluler.kunyit, 1.4),
      putus: true,
    );
  }

  void _gambarStoch(Canvas canvas, Size size) {
    final s = scene;
    final area = s.tata.rsi;
    final peta = s.petaRsi;
    if (area == null || peta == null) return;
    _judulArea(canvas, 'Stoch RSI 14 14 3 3 (%K, %D putus-putus)', area);
    for (final batas in const [20.0, 80.0]) {
      final y = peta.y(batas);
      canvas.drawLine(
        Offset(0, y),
        Offset(s.lebarPlot, y),
        _garis(WarnaSeluler.garis, 1),
      );
      _tulis(
        canvas,
        formatInt(batas),
        Offset(size.width, y),
        WarnaSeluler.teks3,
        rataKanan: true,
      );
    }
    _deret(canvas, s.data.stochK, peta.y, _garis(WarnaSeluler.lavender, 1.4));
    _deret(
      canvas,
      s.data.stochD,
      peta.y,
      _garis(WarnaSeluler.kunyit, 1.4),
      putus: true,
    );
  }

  void _gambarTanggal(Canvas canvas) {
    final s = scene;
    final y = s.tata.labelTanggalAtas + TataLetakChart.tinggiLabelTanggal / 2;
    final banyak = s.lebarPlot > 500 ? 5 : 3;
    final indeks = indeksLabelTanggal(s.jumlah, banyak);
    for (var k = 0; k < indeks.length; k++) {
      final t = _teks(
        labelTanggalSumbu(
          s.data.bar[s.global(indeks[k])].tradeDate,
          denganTahun: s.jumlah > 200,
        ),
        WarnaSeluler.teks3,
      );
      final x = (s.petaX.xTengah(indeks[k]) - t.width / 2).clamp(
        0.0,
        math.max<double>(0, s.lebarPlot - t.width),
      );
      t.paint(canvas, Offset(x, y - t.height / 2));
      t.dispose();
    }
  }

  @override
  bool shouldRepaint(PelukisCandle lama) =>
      lama.redup != redup ||
      lama.scene != scene ||
      lama.swing != swing ||
      lama.skalaTeks != skalaTeks;
}

/// Garis silang di bar yang sedang disentuh.
class PelukisSilang extends CustomPainter {
  /// Membuat pelukis. [indeks] relatif jendela.
  const PelukisSilang(this.scene, this.indeks);

  /// Jendela yang digambar.
  final SceneChart scene;

  /// Bar terpilih.
  final int indeks;

  @override
  void paint(Canvas canvas, Size size) {
    final x = scene.petaX.xTengah(indeks);
    final y = scene.petaHarga.y(scene.data.bar[scene.global(indeks)].close!);
    final cat = _garis(WarnaSeluler.teks2, 1);
    _putus(
      canvas,
      Path()
        ..moveTo(x, 0)
        ..lineTo(x, scene.tata.labelTanggalAtas),
      cat,
      isi: 3,
      jeda: 3,
    );
    _putus(
      canvas,
      Path()
        ..moveTo(0, y)
        ..lineTo(scene.lebarPlot, y),
      cat,
      isi: 3,
      jeda: 3,
    );
    canvas.drawCircle(Offset(x, y), 3.5, Paint()..color = WarnaSeluler.teks);
  }

  @override
  bool shouldRepaint(PelukisSilang lama) =>
      lama.scene != scene || lama.indeks != indeks;
}

/// SC2. Garis tegak putus-putus dan titik di harga tutup bar yang disusuri.
class PelukisSusur extends CustomPainter {
  /// Membuat pelukis. [indeks] relatif jendela.
  const PelukisSusur(this.scene, this.indeks);

  /// Jendela yang digambar.
  final SceneChart scene;

  /// Bar yang disusuri.
  final int indeks;

  @override
  void paint(Canvas canvas, Size size) {
    final x = scene.petaX.xTengah(indeks);
    _putus(
      canvas,
      Path()
        ..moveTo(x, 0)
        ..lineTo(x, scene.tata.labelTanggalAtas),
      _garis(WarnaSeluler.teks, 1.5),
      isi: 3,
      jeda: 4,
    );
    final y = scene.petaHarga.y(scene.data.bar[scene.global(indeks)].close!);
    canvas.drawCircle(Offset(x, y), 6, Paint()..color = WarnaSeluler.teks);
  }

  @override
  bool shouldRepaint(PelukisSusur lama) =>
      lama.scene != scene || lama.indeks != indeks;
}
