/// Pelukis chart candle HP. Geometrinya `SceneChart` yang sama dengan desktop;
/// hanya warna, huruf, dan label yang memakai tema HP (painter desktop memakai
/// tema desktop, yang dilarang di kode HP).
///
/// Warna bukan satu-satunya penanda: MA50 putus-putus, tiap garis berlabel
/// teks, dan tanda +/− ada di baris angka. Candle turun berisi penuh (MC11);
/// tanpa isi hanya berarti batang hari ini (MC9).
library;

import 'dart:math' as math;

import 'package:flutter/foundation.dart' show listEquals;

import 'package:flutter/material.dart';

import '../../core/chart/label_sumbu.dart';
import '../../core/buy_sell/titik_balik.dart';
import '../../core/chart/nada_histogram.dart';
import '../../core/chart/tata_letak_chart.dart';
import '../../core/format/format_angka.dart';
import '../../core/seluler/detail_saham.dart';
import '../../core/seluler/garis_putus.dart';
import '../../core/seluler/teks_ringkasan.dart';
import '../../data/models/swing_analisa.dart';
import '../../ui/tema_seluler/huruf_seluler.dart';
import '../../ui/tema_seluler/warna_seluler.dart';
import '../detail/buy_sell/susunan_tanda.dart';
import 'tanda_chart.dart';
import '../utama/chart/scene_chart.dart';

/// MC12. Level S/R per sisi.
const int _levelSrHp = 3;

/// Harga level analisa swing, untuk rentang sumbu.
List<double> levelSwing(SwingAnalisa? a) =>
    a == null ? const [] : [?a.zonaBawah, ?a.zonaAtas, ?a.sl, ?a.tp1, ?a.tp2];

