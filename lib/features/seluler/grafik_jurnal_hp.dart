/// Kurva ekuitas dan distribusi R (artboard 5), digambar untuk lebar HP.
/// Titik dan tabungnya dari `grafik_jurnal.dart`, sama dengan desktop.
library;

import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/format/format_angka.dart';
import '../../core/swing/jurnal/grafik_jurnal.dart';
import '../../core/swing/jurnal/ringkasan_jurnal.dart';
import '../../core/swing/jurnal/teks_jurnal.dart';
import '../../ui/tema_seluler/huruf_seluler.dart';
import '../../ui/tema_seluler/ikon_seluler.dart';
import '../../ui/tema_seluler/komponen_seluler.dart';
import '../../ui/tema_seluler/warna_seluler.dart';
import '../swing/jurnal/data_jurnal.dart';

/// Nilai R dengan ikon tren (netral ◆) dan tanda, mis. "+7,00 R". Ikon
/// dibacakan "naik" atau "turun".
class NilaiR extends StatelessWidget {
  /// Membuat nilai.
  const NilaiR(this.r, {this.digit = 1, this.ukuran = 15, super.key});

  /// R.
  final double r;

  /// Angka desimal.
  final int digit;

  /// Ukuran huruf.
  final double ukuran;

  @override
  Widget build(BuildContext context) {
    final warna = r > 0
        ? WarnaSeluler.naik
        : (r < 0 ? WarnaSeluler.turun : WarnaSeluler.teks2);
    final skala = MediaQuery.textScalerOf(context).scale(ukuran);
    return Semantics(
      container: true,
      label:
          '${r > 0 ? 'naik' : (r < 0 ? 'turun' : 'netral')} '
          '${formatTanda(r, digit)} R',
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IkonSeluler(
            r > 0
                ? JenisIkon.trenNaik
                : (r < 0 ? JenisIkon.trenTurun : JenisIkon.netral),
            ukuran: skala * 1.2,
            tebal: 2.6,
            warna: warna,
          ),
          const SizedBox(width: 5),
          Flexible(
            child: Text(
              '${formatTanda(r, digit)} R',
              style: HurufSeluler.judul(ukuran, warna: warna),
            ),
          ),
        ],
      ),
    );
  }
}

TextStyle get _judul => HurufSeluler.judul(20, berat: FontWeight.w700);

TextStyle get _catatan => HurufSeluler.isi(13, warna: WarnaSeluler.teks3);

/// Kartu kurva ekuitas.
class KurvaEkuitasHp extends StatelessWidget {
  /// Membuat kartu.
  const KurvaEkuitasHp({
    required this.data,
    required this.ringkasan,
    super.key,
  });

  /// Data jurnal.
  final DataJurnal data;

  /// Ringkasan seluruh baris.
  final RingkasanJurnal ringkasan;

  @override
  Widget build(BuildContext context) {
    final titik = kurvaEkuitas(data.baris);
    final rata = ringkasan.rataR;
    return KartuSeluler(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 12,
            runSpacing: 6,
            children: [
              Semantics(
                header: true,
                child: Text('Kurva ekuitas', style: _judul),
              ),
              if (titik.isEmpty)
                Text(teksKosong, style: _judul)
              else
                NilaiR(titik.last.kumulatif, digit: 2, ukuran: 22),
            ],
          ),
          const SizedBox(height: 10),
          if (titik.isEmpty)
            Text(
              'Belum ada entry dengan TP atau SL. Kurva menunggu TP1, TP2, '
              'atau SL.',
              style: HurufSeluler.isi(15, warna: WarnaSeluler.teks2),
            )
          else ...[
            Semantics(
              container: true,
              label: ucapanKurva(titik),
              excludeSemantics: true,
              child: SizedBox(
                height: 140,
                child: CustomPaint(painter: _PelukisKurva(titik)),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'R kumulatif dari ${formatInt(titik.length)} entry'
              '${rata == null ? '' : ', rata-rata ${formatTanda(rata, 2)} R'}.',
              style: _catatan,
            ),
          ],
        ],
      ),
    );
  }
}

/// Garis dari nol, isian ke garis nol (putus-putus), dan titik di ujung.
class _PelukisKurva extends CustomPainter {
  const _PelukisKurva(this.titik);

  final List<TitikEkuitas> titik;

