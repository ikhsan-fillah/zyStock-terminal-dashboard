import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/format/format_tanggal.dart' show namaBulanSingkat;
import '../../../core/chart/label_sumbu.dart';
import '../../../core/chart/nada_histogram.dart';
import '../../../core/chart/tata_letak_chart.dart';
import '../../../core/format/format_angka.dart';
import '../../../core/idx/kode_saham.dart';
import '../../../core/indikator/gap_harga.dart';
import '../../../core/idx/tick_size.dart';
import '../../../ui/komponen/zy_change_text.dart';
import '../../../ui/tema/zy_colors.dart';
import '../../../ui/tema/zy_text.dart';
import 'scene_chart.dart';

/// Gaya label sumbu: IBM Plex Mono 10 (angka tabular), redup.
final TextStyle gayaSumbu = ZyText.isiTabelAngka.copyWith(
  fontSize: 10,
  color: ZyColors.mute,
  height: 1.0,
);

/// Gaya judul kecil area ("VOLUME (lot)", "RSI 14").
final TextStyle gayaJudulArea = ZyText.catatan.copyWith(
  fontSize: 10,
  letterSpacing: 0.4,
  height: 1.0,
);

/// Label harga di sumbu: saham dibulatkan ke tick IDX (USULAN Q11, tabel
/// tick PERLU DICEK), indeks 2 desimal.
String teksSumbuHarga(String kode, double harga) {
  if (isIndeks(kode)) return formatDesimal(harga, 2);
  final tick = bulatkanKeTick(harga);
  return tick == null ? teksKosong : formatHarga(tick);
}

/// Warna candle: hijau bila tutup > buka, merah bila lebih kecil, abu bila
/// sama. Bentuk (badan dan sumbu) dan tooltip tetap memuat angkanya, jadi
/// warna bukan satu-satunya penanda.
Color warnaCandle(double buka, double tutup) {
  if (tutup > buka) return ZyColors.up;
  if (tutup < buka) return ZyColors.down;
  return ZyColors.dim;
}

/// Menggambar [teks] dengan titik tambat horizontal [x] dan pusat vertikal
/// [yTengah]. [rata]: -1 kiri (x = tepi kiri), 0 tengah, 1 kanan (x = tepi
/// kanan).
Size gambarTeks(
  Canvas canvas,
  String teks,
  double x,
  double yTengah,
  TextStyle gaya, {
  int rata = -1,
}) {
  final tp = TextPainter(
    text: TextSpan(text: teks, style: gaya),
    textDirection: TextDirection.ltr,
    maxLines: 1,
  )..layout();
  final dx = switch (rata) {
    0 => x - tp.width / 2,
    1 => x - tp.width,
    _ => x,
  };
  tp.paint(canvas, Offset(dx, yTengah - tp.height / 2));
  final ukuran = Size(tp.width, tp.height);
  tp.dispose();
  return ukuran;
}

/// Garis putus-putus dari [a] ke [b].
void garisPutus(
  Canvas c,
  Offset a,
  Offset b,
  Paint p, {
  double panjang = 3,
  double jeda = 3,
}) {
  final total = (b - a).distance;
  if (total <= 0) return;
  final arah = (b - a) / total;
  for (var d = 0.0; d < total; d += panjang + jeda) {
    c.drawLine(a + arah * d, a + arah * math.min(d + panjang, total), p);
  }
}

/// LB4. Batang hari ini yang belum selesai: tanpa isi, garis tepi putus-putus.
void kotakPutus(Canvas c, Rect r, Color warna) {
  final p = Paint()
    ..color = warna
    ..strokeWidth = 1;
  garisPutus(c, r.topLeft, r.topRight, p, panjang: 2, jeda: 2);
  garisPutus(c, r.bottomLeft, r.bottomRight, p, panjang: 2, jeda: 2);
  garisPutus(c, r.topLeft, r.bottomLeft, p, panjang: 2, jeda: 2);
  garisPutus(c, r.topRight, r.bottomRight, p, panjang: 2, jeda: 2);
}

