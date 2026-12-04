/// Kurva ekuitas R dan distribusi R, digambar dengan CustomPainter (tanpa
/// paket grafik). Nilainya juga dibacakan lewat Semantics, dan penanda tidak
/// hanya warna (aturan f).
library;

import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/format/format_angka.dart';
import '../../../core/format/format_tanggal.dart';
import '../../../core/status/freshness_status.dart';
import '../../../core/swing/jurnal/grafik_jurnal.dart';
import '../../../ui/komponen/zy_panel.dart';
import '../../../ui/komponen/zy_status_tag.dart';
import '../../../ui/tema/zy_colors.dart';
import '../../../ui/tema/zy_text.dart';
import 'data_jurnal.dart';
import 'format_jurnal.dart';

/// Tinggi tiga panel baris grafik.
const double tinggiPanelGrafik = 232;

/// Tinggi isi di bawah header panel.
const double _tinggiIsi = tinggiPanelGrafik - ZyPanel.tinggiHeader - 18;

Widget _tag(DataJurnal data, bool ada) => ada
    ? TagPanelJurnal(status: data.status, contoh: data.contoh)
    : const ZyStatusTag(FreshnessStatus.kosong);

class _Kosong extends StatelessWidget {
  const _Kosong(this.teks);

  final String teks;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: _tinggiIsi,
    child: Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Text(
          teks,
          textAlign: TextAlign.center,
          style: ZyText.isiTabelRapat.copyWith(color: ZyColors.dim),
        ),
      ),
    ),
  );
}

/// Kalimat Semantics kurva ekuitas.
String ucapanKurva(List<TitikEkuitas> titik) {
  if (titik.isEmpty) return 'Kurva ekuitas: belum ada R.';
  final akhir = titik.last.kumulatif;
  var rendah = 0.0;
  var tinggi = 0.0;
  for (final t in titik) {
    rendah = math.min(rendah, t.kumulatif);
    tinggi = math.max(tinggi, t.kumulatif);
  }
  return 'Kurva R kumulatif menurut urutan tanggal status. Nilai akhir '
      '${formatTanda(akhir, 2)}R dari ${titik.length} entry, '
      '${formatTanggal(titik.first.tanggal)} sampai '
      '${formatTanggal(titik.last.tanggal)}. Terendah '
      '${formatTanda(rendah, 2)}R, tertinggi ${formatTanda(tinggi, 2)}R.';
}

/// Panel kurva ekuitas.
class PanelKurvaEkuitas extends StatelessWidget {
  /// Membuat panel.
  const PanelKurvaEkuitas({required this.data, super.key});

  /// Data jurnal.
  final DataJurnal data;