// [utama] 0 paling diutamakan (MC8, MC12).
typedef _Label = ({
  double y,
  String teks,
  Color latar,
  Color warna,
  int utama,
});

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
    this.sorot,
    this.tanda = const [],
  });

  /// MT3. Kotak tanda dan label, sudah ditata.
  final List<KotakTandaHp> tanda;

  /// MC7. Indeks data yang disentuh; null = bar terakhir jendela.
  final int? sorot;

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
    void label(
      double? v,
      String teks,
      Color latar,
      Color warna, [
      int utama = 2,
    ]) {
      if (v == null || !_terlihat(v)) return;
      labels.add((
        y: s.petaHarga.y(v),
        teks: teks,
        latar: latar,
        warna: warna,
        utama: utama,
      ));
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
    _gambarNeon(canvas, area);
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
      // MC9, MC11: hanya batang hari ini yang tanpa isi.
      if (i == s.kolomHariIni) {
        canvas.drawRect(badan.deflate(0.5), _garis(warna, 1.2));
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

    final fibo = s.fibo;
    if (s.konfig.fibo && fibo != null) {
      for (final l in fibo.level) {
        final kunci = l.persen == 38.2 || l.persen == 61.8;
        final warna = kunci ? WarnaSeluler.fiboKunci : WarnaSeluler.fiboBiasa;
        _mendatar(canvas, l.harga, warna);
        if (_terlihat(l.harga)) {
          _tulis(
            canvas,
            'Fibo ${formatDesimal(l.persen, 1)}%',
            Offset(s.lebarPlot - 2, s.petaHarga.y(l.harga) - 7),
            warna,
            rataKanan: true,
          );
        }
      }
    }

    final sr = s.sr;
    if (s.konfig.sr && sr != null) {
      // MC12: nama dan sentuhan di kiri, harga di kanan; level terjauh paling
      // dulu dibuang bila tidak muat.
      for (final (awalan, daftar, warna) in [
        ('R', sr.resist, WarnaSeluler.resistSr),
        ('S', sr.support, WarnaSeluler.supportSr),
      ]) {
        for (final (n, l) in daftar.take(_levelSrHp).indexed) {
          _mendatar(canvas, l.harga, warna);
          if (!_terlihat(l.harga)) continue;
          _tulis(
            canvas,
            '$awalan${n + 1} ×${l.sentuhan}',
            Offset(2, s.petaHarga.y(l.harga) - 7),
            warna,
          );
          label(
            l.harga,
            formatInt(l.harga),
            WarnaSeluler.permukaan2,
            warna,
            3 + n,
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
        label(v, '$nama ${teksHarga(v)}', latar, warna, 1);
      }
      if (bawah != null && atas != null) {
        label(
          (bawah + atas) / 2,
          'Entry',
          WarnaSeluler.lavender,
          WarnaSeluler.dasar,
          1,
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
      0,
    );
    _gambarTanda(canvas);
    _gambarLabel(canvas, size, labels, area);
    _gambarVolume(canvas);
    _gambarMacd(canvas, size);
    _gambarStoch(canvas, size);
    _gambarTanggal(canvas);
  }

  void _gambarLabel(
    Canvas canvas,
    Size size,
    List<_Label> semua,
    AreaChart area,
  ) {
    final tinggi = _ukuranLabel * 1.2 + 4;
    // MC8: yang tidak muat dibuang, mulai dari yang paling tidak diutamakan.
    final muat = math.max(1, area.tinggi ~/ (tinggi + 1));
    final labels = semua.length <= muat
        ? semua
        : ([...semua]..sort((a, b) => a.utama.compareTo(b.utama)))
              .take(muat)
              .toList();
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

  // MT4, MT5, MT9. Cahaya di belakang candle bertanda, mengikuti ekor dan
  // badannya. Gugur tanpa neon (USULAN).
  void _gambarNeon(Canvas canvas, AreaChart area) {
    final s = scene;
    if (tanda.isEmpty) return;
    final lebar = s.petaX.lebarBadan;
    // Lapis luar tidak melewati celah ke candle tetangga.
    final luar = (2 * (s.petaX.slot - lebar)).clamp(3.2, 7.0);
    canvas
      ..save()
      ..clipRect(Rect.fromLTRB(0, area.atas, s.lebarPlot, area.bawah));
    for (final k in tanda) {
      final t = k.tanda;
      if (t == null || t.jenis == JenisTanda.gugur) continue;
      final b = s.data.bar[s.global(k.kolom)];
      final x = s.petaX.xTengah(k.kolom);
      final atas = s.petaHarga.y(math.max(b.open!, b.close!));
      final jalur = Path()
        ..moveTo(x, s.petaHarga.y(b.high!))
        ..lineTo(x, s.petaHarga.y(b.low!))
        ..addRect(
          Rect.fromLTRB(
            x - lebar / 2,
            atas,
            x + lebar / 2,
            math.max(
              atas + 1,
              s.petaHarga.y(math.min(b.open!, b.close!)),
            ),
          ),
        );
      final warna = t.sisi == SisiTitik.buy
          ? WarnaSeluler.neonBuy
          : WarnaSeluler.neonSell;
      for (final (w, alpha) in [(luar, 0.2), (3.2, 0.75)]) {
        canvas.drawPath(
          jalur,
          _garis(warna.withValues(alpha: alpha), w)
            ..strokeCap = StrokeCap.round
            ..strokeJoin = StrokeJoin.round,
        );
      }
    }
    canvas.restore();
  }

  // MT3: pasti penuh, calon bertepi, sementara putus-putus tanpa isi, gugur
  // abu-abu. MT7: label Saham terkuat ditulis kodenya.
  void _gambarTanda(Canvas canvas) {
    for (final k in tanda) {
      final t = k.tanda;
      final warna = t != null
          ? warnaSisiHp(t)
          : k.atas
          ? WarnaSeluler.kunyit
          : WarnaSeluler.berbalik;
      final kotak = RRect.fromRectAndRadius(k.kotak, const Radius.circular(6));
      final penuh = t?.jenis == JenisTanda.pasti;
      if (penuh) {
        canvas.drawRRect(kotak, Paint()..color = warna);
      } else {
        if (t?.jenis != JenisTanda.sementara) {
          canvas.drawRRect(kotak, Paint()..color = WarnaSeluler.permukaan2);
        }
        final tepi = _garis(warna, 1.2);
        if (t?.jenis == JenisTanda.sementara) {
          _putus(canvas, Path()..addRRect(kotak), tepi, isi: 3, jeda: 2);
        } else {
          canvas.drawRRect(kotak, tepi);
        }
      }
      final teks = _teks(k.teks, penuh ? WarnaSeluler.dasar : warna);
      teks.paint(
        canvas,
        k.kotak.center - Offset(teks.width / 2, teks.height / 2),
      );
      teks.dispose();
    }
  }

  // MC7. Judul bidang: nama dan nilai tiap garis dengan warnanya (WI7).
  void _judulArea(Canvas c, List<(String, Color)> bagian, AreaChart a) {
    var x = 0.0;
    for (final (teks, warna) in bagian) {
      final t = _teks(teks, warna);
      t.paint(
        c,
        Offset(x, a.atas - TataLetakChart.jarakAntarArea / 2 - t.height / 2),
      );
      x += t.width + 8;
      t.dispose();
    }
  }

  int get _indeksJudul => sorot != null && sorot! < scene.data.jumlah
      ? sorot!
      : scene.global(scene.jumlah - 1);

  void _gambarVolume(Canvas canvas) {
    final s = scene;
    final area = s.tata.volume;
    if (area == null) return;
    final i0 = _indeksJudul;
    final hariIni = s.data.adaHariIni && i0 == s.data.jumlah - 1;
    _judulArea(canvas, [
      ('Volume ${teksVolumeLot(s.data.bar[i0].volume)}', WarnaSeluler.teks3),
      // MC9.
      if (hariIni) ('hari belum penuh', WarnaSeluler.kunyit),
    ], area);
    final lebar = s.petaX.lebarBadan;
    for (var i = 0; i < s.jumlah; i++) {
      final b = s.data.bar[s.global(i)];
      final v = b.volume;
      if (v == null) continue;
      final warna = (b.close! >= b.open!
              ? WarnaSeluler.naik
              : WarnaSeluler.turun)
          .withValues(alpha: 0.55);
      final x = s.petaX.xTengah(i);
      final kotak = Rect.fromLTRB(
        x - lebar / 2,
        math.min(s.yVolume(v), area.bawah - 1),
        x + lebar / 2,
        area.bawah,
      );
      if (i == s.kolomHariIni) {
        canvas.drawRect(kotak.deflate(0.5), _garis(warna, 1.2));
      } else {
        canvas.drawRect(kotak, Paint()..color = warna);
      }
    }
  }

  void _gambarMacd(Canvas canvas, Size size) {
    final s = scene;
    final area = s.tata.macd;
    final peta = s.petaMacd;
    if (area == null || peta == null) return;
    final d = s.data;
    final i0 = _indeksJudul;
    _judulArea(canvas, [
      ('MACD ${_desimal(d.macdGaris[i0])}', WarnaSeluler.macdGaris),
      ('Sinyal ${_desimal(d.macdSinyal[i0])}', WarnaSeluler.macdSinyal),
    ], area);
    final lebar = s.petaX.lebarBadan;
    for (var i = 0; i < s.jumlah; i++) {
      final g = s.global(i);
      final h = d.macdHistogram[g];
      if (h == null) continue;
      final x = s.petaX.xTengah(i);
      final warna = switch (nadaHistogram(
        h,
        g == 0 ? null : d.macdHistogram[g - 1],
      )) {
        NadaHistogram.naikKuat => WarnaSeluler.histNaikKuat,
        NadaHistogram.naikPudar => WarnaSeluler.histNaikPudar,
        NadaHistogram.turunKuat => WarnaSeluler.histTurunKuat,
        NadaHistogram.turunPudar => WarnaSeluler.histTurunPudar,
      };
      final kotak = Rect.fromLTRB(
        x - lebar / 2,
        math.min(peta.y(h), peta.nol),
        x + lebar / 2,
        math.max(peta.y(h), peta.nol),
      );
      if (i == s.kolomHariIni) {
        canvas.drawRect(kotak, _garis(warna, 1));
      } else {
        canvas.drawRect(kotak, Paint()..color = warna);
      }
    }
    _deret(canvas, d.macdGaris, peta.y, _garis(WarnaSeluler.macdGaris, 1.8));
    _deret(canvas, d.macdSinyal, peta.y, _garis(WarnaSeluler.macdSinyal, 1.3));
  }

  String _desimal(double? v) => v == null ? teksKosong : formatDesimal(v, 1);

  void _gambarStoch(Canvas canvas, Size size) {
    final s = scene;
    final area = s.tata.rsi;
    final peta = s.petaRsi;
    if (area == null || peta == null) return;
    final i0 = _indeksJudul;
    _judulArea(canvas, [
      ('Stoch RSI', WarnaSeluler.teks3),
      ('%K ${_desimal(s.data.stochK[i0])}', WarnaSeluler.stochK),
      ('%D ${_desimal(s.data.stochD[i0])}', WarnaSeluler.stochD),
    ], area);
    canvas.drawRect(
      Rect.fromLTRB(0, peta.y(80), s.lebarPlot, peta.y(20)),
      Paint()..color = WarnaSeluler.pitaStoch,
    );
    for (final batas in const [20.0, 80.0]) {
      final y = peta.y(batas);
      _putus(
        canvas,
        Path()
          ..moveTo(0, y)
          ..lineTo(s.lebarPlot, y),
        _garis(WarnaSeluler.garisBatasStoch, 1),
        isi: 3,
        jeda: 3,
      );
      _tulis(
        canvas,
        formatInt(batas),
        Offset(size.width, y),
        WarnaSeluler.teks3,
        rataKanan: true,
      );
    }
    _deret(canvas, s.data.stochK, peta.y, _garis(WarnaSeluler.stochK, 1.8));
    _deret(canvas, s.data.stochD, peta.y, _garis(WarnaSeluler.stochD, 1.3));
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
      lama.sorot != sorot ||
      !listEquals(lama.tanda, tanda) ||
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