/// WI7. Judul area yang menyebut tiap garis dengan warnanya sendiri; nama dan
/// tebal garis menjadi pembeda selain warna (aturan f).
void _judulGaris(
  Canvas canvas,
  String judul,
  List<(String, Color)> garis,
  double yTengah,
) {
  final tp = TextPainter(
    text: TextSpan(
      text: judul,
      style: gayaJudulArea,
      children: [
        for (final (nama, warna) in garis)
          TextSpan(
            text: '  ━ $nama',
            style: TextStyle(color: warna),
          ),
      ],
    ),
    textDirection: TextDirection.ltr,
    maxLines: 1,
  )..layout();
  tp.paint(canvas, Offset(0, yTengah - tp.height / 2));
  tp.dispose();
}

/// Menggambar deret [nilai] sebagai garis, memutus di bar bernilai null.
void _gambarGaris(
  Canvas canvas,
  SceneChart s,
  List<double?> nilai,
  double Function(double) y,
  Paint cat,
) {
  final jalur = Path();
  var sedangMenggambar = false;
  for (var i = 0; i < s.jumlah; i++) {
    final v = nilai[s.global(i)];
    if (v == null) {
      sedangMenggambar = false;
      continue;
    }
    final x = s.petaX.xTengah(i);
    if (sedangMenggambar) {
      jalur.lineTo(x, y(v));
    } else {
      jalur.moveTo(x, y(v));
      sedangMenggambar = true;
    }
  }
  canvas.drawPath(jalur, cat);
}

Paint _catGaris(Color warna, {double lebar = 1.3}) => Paint()
  ..color = warna
  ..style = PaintingStyle.stroke
  ..strokeWidth = lebar
  ..strokeJoin = StrokeJoin.round
  ..isAntiAlias = true;

/// Area harga: grid dan label, Bollinger (bila menyala), candlestick, MA20,
/// MA50, dan tag harga terakhir.
class PainterHarga extends CustomPainter {
  /// Membuat painter untuk [scene].
  const PainterHarga(this.scene);

  /// Jendela yang digambar.
  final SceneChart scene;

