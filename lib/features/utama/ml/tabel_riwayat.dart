import 'package:flutter/material.dart';

import '../../../core/format/format_angka.dart';
import '../../../core/format/format_tanggal.dart';
import '../../../data/models/ml_prediction.dart';
import '../../../ui/tema/zy_colors.dart';
import '../../../ui/tema/zy_text.dart';
import 'format_ml.dart';

/// Tabel riwayat prediksi: [jumlahBaris] baris terakhir dengan Tanggal, Skor
/// (selalu bersama base rate), Arah (sinyal), dan Hasil 10H. Baris yang
/// belum selesai ditulis "berjalan", bukan menang atau kalah. Dipakai di
/// halaman Detail (P11); keterangan definisi hasil ada di bawah tabel.
class TabelRiwayatPrediksi extends StatelessWidget {
  /// Membuat tabel dari [prediksi] (urut tanggal MENURUN, terbaru dulu).
  const TabelRiwayatPrediksi({required this.prediksi, super.key});

  /// Prediksi satu saham, terbaru dulu.
  final List<MlPrediction> prediksi;

  /// Jumlah baris yang ditampilkan.
  static const int jumlahBaris = 6;

  static const List<(String, int)> _kolom = [
    ('Tanggal', 3),
    ('Skor / base', 4),
    ('Arah', 3),
    ('Hasil 10H', 4),
  ];

  @override
  Widget build(BuildContext context) {
    final baris = prediksi.take(jumlahBaris).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          height: 22,
          decoration: const BoxDecoration(
            border: Border(bottom: BorderSide(color: ZyColors.line)),
          ),
          child: Row(
            children: [
              for (final (nama, bobot) in _kolom)
                Expanded(flex: bobot, child: Text(nama, style: ZyText.catatan)),
            ],
          ),
        ),
        if (baris.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 6),
            child: Text(teksKosong, style: ZyText.isiTabelAngka),
          )
        else
          for (final p in baris) _BarisRiwayat(p: p),
        const SizedBox(height: 4),
        const Text(keteranganHasil10H, style: ZyText.catatan),
      ],
    );
  }
}

class _BarisRiwayat extends StatelessWidget {
  const _BarisRiwayat({required this.p});

  final MlPrediction p;

  @override
  Widget build(BuildContext context) {
    final sinyal = labelSinyal(p.signal);
    final hasil = hasil10H(p);
    final skor = p.probUp == null || p.baseRate == null
        ? teksKosong
        : '${formatDesimal(p.probUp, 3)} / ${formatDesimal(p.baseRate, 3)}';
    Widget sel(int bobot, String teks, {Color? warna}) => Expanded(
          flex: bobot,
          child: Text(
            teks,
            maxLines: 1,
            overflow: TextOverflow.clip,
            softWrap: false,
            style: ZyText.isiTabelAngka.copyWith(
              fontSize: 11.5,
              color: warna ?? ZyColors.text,
            ),
          ),
        );
    return Container(
      height: 24,
      alignment: Alignment.centerLeft,
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: ZyColors.rowLine)),
      ),
      child: Row(
        children: [
          sel(3, formatTanggal(p.tradeDate)),
          sel(4, skor),
          sel(3, sinyal.teks, warna: sinyal.warna),
          sel(
            4,
            hasil.teks,
            warna: hasil.kata == 'berjalan' ? ZyColors.dim : hasil.arah.warna,
          ),
        ],
      ),
    );
  }
}
