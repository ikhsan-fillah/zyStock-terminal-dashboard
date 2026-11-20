import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/format/format_angka.dart';
import '../../../core/format/perubahan.dart';
import '../../../data/models/ml_prediction.dart';
import '../../../ui/komponen/zy_change_text.dart';
import '../../../ui/tema/zy_colors.dart';
import '../../../ui/tema/zy_text.dart';

/// "Pendorong skor": fitur dengan kontribusi terbesar (log-odds) sebagai
/// batang berarah dari garis tengah. Kanan = menaikkan skor, kiri =
/// menurunkannya. Arah juga ditulis (▲ +0,12 / ▼ −0,31), jadi bukan warna
/// saja. Nama fitur ditampilkan apa adanya dari data. Tanpa data: "-".
class BarPendorong extends StatelessWidget {
  /// Membuat batang untuk [drivers] (null atau kosong menjadi "-").
  const BarPendorong({required this.drivers, super.key});

  /// Pendorong dari `ml_prediction.drivers`.
  final List<MlDriver>? drivers;

  /// Lebar kolom nama fitur.
  static const double _lebarNama = 140;

  /// Lebar kolom nilai.
  static const double _lebarNilai = 112;

  @override
  Widget build(BuildContext context) {
    final daftar = drivers;
    return Semantics(
      container: true,
      label: 'Pendorong skor',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text('Pendorong skor (kontribusi log-odds)', style: ZyText.catatan),
          const SizedBox(height: 4),
          if (daftar == null || daftar.isEmpty)
            const Text(teksKosong, style: ZyText.isiTabelAngka)
          else
            _Batang(daftar: daftar),
        ],
      ),
    );
  }
}

class _Batang extends StatelessWidget {
  const _Batang({required this.daftar});

  final List<MlDriver> daftar;

  @override
  Widget build(BuildContext context) {
    final maks = daftar
        .map((d) => d.contribution?.abs() ?? 0)
        .fold<double>(0, math.max);
    return Column(
      children: [
        for (final d in daftar)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 2),
            child: Row(
              children: [
                SizedBox(
                  width: BarPendorong._lebarNama,
                  child: Text(
                    d.feature,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: ZyText.isiTabelAngka.copyWith(fontSize: 11),
                  ),
                ),
                Expanded(child: _BatangSatu(kontribusi: d.contribution, maks: maks)),
                SizedBox(
                  width: BarPendorong._lebarNilai,
                  child: _NilaiDriver(driver: d),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _BatangSatu extends StatelessWidget {
  const _BatangSatu({required this.kontribusi, required this.maks});

  final double? kontribusi;
  final double maks;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 14,
      child: CustomPaint(
        painter: _PainterBatang(kontribusi: kontribusi, maks: maks),
        size: const Size.fromHeight(14),
      ),
    );
  }
}

class _PainterBatang extends CustomPainter {
  const _PainterBatang({required this.kontribusi, required this.maks});

  final double? kontribusi;
  final double maks;

  @override
  void paint(Canvas canvas, Size size) {
    final tengah = size.width / 2;
    canvas.drawLine(
      Offset(tengah, 0),
      Offset(tengah, size.height),
      Paint()
        ..color = ZyColors.lineControl
        ..strokeWidth = 1,
    );
    final k = kontribusi;
    if (k == null || maks <= 0) return;
    final panjang = (k.abs() / maks).clamp(0.0, 1.0) * (tengah - 2);
    final kanan = k >= 0;
    final kotak = kanan
        ? Rect.fromLTWH(tengah + 1, 3, panjang, size.height - 6)
        : Rect.fromLTWH(tengah - 1 - panjang, 3, panjang, size.height - 6);
    canvas.drawRect(kotak, Paint()..color = kanan ? ZyColors.volUp : ZyColors.volDown);
  }

  @override
  bool shouldRepaint(_PainterBatang old) =>
      old.kontribusi != kontribusi || old.maks != maks;
}

class _NilaiDriver extends StatelessWidget {
  const _NilaiDriver({required this.driver});

  final MlDriver driver;

  @override
  Widget build(BuildContext context) {
    final k = bulatkanUntukTampil(driver.contribution, 2);
    final arah = ZyArah.dari(k);
    final teksK = k == null
        ? teksKosong
        : switch (arah) {
            ZyArah.naik => '▲ +${formatDesimal(k.abs(), 2)}',
            ZyArah.turun => '▼ −${formatDesimal(k.abs(), 2)}',
            ZyArah.nol || ZyArah.kosong => '◆ ${formatDesimal(k.abs(), 2)}',
          };
    return Row(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        Flexible(
          child: Text(
            'nilai ${formatDesimal(driver.value, 2)}',
            maxLines: 1,
            overflow: TextOverflow.clip,
            style: ZyText.catatan,
          ),
        ),
        const SizedBox(width: 6),
        Text(
          teksK,
          maxLines: 1,
          softWrap: false,
          style: ZyText.isiTabelAngka.copyWith(fontSize: 11, color: arah.warna),
        ),
      ],
    );
  }
}