  @override
  void paint(Canvas canvas, Size size) {
    final s = scene;
    final area = s.tata.harga;
    final garisGrid = Paint()
      ..color = ZyColors.gridLine
      ..strokeWidth = 1;

    for (final v in s.petaHarga.nilaiGrid(barisGridHarga)) {
      final y = s.petaHarga.y(v).roundToDouble() + 0.5;
      canvas.drawLine(Offset(0, y), Offset(s.lebarPlot, y), garisGrid);
      gambarTeks(
        canvas,
        teksSumbuHarga(s.data.kode, v),
        s.lebarPlot + 6,
        y,
        gayaSumbu,
      );
    }
    if (s.jumlah == 0) return;

    canvas.save();
    canvas.clipRect(Rect.fromLTWH(0, area.atas, s.lebarPlot, area.tinggi));

    if (s.konfig.bollinger) {
      final cat = _catGaris(ZyColors.accent.withValues(alpha: 0.5), lebar: 1);
      _gambarGaris(canvas, s, s.data.bollingerAtas, s.petaHarga.y, cat);
      _gambarGaris(canvas, s, s.data.bollingerTengah, s.petaHarga.y, cat);
      _gambarGaris(canvas, s, s.data.bollingerBawah, s.petaHarga.y, cat);
    }

    final sumbu = Paint()
      ..strokeWidth = 1
      ..style = PaintingStyle.stroke;
    final badan = Paint()..style = PaintingStyle.fill;
    final lebarBadan = s.petaX.lebarBadan;
    // LB4. Latar tipis dan tulisan di kolom hari ini.
    final hariIni = s.kolomHariIni;
    if (hariIni != null) {
      final x = s.petaX.xTengah(hariIni);
      final t = s.data.bar[s.global(hariIni)].tradeDate;
      canvas.drawRect(
        Rect.fromLTRB(
          x - s.petaX.slot / 2,
          area.atas,
          x + s.petaX.slot / 2,
          area.bawah,
        ),
        Paint()..color = ZyColors.text.withValues(alpha: 0.06),
      );
      gambarTeks(
        canvas,
        '${t.day} ${namaBulanSingkat(t.month)}, belum tutup',
        s.lebarPlot - 4,
        area.atas + 8,
        gayaSumbu,
        rata: 1,
      );
    }
    for (var i = 0; i < s.jumlah; i++) {
      final b = s.data.bar[s.global(i)];
      final warna = warnaCandle(b.open!, b.close!);
      final x = s.petaX.xTengah(i);
      sumbu.color = warna;
      canvas.drawLine(
        Offset(x, s.petaHarga.y(b.high!)),
        Offset(x, s.petaHarga.y(b.low!)),
        sumbu,
      );
      final yb = s.petaHarga.y(b.open!);
      final yt = s.petaHarga.y(b.close!);
      var atas = math.min(yb, yt);
      var bawah = math.max(yb, yt);
      if (bawah - atas < 1) {
        final tengah = (atas + bawah) / 2;
        atas = tengah - 0.5;
        bawah = tengah + 0.5;
      }
      badan.color = warna;
      final kotak = Rect.fromLTRB(
        x - lebarBadan / 2,
        atas,
        x + lebarBadan / 2,
        bawah,
      );
      if (i == hariIni) {
        kotakPutus(canvas, kotak, warna);
      } else {
        canvas.drawRect(kotak, badan);
      }
    }

    if (s.konfig.ma50) {
      _gambarGaris(
        canvas,
        s,
        s.data.ma50,
        s.petaHarga.y,
        _catGaris(ZyColors.accent),
      );
    }
    if (s.konfig.ma20) {
      _gambarGaris(
        canvas,
        s,
        s.data.ma20,
        s.petaHarga.y,
        _catGaris(ZyColors.warn),
      );
    }
    canvas.restore();

    _tagHargaTerakhir(canvas);
  }

  void _tagHargaTerakhir(Canvas canvas) {
    final s = scene;
    final terakhir = s.global(s.jumlah - 1);
    final tutup = s.data.bar[terakhir].close!;
    final sebelumnya = terakhir > 0 ? s.data.bar[terakhir - 1].close : null;
    final arah = ZyArah.dari(sebelumnya == null ? null : tutup - sebelumnya);
    final y = s.petaHarga.y(tutup);

    garisPutus(
      canvas,
      Offset(0, y),
      Offset(s.lebarPlot, y),
      Paint()
        ..color = arah.warna.withValues(alpha: 0.55)
        ..strokeWidth = 1,
    );

    const lebar = 60.0;
    const tinggi = 16.0;
    final yTag = s.yTagHargaTerakhir;
    final kotak = Rect.fromLTWH(
      s.lebarPlot + 2,
      yTag - tinggi / 2,
      lebar,
      tinggi,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(kotak, const Radius.circular(2)),
      Paint()..color = arah.warna,
    );
    gambarTeks(
      canvas,
      teksSumbuHarga(s.data.kode, tutup),
      kotak.center.dx,
      kotak.center.dy,
      gayaSumbu.copyWith(color: ZyColors.bg0, fontWeight: FontWeight.w600),
      rata: 0,
    );
  }

  @override
  bool shouldRepaint(PainterHarga old) => old.scene != scene;
}

/// Area volume: batang redup hijau/merah (volume dalam LEMBAR, label sumbu
/// dalam lot).
class PainterVolume extends CustomPainter {
  /// Membuat painter untuk [scene].
  const PainterVolume(this.scene);

  /// Jendela yang digambar.
  final SceneChart scene;

