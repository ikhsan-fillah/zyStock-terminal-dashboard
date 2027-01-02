/// Grafik Broker flow (artboard 3): garis harga di atas, net kumulatif per
/// garis di bawah. Tiap garis diberi nama di ujungnya dan Ritel putus-putus,
/// jadi warna bukan satu-satunya penanda. Hari tanpa data memutus garis.
library;

import 'package:flutter/material.dart';

import '../../core/broker/flow/label_flow.dart';
import '../../core/broker/flow/pilihan_flow.dart';
import '../../core/broker/flow/seri_flow.dart';
import '../../core/broker/flow/sumbu_flow.dart';
import '../../core/broker/top5_kelompok.dart' show KelompokBroker;
import '../../core/chart/label_sumbu.dart';
import '../../core/format/format_angka.dart';
import '../../data/models/price_bar.dart';
import '../../ui/tema_seluler/huruf_seluler.dart';
import '../../ui/tema_seluler/warna_seluler.dart';

/// Warna garis.
Color warnaGarisHp(GarisFlow g) => switch (g.kelompok) {
  KelompokBroker.big => WarnaSeluler.lavender,
  KelompokBroker.ritel => WarnaSeluler.kunyit,
  _ => WarnaSeluler.garisBroker[g.warna!],
};

/// Apakah garis digambar putus-putus (Ritel).
bool garisPutusHp(GarisFlow g) => g.kelompok == KelompokBroker.ritel;

/// Contoh garis kecil untuk chip dan daftar.
class ContohGaris extends StatelessWidget {
  /// Membuat contoh.
  const ContohGaris(this.garis, {super.key});

  /// Garis.
  final GarisFlow garis;

  @override
  Widget build(BuildContext context) {
    final warna = warnaGarisHp(garis);
    Widget potong(double lebar) =>
        Container(width: lebar, height: 3, color: warna);
    return SizedBox(
      width: 16,
      child: garisPutusHp(garis)
          ? Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [potong(7), potong(7)],
            )
          : potong(16),
    );
  }
}

/// Grafik.
class GrafikFlowHp extends StatelessWidget {
  /// Membuat grafik dari [seri] (hari berdata pertama dan sesudahnya).
  const GrafikFlowHp({
    required this.seri,
    required this.pilihan,
    required this.bar,
    required this.semantik,
    super.key,
  });

  /// Seri harian.
  final SeriBrokerFlow seri;

  /// Garis terpilih.
  final PilihanFlow pilihan;

  /// Harga harian.
  final List<PriceBar> bar;

  /// Ringkasan untuk pembaca layar.
  final String semantik;

  /// Tinggi kanvas pada skala teks 1.
  static const double tinggi = 236;

  @override
  Widget build(BuildContext context) {
    // Teks kanvas ikut diperbesar, dibatasi supaya label tetap muat.
    final skala =
        MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.4).scale(12) /
        12;
    DateTime hari(DateTime t) => DateTime.utc(t.year, t.month, t.day);
    final tutup = {for (final b in bar) hari(b.tradeDate): b.close};
    return Semantics(
      container: true,
      image: true,
      label: semantik,
      child: CustomPaint(
        size: Size(double.infinity, tinggi * skala),
        painter: _Pelukis(
          tanggal: [for (final h in seri.hari) h.tanggal],
          harga: [for (final h in seri.hari) tutup[hari(h.tanggal)]],
          garis: [
            for (final g in pilihan.garis)
              (
                nama: g.nama,
                warna: warnaGarisHp(g),
                putus: garisPutusHp(g),
                nilai: kumulatif(g.netHarian(seri)),
              ),
          ],
          skala: skala,
        ),
      ),
    );
  }
}

typedef _Garis = ({String nama, Color warna, bool putus, List<double?> nilai});

class _Pelukis extends CustomPainter {
  _Pelukis({
    required this.tanggal,
    required this.harga,
    required this.garis,
    required this.skala,
  });

  final List<DateTime> tanggal;
  final List<double?> harga;
  final List<_Garis> garis;
  final double skala;

  TextPainter _teks(
    String isi,
    Color warna, [
    FontWeight berat = FontWeight.w500,
  ]) => TextPainter(
    text: TextSpan(
      text: isi,
      style: HurufSeluler.isi(12 * skala, warna: warna, berat: berat),
    ),
    textDirection: TextDirection.ltr,
    maxLines: 1,
  )..layout();

  void _tulis(Canvas c, TextPainter t, double x, double yTengah) =>
      t.paint(c, Offset(x, yTengah - t.height / 2));