  @override
  void paint(Canvas canvas, Size size) {
    final nilai = [0.0, for (final t in titik) t.kumulatif];
    final rendah = nilai.reduce(math.min);
    final tinggi = nilai.reduce(math.max);
    final rentang = (tinggi - rendah) == 0 ? 1.0 : tinggi - rendah;
    const tepi = 8.0;
    double x(int i) =>
        tepi + i / (nilai.length - 1) * math.max(0, size.width - 2 * tepi);
    double y(double v) =>
        tepi + (tinggi - v) / rentang * math.max(0, size.height - 2 * tepi);

    final nol = Paint()
      ..color = WarnaSeluler.permukaan3
      ..strokeWidth = 1.5;
    for (var dx = 0.0; dx < size.width; dx += 8) {
      canvas.drawLine(Offset(dx, y(0)), Offset(dx + 4, y(0)), nol);
    }

    final garis = Path()..moveTo(x(0), y(0));
    for (var i = 1; i < nilai.length; i++) {
      garis.lineTo(x(i), y(nilai[i]));
    }
    final isian = Path.from(garis)
      ..lineTo(x(nilai.length - 1), y(0))
      ..close();
    canvas
      ..drawPath(
        isian,
        Paint()..color = WarnaSeluler.lavender.withValues(alpha: 0.14),
      )
      ..drawPath(
        garis,
        Paint()
          ..color = WarnaSeluler.lavender
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..strokeJoin = StrokeJoin.round
          ..strokeCap = StrokeCap.round,
      )
      ..drawCircle(
        Offset(x(nilai.length - 1), y(nilai.last)),
        6,
        Paint()..color = WarnaSeluler.lavender,
      );
  }

  @override
  bool shouldRepaint(_PelukisKurva lama) =>
      lama.titik.length != titik.length ||
      Iterable<int>.generate(titik.length)
          .any((i) => lama.titik[i].kumulatif != titik[i].kumulatif);
}

/// Label pendek tabung untuk lebar HP; pembaca layar memakai label desktop.
String labelTabungHp(TabungR t) => switch (t) {
  TabungR.sl => '−1R',
  TabungR.nolSatu => '0–1R',
  TabungR.satuDua => '1–2R',
  TabungR.duaTiga => '2–3R',
  TabungR.lebihTiga => '>3R',
};

/// Kartu distribusi R: lima batang dengan jumlahnya.
class DistribusiRHp extends StatelessWidget {
  /// Membuat kartu.
  const DistribusiRHp({required this.data, super.key});

  /// Data jurnal.
  final DataJurnal data;

  @override
  Widget build(BuildContext context) {
    final cacah = histogramR(data.baris);
    final terbanyak = cacah.values.fold(0, math.max);
    return KartuSeluler(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            header: true,
            child: Text('Distribusi hasil', style: _judul),
          ),
          const SizedBox(height: 14),
          if (terbanyak == 0)
            Text(
              'Belum ada entry dengan TP atau SL.',
              style: HurufSeluler.isi(15, warna: WarnaSeluler.teks2),
            )
          else
            Semantics(
              container: true,
              label: ucapanHistogram(cacah),
              excludeSemantics: true,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  for (final (i, t) in TabungR.values.indexed) ...[
                    if (i > 0) const SizedBox(width: 8),
                    Expanded(
                      child: _Batang(
                        tabung: t,
                        jumlah: cacah[t]!,
                        terbanyak: terbanyak,
                      ),
                    ),
                  ],
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _Batang extends StatelessWidget {
  const _Batang({
    required this.tabung,
    required this.jumlah,
    required this.terbanyak,
  });

  final TabungR tabung;
  final int jumlah;
  final int terbanyak;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(
          formatInt(jumlah),
          style: HurufSeluler.isi(15, berat: FontWeight.w800),
        ),
      ),
      const SizedBox(height: 6),
      Container(
        // Nol sungguhan tetap punya alas tipis, bukan kolom hilang.
        height: jumlah == 0 ? 4 : math.max(108 * jumlah / terbanyak, 10),
        width: double.infinity,
        decoration: BoxDecoration(
          color: jumlah == 0
              ? WarnaSeluler.permukaan3
              : (tabung == TabungR.sl ? WarnaSeluler.turun : WarnaSeluler.naik),
          borderRadius: BorderRadius.circular(10),
        ),
      ),
      const SizedBox(height: 6),
      FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(
          labelTabungHp(tabung),
          style: HurufSeluler.isi(
            13,
            berat: FontWeight.w700,
            warna: WarnaSeluler.teks2,
          ),
        ),
      ),
    ],
  );
}