  @override
  void paint(Canvas canvas, Size size) {
    final s = scene;
    final area = s.tata.volume;
    if (area == null) return;
    gambarTeks(
      canvas,
      s.data.adaHariIni ? 'VOLUME (lot), hari ini belum penuh' : 'VOLUME (lot)',
      0,
      area.atas - TataLetakChart.jarakAntarArea / 2,
      gayaJudulArea,
    );
    canvas.drawLine(
      Offset(0, area.bawah + 0.5),
      Offset(s.lebarPlot, area.bawah + 0.5),
      Paint()
        ..color = ZyColors.gridLine
        ..strokeWidth = 1,
    );
    if (s.jumlah == 0) return;

    final cat = Paint()..style = PaintingStyle.fill;
    final lebar = s.petaX.lebarBadan;
    for (var i = 0; i < s.jumlah; i++) {
      final b = s.data.bar[s.global(i)];
      final v = b.volume;
      if (v == null) continue;
      cat.color = b.close! > b.open!
          ? ZyColors.volUp
          : b.close! < b.open!
          ? ZyColors.volDown
          : ZyColors.lineControl;
      final x = s.petaX.xTengah(i);
      final kotak = Rect.fromLTRB(
        x - lebar / 2,
        s.yVolume(v),
        x + lebar / 2,
        area.bawah,
      );
      if (i == s.kolomHariIni) {
        kotakPutus(canvas, kotak, cat.color);
      } else {
        canvas.drawRect(kotak, cat);
      }
    }
    if (s.maksVolume > 0) {
      gambarTeks(
        canvas,
        formatLot(s.maksVolume),
        s.lebarPlot + 6,
        area.atas + 5,
        gayaSumbu,
      );
    }
  }

  @override
  bool shouldRepaint(PainterVolume old) => old.scene != scene;
}

/// Area Stoch RSI 14/14/3/3: pita 20 sampai 80, %K hijau yang lebih tebal dan
/// %D merah (WI1), keduanya garis penuh. Nama di judul dan tebal garis menjadi
/// pembeda selain warna (WI7, aturan f).
///
/// Nama kelas dan `tata.rsi` tetap "Rsi" karena itu slot area chart; isinya
/// Stoch RSI (permintaan Ikhsan 21 Nov 2026, mengikuti TradingView).
class PainterRsi extends CustomPainter {
  /// Membuat painter untuk [scene].
  const PainterRsi(this.scene);

  /// Jendela yang digambar.
  final SceneChart scene;

