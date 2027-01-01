/// Grafik di Kartu potensi (MK6): potensi per malam, 60 hari + hari ini, dan
/// harga hari ini. Susur hanya gerak mendatar, jadi halaman tetap bisa
/// digulir.
library;

import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/buy_sell/titik_balik.dart' show NilaiHarian;
import '../../ui/tema_seluler/huruf_seluler.dart';
import '../../ui/tema_seluler/warna_seluler.dart';

/// Potensi per malam, umur 1 sampai 9; bayang = rentang.
class PelukisPotensi extends CustomPainter {
  const PelukisPotensi(this.harian, this.tinta);

  final List<NilaiHarian> harian;
  final Color tinta;

  @override
  void paint(Canvas canvas, Size size) {
    final slot = size.width / 9;
    final bawah = size.height - 18;
    double x(int umur) => slot * (umur - 0.5);
    double y(num p) => 6 + (bawah - 12) * (1 - p / 100);
    final awal = harian.isEmpty ? null : harian.first.nilai.persen;
    if (awal != null) {
      for (var d = 0.0; d < size.width; d += 8) {
        canvas.drawLine(
          Offset(d, y(awal)),
          Offset(math.min(d + 4, size.width), y(awal)),
          Paint()
            ..strokeWidth = 1.5
            ..color = tinta,
        );
      }
    }
    Offset? sebelum;
    for (final h in harian) {
      final p = h.nilai.persen;
      final r = h.nilai.rentang;
      if (r != null) {
        canvas.drawRect(
          Rect.fromLTRB(
            x(h.umur) - slot * 0.3,
            y(r.$2),
            x(h.umur) + slot * 0.3,
            y(r.$1),
          ),
          Paint()..color = tinta.withValues(alpha: 0.18),
        );
      }
      if (p == null) continue;
      final titik = Offset(x(h.umur), y(p));
      if (sebelum != null) {
        canvas.drawLine(
          sebelum,
          titik,
          Paint()
            ..strokeWidth = 2.5
            ..color = tinta,
        );
      }
      canvas.drawCircle(
        titik,
        identical(h, harian.last) ? 7 : 4,
        Paint()..color = tinta,
      );
      sebelum = titik;
    }
    for (var u = 1; u <= 9; u++) {
      final t = TextPainter(
        text: TextSpan(
          text: '$u',
          style: HurufSeluler.isi(11, berat: FontWeight.w700, warna: tinta),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      t.paint(canvas, Offset(x(u) - t.width / 2, size.height - t.height));
      t.dispose();
    }
  }

  @override
  bool shouldRepaint(PelukisPotensi lama) =>
      lama.harian != harian || lama.tinta != tinta;
}

/// Satu titik grafik garis: nilai dan keterangannya saat disusur.
typedef TitikGaris = ({double nilai, String teks});

/// Garis harga dengan garis datar [acuan] (harga titik). Susur satu jari
/// mendatar menampilkan keterangan titik yang disentuh.
class GrafikGarisHp extends StatefulWidget {
  const GrafikGarisHp({
    required this.titik,
    required this.acuan,
    required this.label,
    this.tandai,
    super.key,
  });

  final List<TitikGaris> titik;
  final double acuan;

  /// Label pembaca layar.
  final String label;

  /// Indeks yang diberi bulatan (bar titik).
  final int? tandai;

  @override
  State<GrafikGarisHp> createState() => _GrafikGarisState();
}

class _GrafikGarisState extends State<GrafikGarisHp> {
  int? _susur;

  @override
  Widget build(BuildContext context) {
    final titik = widget.titik;
    if (titik.length < 2) {
      return Text('-', style: HurufSeluler.isi(13));
    }
    final i = _susur != null && _susur! < titik.length ? _susur! : null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          titik[i ?? titik.length - 1].teks,
          style: HurufSeluler.isi(13, warna: WarnaSeluler.teks2),
        ),
        const SizedBox(height: 6),
        Semantics(
          image: true,
          label: widget.label,
          child: LayoutBuilder(
            builder: (context, batas) {
              void susur(Offset p) => setState(() {
                _susur = (p.dx / batas.maxWidth * (titik.length - 1))
                    .round()
                    .clamp(0, titik.length - 1);
              });
              void lepas() => setState(() => _susur = null);
              return GestureDetector(
                behavior: HitTestBehavior.opaque,
                onHorizontalDragStart: (d) => susur(d.localPosition),
                onHorizontalDragUpdate: (d) => susur(d.localPosition),
                onHorizontalDragEnd: (_) => lepas(),
                onHorizontalDragCancel: lepas,
                child: SizedBox(
                  height: 120,
                  width: batas.maxWidth,
                  child: CustomPaint(
                    painter: _PelukisGaris(
                      titik,
                      widget.acuan,
                      widget.tandai,
                      i,
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _PelukisGaris extends CustomPainter {
  const _PelukisGaris(this.titik, this.acuan, this.tandai, this.susur);

  final List<TitikGaris> titik;
  final double acuan;
  final int? tandai, susur;

  @override
  void paint(Canvas canvas, Size size) {
    var lo = acuan, hi = acuan;
    for (final t in titik) {
      lo = math.min(lo, t.nilai);
      hi = math.max(hi, t.nilai);
    }
    final jarak = hi == lo ? 1.0 : hi - lo;
    double x(int i) => size.width * i / (titik.length - 1);
    double y(double v) => 4 + (size.height - 8) * (1 - (v - lo) / jarak);
    for (var d = 0.0; d < size.width; d += 8) {
      canvas.drawLine(
        Offset(d, y(acuan)),
        Offset(math.min(d + 4, size.width), y(acuan)),
        Paint()..color = WarnaSeluler.kunyit,
      );
    }
    final jalur = Path()..moveTo(0, y(titik.first.nilai));
    for (var i = 1; i < titik.length; i++) {
      jalur.lineTo(x(i), y(titik[i].nilai));
    }
    canvas.drawPath(
      jalur,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = WarnaSeluler.teks,
    );
    final t = tandai;
    if (t != null && t >= 0 && t < titik.length) {
      canvas.drawCircle(
        Offset(x(t), y(titik[t].nilai)),
        5,
        Paint()..color = WarnaSeluler.kunyit,
      );
    }
    final s = susur;
    if (s != null) {
      canvas.drawLine(
        Offset(x(s), 0),
        Offset(x(s), size.height),
        Paint()..color = WarnaSeluler.teks3,
      );
    }
  }

  @override
  bool shouldRepaint(_PelukisGaris lama) =>
      lama.titik != titik ||
      lama.acuan != acuan ||
      lama.susur != susur ||
      lama.tandai != tandai;
}