  @override
  Widget build(BuildContext context) {
    final titik = kurvaEkuitas(data.baris);
    return ZyPanel(
      judul: 'Kurva ekuitas · R kumulatif',
      aksi: _tag(data, titik.isNotEmpty),
      child: titik.isEmpty
          ? const _Kosong(
              'Belum ada entry dengan TP atau SL. Kurva menunggu TP1, TP2, '
              'atau SL.',
            )
          : Semantics(
              container: true,
              label: ucapanKurva(titik),
              excludeSemantics: true,
              child: SizedBox(
                height: _tinggiIsi,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        Text(
                          teksR(titik.last.kumulatif, digit: 2),
                          style: ZyText.hargaBesar.copyWith(
                            fontSize: 18,
                            color: warnaR(titik.last.kumulatif),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'dari ${formatInt(titik.length)} entry · '
                            '▲ untung ▼ rugi',
                            style: ZyText.catatan.copyWith(color: ZyColors.dim),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Expanded(
                      child: CustomPaint(painter: PelukisKurva(titik)),
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}

/// Melukis garis kumulatif dari nol, garis acuan nol (putus-putus), dan satu
/// penanda per entry: segitiga ke atas bila R positif, ke bawah bila negatif.
class PelukisKurva extends CustomPainter {
  /// Membuat pelukis untuk [titik] (tidak kosong).
  const PelukisKurva(this.titik);

  /// Titik kurva.
  final List<TitikEkuitas> titik;

  @override
  void paint(Canvas canvas, Size size) {
    final nilai = [0.0, for (final t in titik) t.kumulatif];
    final rendah = nilai.reduce(math.min);
    final tinggi = nilai.reduce(math.max);
    final rentang = (tinggi - rendah) == 0 ? 1.0 : tinggi - rendah;
    const tepi = 6.0;
    double x(int i) =>
        tepi + i / (nilai.length - 1) * math.max(0, size.width - 2 * tepi);
    double y(double v) =>
        tepi + (tinggi - v) / rentang * math.max(0, size.height - 2 * tepi);

    final nol = Paint()
      ..color = ZyColors.lineControl
      ..strokeWidth = 1;
    for (var dx = 0.0; dx < size.width; dx += 6) {
      canvas.drawLine(Offset(dx, y(0)), Offset(dx + 3, y(0)), nol);
    }

    final garis = Path()..moveTo(x(0), y(0));
    for (var i = 1; i < nilai.length; i++) {
      garis.lineTo(x(i), y(nilai[i]));
    }
    canvas.drawPath(
      garis,
      Paint()
        ..color = ZyColors.accent
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6,
    );

    for (var i = 0; i < titik.length; i++) {
      final pusat = Offset(x(i + 1), y(titik[i].kumulatif));
      final arah = titik[i].r >= 0 ? -1.0 : 1.0;
      final segitiga = Path()
        ..moveTo(pusat.dx, pusat.dy + arah * 4)
        ..lineTo(pusat.dx - 3.5, pusat.dy - arah * 2.5)
        ..lineTo(pusat.dx + 3.5, pusat.dy - arah * 2.5)
        ..close();
      canvas.drawPath(segitiga, Paint()..color = warnaR(titik[i].r));
    }
  }

  @override
  bool shouldRepaint(PelukisKurva lama) =>
      lama.titik.length != titik.length ||
      Iterable<int>.generate(titik.length).any(
        (i) =>
            lama.titik[i].r != titik[i].r ||
            lama.titik[i].kumulatif != titik[i].kumulatif,
      );
}

/// Kalimat Semantics distribusi R.
String ucapanHistogram(Map<TabungR, int> cacah) =>
    'Distribusi R, jumlah entry per rentang. '
    '${[for (final e in cacah.entries) '${e.key.label}: ${e.value}'].join(', ')}.';

Color _warnaTabung(TabungR t) => switch (t) {
  TabungR.sl => ZyColors.down,
  TabungR.nolSatu => ZyColors.volUp,
  TabungR.satuDua || TabungR.duaTiga => ZyColors.up,
  TabungR.lebihTiga => ZyColors.tp2,
};

/// Panel distribusi R: lima batang dengan jumlah dan label teks.
class PanelDistribusiR extends StatelessWidget {
  /// Membuat panel.
  const PanelDistribusiR({required this.data, super.key});

  /// Data jurnal.
  final DataJurnal data;

  @override
  Widget build(BuildContext context) {
    final cacah = histogramR(data.baris);
    final ada = cacah.values.any((n) => n > 0);
    return ZyPanel(
      judul: 'Distribusi R',
      aksi: _tag(data, ada),
      child: !ada
          ? const _Kosong('Histogram menunggu entry dengan TP atau SL.')
          : Semantics(
              container: true,
              label: ucapanHistogram(cacah),
              excludeSemantics: true,
              child: SizedBox(
                height: _tinggiIsi,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      child: CustomPaint(painter: PelukisHistogram(cacah)),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        for (final t in TabungR.values)
                          Expanded(
                            child: Text(
                              t.label,
                              textAlign: TextAlign.center,
                              style: ZyText.catatan.copyWith(
                                fontSize: 10,
                                color: ZyColors.dim,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}

/// Melukis batang histogram dengan jumlah di atasnya. Urutan batang sama
/// dengan label teks di bawah kanvas.
class PelukisHistogram extends CustomPainter {
  /// Membuat pelukis.
  const PelukisHistogram(this.cacah);

  /// Cacah per tabung.
  final Map<TabungR, int> cacah;

  @override
  void paint(Canvas canvas, Size size) {
    const ruangAngka = 16.0;
    final terbanyak = math.max(1, cacah.values.fold(0, math.max));
    final lebarKolom = size.width / TabungR.values.length;
    final dasar = size.height - 1;
    canvas.drawLine(
      Offset(0, dasar),
      Offset(size.width, dasar),
      Paint()..color = ZyColors.lineControl,
    );
    for (var i = 0; i < TabungR.values.length; i++) {
      final t = TabungR.values[i];
      final n = cacah[t] ?? 0;
      final tinggi = n / terbanyak * math.max(0, dasar - ruangAngka);
      final kiri = i * lebarKolom + lebarKolom * 0.18;
      final lebar = lebarKolom * 0.64;
      canvas.drawRect(
        Rect.fromLTWH(kiri, dasar - tinggi, lebar, tinggi),
        Paint()..color = _warnaTabung(t),
      );
      final teks = TextPainter(
        text: TextSpan(
          text: formatInt(n),
          style: ZyText.isiTabelAngka.copyWith(fontSize: 11),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      teks.paint(
        canvas,
        Offset(
          kiri + (lebar - teks.width) / 2,
          dasar - tinggi - teks.height - 1,
        ),
      );
      teks.dispose();
    }
  }

  @override
  bool shouldRepaint(PelukisHistogram lama) =>
      TabungR.values.any((t) => lama.cacah[t] != cacah[t]);
}