  @override
  void paint(Canvas canvas, Size size) {
    final s = scene;
    final area = s.tata.rsi;
    final peta = s.petaRsi;
    if (area == null || peta == null) return;
    _judulGaris(canvas, 'Stoch RSI 14·14·3·3', const [
      ('%K', ZyColors.stochK),
      ('%D', ZyColors.stochD),
    ], area.atas - TataLetakChart.jarakAntarArea / 2);

    final y70 = peta.y(80);
    final y30 = peta.y(20);
    canvas.drawRect(
      Rect.fromLTRB(0, y70, s.lebarPlot, y30),
      Paint()..color = ZyColors.pitaStoch,
    );
    // WI6. Garis 80 dan 20: putus 5, jeda 5.
    final putus = Paint()
      ..color = ZyColors.garisBatasStoch
      ..strokeWidth = 1;
    for (final y in [y70, y30]) {
      garisPutus(
        canvas,
        Offset(0, y),
        Offset(s.lebarPlot, y),
        putus,
        panjang: 5,
        jeda: 5,
      );
    }
    gambarTeks(canvas, '80', s.lebarPlot + 6, y70, gayaSumbu);
    gambarTeks(canvas, '20', s.lebarPlot + 6, y30, gayaSumbu);

    if (s.jumlah == 0) return;
    canvas.save();
    canvas.clipRect(Rect.fromLTWH(0, area.atas, s.lebarPlot, area.tinggi));
    // WI1. %D dulu supaya %K digambar di atasnya.
    _gambarGaris(
      canvas,
      s,
      s.data.stochD,
      peta.y,
      _catGaris(ZyColors.stochD, lebar: ZyColors.tebalGarisKedua),
    );
    _gambarGaris(
      canvas,
      s,
      s.data.stochK,
      peta.y,
      _catGaris(ZyColors.stochK, lebar: ZyColors.tebalGarisUtama),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(PainterRsi old) => old.scene != scene;
}

/// Area MACD 12/26/9: histogram empat warna (WI3), garis MACD biru dan sinyal
/// merah yang lebih tipis (WI2).
class PainterMacd extends CustomPainter {
  /// Membuat painter untuk [scene].
  const PainterMacd(this.scene);

  /// Jendela yang digambar.
  final SceneChart scene;

  @override
  void paint(Canvas canvas, Size size) {
    final s = scene;
    final area = s.tata.macd;
    final peta = s.petaMacd;
    if (area == null || peta == null) return;
    _judulGaris(canvas, 'MACD 12·26·9', const [
      ('MACD', ZyColors.macdGaris),
      ('sinyal', ZyColors.macdSinyal),
    ], area.atas - TataLetakChart.jarakAntarArea / 2);
    canvas.drawLine(
      Offset(0, peta.nol),
      Offset(s.lebarPlot, peta.nol),
      Paint()
        ..color = ZyColors.gridLine
        ..strokeWidth = 1,
    );
    if (s.jumlah == 0) return;

    canvas.save();
    canvas.clipRect(Rect.fromLTWH(0, area.atas, s.lebarPlot, area.tinggi));
    final cat = Paint()..style = PaintingStyle.fill;
    final lebar = s.petaX.lebarBadan;
    for (var i = 0; i < s.jumlah; i++) {
      final g = s.global(i);
      final h = s.data.macdHistogram[g];
      if (h == null) continue;
      // WI4. Pembandingnya hari bursa sebelumnya dari deret penuh, jadi warna
      // tidak berubah saat jendela digeser. WI5: batang hari ini hanya tepinya.
      cat.color = ZyColors.histogram(
        nadaHistogram(h, g > 0 ? s.data.macdHistogram[g - 1] : null),
      );
      final x = s.petaX.xTengah(i);
      final y = peta.y(h);
      final kotak = Rect.fromLTRB(
        x - lebar / 2,
        math.min(y, peta.nol),
        x + lebar / 2,
        math.max(y, peta.nol),
      );
      if (i == s.kolomHariIni) {
        kotakPutus(canvas, kotak, cat.color);
      } else {
        canvas.drawRect(kotak, cat);
      }
    }
    // WI2. Sinyal dulu supaya garis MACD digambar di atasnya.
    _gambarGaris(
      canvas,
      s,
      s.data.macdSinyal,
      peta.y,
      _catGaris(ZyColors.macdSinyal, lebar: ZyColors.tebalGarisKedua),
    );
    _gambarGaris(
      canvas,
      s,
      s.data.macdGaris,
      peta.y,
      _catGaris(ZyColors.macdGaris, lebar: ZyColors.tebalGarisUtama),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(PainterMacd old) => old.scene != scene;
}

/// Baris label tanggal di bawah chart.
class PainterSumbuTanggal extends CustomPainter {
  /// Membuat painter untuk [scene].
  const PainterSumbuTanggal(this.scene);

  /// Jendela yang digambar.
  final SceneChart scene;

  @override
  void paint(Canvas canvas, Size size) {
    final s = scene;
    if (s.jumlah == 0) return;
    final pertama = s.data.bar[s.global(0)].tradeDate;
    final terakhir = s.data.bar[s.global(s.jumlah - 1)].tradeDate;
    final denganTahun = terakhir.difference(pertama).inDays > 200;
    final y = s.tata.labelTanggalAtas + TataLetakChart.tinggiLabelTanggal / 2;
    final banyak = math.max(2, (s.lebarPlot / 90).floor());
    for (final i in indeksLabelTanggal(s.jumlah, banyak)) {
      final teks = labelTanggalSumbu(
        s.data.bar[s.global(i)].tradeDate,
        denganTahun: denganTahun,
      );
      final rata = i == 0 ? -1 : (i == s.jumlah - 1 ? 1 : 0);
      final x = rata == -1
          ? 0.0
          : rata == 1
          ? s.lebarPlot
          : s.petaX.xTengah(i);
      gambarTeks(canvas, teks, x, y, gayaSumbu, rata: rata);
    }
  }

  @override
  bool shouldRepaint(PainterSumbuTanggal old) => old.scene != scene;
}

/// Overlay S/R pivot dan Fibonacci (N3) di area harga. Gambar garis putus-putus
/// berlabel ("S1 · 2 sentuhan"), lalu kotak harga di kolom sumbu kanan. Warna
/// bukan satu-satunya penanda: tiap garis punya label teks.
class PainterOverlaySr extends CustomPainter {
  /// Membuat painter untuk [scene].
  const PainterOverlaySr(this.scene);

  /// Jendela yang digambar.
  final SceneChart scene;

  @override
  void paint(Canvas canvas, Size size) {
    final s = scene;
    if (s.jumlah == 0 || (s.sr == null && s.fibo == null && s.gap == null)) {
      return;
    }
    final area = s.tata.harga;
    final peta = s.petaHarga;
    bool terlihat(double h) => h >= peta.terendah && h <= peta.tertinggi;
    final tag = <_TagSumbu>[];

    canvas.save();
    canvas.clipRect(Rect.fromLTWH(0, area.atas, s.lebarPlot, area.tinggi));

    // Zona gap di paling bawah: pita transparan dari bar pembuka gap sampai
    // tepi kanan. Arah dan ukuran juga ditulis ("▲ Gap 5,2% sedang"), jadi
    // warna bukan satu-satunya penanda (aturan f).
    for (final g in s.gap ?? const <GapHarga>[]) {
      if (g.atas < peta.terendah || g.bawah > peta.tertinggi) continue;
      final x0 = g.indeks < s.awal ? 0.0 : s.petaX.xTengah(g.indeks - s.awal);
      final yAtas = peta.y(g.atas);
      final yBawah = peta.y(g.bawah);
      final kotak = Rect.fromLTRB(
        x0,
        yAtas,
        s.lebarPlot,
        math.max(yBawah, yAtas + 2),
      );
      canvas.drawRect(
        kotak,
        Paint()..color = ZyColors.accent.withValues(alpha: 0.13),
      );
      canvas.drawLine(
        kotak.topLeft,
        kotak.topRight,
        Paint()
          ..color = ZyColors.accent.withValues(alpha: 0.5)
          ..strokeWidth = 1,
      );
      gambarTeks(
        canvas,
        '${g.naik ? '▲' : '▼'} Gap ${formatDesimal(g.ukuran * 100, 1)}% '
        '${g.kelas.label}${g.sebagian ? ' · sebagian' : ''}',
        math.max(x0, 0) + 4,
        yAtas + 2,
        gayaSumbu.copyWith(color: ZyColors.accent),
      );
    }

    final sr = s.sr;
    if (sr != null) {
      void garis(List<dynamic> level, String awalan, Color warna) {
        for (var i = 0; i < level.length; i++) {
          final harga = level[i].harga as double;
          if (!terlihat(harga)) continue;
          final y = peta.y(harga);
          garisPutus(
            canvas,
            Offset(0, y),
            Offset(s.lebarPlot, y),
            Paint()
              ..color = warna.withValues(alpha: 0.8)
              ..strokeWidth = 1,
          );
          gambarTeks(
            canvas,
            '$awalan${i + 1} · ${level[i].sentuhan} sentuhan',
            4,
            y - 7,
            gayaSumbu.copyWith(color: warna),
          );
          tag.add(_TagSumbu(y, harga, warna, warna, ZyColors.bg0));
        }
      }

      garis(sr.support, 'S', ZyColors.supportSr);
      garis(sr.resist, 'R', ZyColors.resistSr);
    }

    final f = s.fibo;
    if (f != null) {
      final x1 = s.petaX.xTengah(f.indeksAwal.clamp(0, s.jumlah - 1));
      final x2 = s.petaX.xTengah(f.indeksAkhir.clamp(0, s.jumlah - 1));
      canvas.drawLine(
        Offset(x1, peta.y(f.hargaAwal)),
        Offset(x2, peta.y(f.hargaAkhir)),
        Paint()
          ..color = ZyColors.fiboKunci.withValues(alpha: 0.6)
          ..strokeWidth = 1,
      );
      for (final l in f.level) {
        if (!terlihat(l.harga)) continue;
        final kunci = l.persen == 38.2 || l.persen == 61.8;
        final warna = kunci ? ZyColors.fiboKunci : ZyColors.fiboBiasa;
        final y = peta.y(l.harga);
        canvas.drawLine(
          Offset(x1, y),
          Offset(s.lebarPlot, y),
          Paint()
            ..color = warna.withValues(alpha: 0.85)
            ..strokeWidth = l.persen == 50 || l.persen == 61.8 ? 1.3 : 1,
        );
        gambarTeks(
          canvas,
          'Fibo ${_teksPersen(l.persen)}',
          s.lebarPlot - 4,
          y - 7,
          gayaSumbu.copyWith(color: warna),
          rata: 1,
        );
        tag.add(_TagSumbu(y, l.harga, ZyColors.panel, warna, warna));
      }
    }
    canvas.restore();

    // Kotak harga di sumbu kanan: urut dari atas, jarak minimal 13,5 px, dan
    // bergeser dari tag harga terakhir bila bertabrakan.
    final yTutup = peta.y(s.data.bar.last.close!);
    // JB14. Label support jenuh bawah (digambar `PainterJenuh`) menang: kotak
    // lain dengan angka yang sama dibuang, yang berdekatan digeser.
    final jenuh = s.tagJenuh;
    if (jenuh != null) {
      final sama = teksSumbuHarga(s.data.kode, jenuh.harga);
      tag.removeWhere((t) => teksSumbuHarga(s.data.kode, t.harga) == sama);
    }
    tag.sort((a, b) => a.y.compareTo(b.y));
    var sebelumnya = -99.0;
    for (final t in tag) {
      var y = math.max(t.y, sebelumnya + 13.5);
      if ((y - yTutup).abs() < 14) y = yTutup + 15;
      if (jenuh != null && (y - jenuh.y).abs() < 13) {
        // Level di atas support tetap di atas kotaknya bila muat, supaya
        // urutan harga di sumbu tidak terbalik.
        final diAtas = jenuh.y - 13;
        if (t.y < jenuh.yGaris &&
            diAtas >= sebelumnya + 13 &&
            (diAtas - yTutup).abs() >= 14) {
          y = diAtas;
        } else {
          y = jenuh.y + 13;
          if ((y - yTutup).abs() < 14) y = yTutup + 15;
        }
      }
      y = y.clamp(area.atas + 7, area.bawah - 7);
      sebelumnya = y;
      final kotak = Rect.fromLTWH(s.lebarPlot + 2, y - 6.5, 60, 13);
      canvas.drawRRect(
        RRect.fromRectAndRadius(kotak, const Radius.circular(2)),
        Paint()..color = t.isi,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(kotak, const Radius.circular(2)),
        Paint()
          ..color = t.garis
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1,
      );
      gambarTeks(
        canvas,
        teksSumbuHarga(s.data.kode, t.harga),
        kotak.center.dx,
        kotak.center.dy,
        gayaSumbu.copyWith(color: t.teks, fontWeight: FontWeight.w600),
        rata: 0,
      );
    }
  }

  static String _teksPersen(double p) =>
      p == p.roundToDouble() ? '${p.toInt()}%' : '${formatDesimal(p, 1)}%';

  @override
  bool shouldRepaint(PainterOverlaySr old) => old.scene != scene;
}

class _TagSumbu {
  const _TagSumbu(this.y, this.harga, this.isi, this.garis, this.teks);

  final double y;
  final double harga;
  final Color isi;
  final Color garis;
  final Color teks;
}