  @override
  void paint(Canvas canvas, Size size) {
    final hargaAkhir = harga.lastWhere((v) => v != null, orElse: () => null);
    final labelHarga = _teks(
      formatHarga(hargaAkhir),
      WarnaSeluler.teks,
      FontWeight.w700,
    );
    final ujung = [
      for (final g in garis)
        if (titikAkhir(g.nilai) case final t?)
          (garis: g, titik: t, label: _teks(g.nama, g.warna, FontWeight.w800)),
    ];
    // Ruang kanan memuat label harga dan nama garis tanpa menimpa plot.
    var kanan = labelHarga.width + 6;
    if (kanan < 30 * skala) kanan = 30 * skala;
    for (final u in ujung) {
      if (u.label.width + 8 > kanan) kanan = u.label.width + 8;
    }
    final lebar = size.width - kanan;
    final n = tanggal.length;
    double x(int i) => n <= 1 ? lebar / 2 : 3 + (lebar - 6) * i / (n - 1);

    // Harga: sepertiga atas.
    final atasHarga = 8 * skala;
    final tinggiHarga = 48 * skala;
    final ada = harga.nonNulls.toList();
    if (ada.isNotEmpty) {
      var lo = ada.first, hi = ada.first;
      for (final v in ada) {
        if (v < lo) lo = v;
        if (v > hi) hi = v;
      }
      double y(double v) => hi == lo
          ? atasHarga + tinggiHarga / 2
          : atasHarga + (hi - v) / (hi - lo) * tinggiHarga;
      _jalur(canvas, harga, x, y, WarnaSeluler.teks, 1.8, putus: false);
      _tulis(canvas, labelHarga, size.width - labelHarga.width, y(hargaAkhir!));
    } else {
      // Data harga tidak ada: ditulis "-", area tidak dibiarkan kosong.
      _tulis(
        canvas,
        _teks('Harga -', WarnaSeluler.teks3),
        0,
        atasHarga + tinggiHarga / 2,
      );
    }

    // Net kumulatif.
    _tulis(
      canvas,
      _teks('Net kumulatif, lot', WarnaSeluler.teks3),
      0,
      74 * skala,
    );
    final atas = 90 * skala;
    final bawah = size.height - 26 * skala;
    final sumbu = sumbuNet([for (final g in garis) ...g.nilai]);
    final peta = sumbu.peta(atas: atas, tinggi: bawah - atas);
    final yNol = peta.y(0);
    canvas.drawLine(
      Offset(0, yNol),
      Offset(lebar, yNol),
      Paint()
        ..color = WarnaSeluler.permukaan3
        ..strokeWidth = 1.2,
    );
    for (final g in garis) {
      _jalur(canvas, g.nilai, x, peta.y, g.warna, 2.4, putus: g.putus);
    }
    final posisi = sebarLabel(
      [for (final u in ujung) peta.y(u.titik.nilai)],
      jarak: 15 * skala,
      batasBawah: bawah,
    );
    for (var i = 0; i < ujung.length; i++) {
      final u = ujung[i];
      canvas.drawCircle(
        Offset(x(u.titik.indeks), peta.y(u.titik.nilai)),
        3,
        Paint()..color = u.garis.warna,
      );
      _tulis(canvas, u.label, lebar + 6, posisi[i]);
    }
    // "0" tidak ditulis bila akan menimpa nama garis.
    if (posisi.every((p) => (p - yNol).abs() >= 13 * skala)) {
      _tulis(canvas, _teks('0', WarnaSeluler.teks3), lebar + 6, yNol);
    }

    if (n == 0) return;
    final yTanggal = size.height - 9 * skala;
    final awal = _teks(labelTanggalSumbu(tanggal.first), WarnaSeluler.teks3);
    _tulis(canvas, awal, n == 1 ? x(0) - awal.width / 2 : 0, yTanggal);
    if (n > 1) {
      final akhir = _teks(labelTanggalSumbu(tanggal.last), WarnaSeluler.teks3);
      _tulis(canvas, akhir, lebar - akhir.width, yTanggal);
    }
  }

  void _jalur(
    Canvas canvas,
    List<double?> nilai,
    double Function(int) x,
    double Function(double) y,
    Color warna,
    double tebal, {
    required bool putus,
  }) {
    final jalur = Path();
    var sedang = false;
    for (var i = 0; i < nilai.length; i++) {
      final v = nilai[i];
      if (v == null) {
        sedang = false;
        continue;
      }
      final titik = Offset(x(i), y(v));
      if (sedang) {
        jalur.lineTo(titik.dx, titik.dy);
      } else {
        jalur.moveTo(titik.dx, titik.dy);
        // Titik terpencil di antara dua hari hilang tetap terlihat.
        if (i + 1 >= nilai.length || nilai[i + 1] == null) {
          canvas.drawCircle(titik, tebal, Paint()..color = warna);
        }
        sedang = true;
      }
    }
    final cat = Paint()
      ..color = warna
      ..style = PaintingStyle.stroke
      ..strokeWidth = tebal
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round;
    if (!putus) {
      canvas.drawPath(jalur, cat);
      return;
    }
    for (final m in jalur.computeMetrics()) {
      for (var d = 0.0; d < m.length; d += 10) {
        canvas.drawPath(m.extractPath(d, d + 5), cat);
      }
    }
  }

  @override
  bool shouldRepaint(_Pelukis lama) => true;
}
