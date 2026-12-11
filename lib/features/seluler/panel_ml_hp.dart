/// Sinyal ML di tab Detail (artboard 3): pendukung minor.
///
/// `prob_up` adalah peluang harga menyentuh batas atas lebih dulu, bukan
/// peluang naik, dan selalu tampil bersama `base_rate`, rekam jejak live, dan
/// "Bukan saran investasi." (sama dengan panel ML desktop). Tanda ML berteks,
/// bukan hanya warna.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/format/format_angka.dart';
import '../../core/format/format_tanggal.dart';
import '../../core/format/perubahan.dart';
import '../../core/idx/kode_saham.dart';
import '../../core/ml/status_prediksi.dart';
import '../../core/ml/teks_ml.dart';
import '../../data/models/ml_prediction.dart';
import '../../ui/tema_seluler/huruf_seluler.dart';
import '../../ui/tema_seluler/ikon_seluler.dart';
import '../../ui/tema_seluler/komponen_seluler.dart';
import '../../ui/tema_seluler/warna_seluler.dart';
import '../utama/data_utama.dart';
import '../utama/ml/data_ml.dart';
import 'komponen_ihsg.dart';
import 'panel_broker_summary_hp.dart';
import '../../core/seluler/istilah.dart';

TextStyle get _isi =>
    HurufSeluler.isi(15, warna: WarnaSeluler.teks2, tinggi: 1.4);

TextStyle get _catatan =>
    HurufSeluler.isi(13, warna: WarnaSeluler.teks3, tinggi: 1.4);

/// Selisih skor terhadap base rate: "+0,085 dari base", "sama dengan base".
String teksSelisihHp(double prob, double base) {
  final d = bulatkanUntukTampil(prob - base, 3)!;
  if (d == 0) return 'sama dengan base';
  return '${d > 0 ? '+' : tandaMinus}${formatDesimal(d.abs(), 3)} dari base';
}

/// Kartu sinyal ML satu saham.
class SinyalMlHp extends ConsumerWidget {
  /// Membuat kartu.
  const SinyalMlHp({required this.kode, super.key});

  /// Kode saham.
  final String kode;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final prediksi = ref.watch(prediksiMlProvider(kode));
    final acuan =
        ref.watch(tanggalAcuanProvider) ??
        ref.watch(kesegaranProvider(kode)).value?.refDate;
    final p = prediksi.value?.firstOrNull;
    final status = prediksi.hasValue
        ? statusPrediksi(tanggalPrediksi: p?.tradeDate, refDate: acuan)
        : null;

    final Widget isi;
    if (!prediksi.hasValue && prediksi.hasError) {
      isi = KartuKeadaan(
        'Data ML gagal dibaca.',
        onCoba: () {
          ref.invalidate(modelMlProvider);
          ref.invalidate(prediksiMlProvider(kode));
        },
      );
    } else if (!prediksi.hasValue) {
      isi = const KartuTunggu();
    } else if (p == null) {
      isi = KartuKeadaan(
        'Belum ada prediksi model produksi untuk ${labelKode(kode)}.',
      );
    } else {
      isi = _Kartu(p);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const JudulBroker(
          'Sinyal ML',
          istilah: Istilah.probUp,
          kanan: TagSeluler(
            'Model ML',
            latar: WarnaSeluler.dasar,
            warna: WarnaSeluler.lavender,
            garis: WarnaSeluler.lavender,
          ),
        ),
        const SizedBox(height: 12),
        isi,
        // Tanpa tanggal acuan, segar atau basi tidak bisa dinilai: tanpa tag.
        if (status != null) ...[
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerLeft,
            child: TagStatus(
              status,
              keterangan: p == null
                  ? null
                  : 'prediksi ${formatTanggal(p.tradeDate)}',
            ),
          ),
        ],
      ],
    );
  }
}

class _Kartu extends ConsumerWidget {
  const _Kartu(this.p);

  final MlPrediction p;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final prob = p.probUp;
    final base = p.baseRate;
    final jejak = ref.watch(rekamJejakProvider);
    return CustomPaint(
      foregroundPainter: const GarisPutus(warna: WarnaSeluler.lavender),
      child: KartuSeluler(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (prob == null || base == null) ...[
              Text(teksKosong, style: HurufSeluler.judul(40)),
              Text('Skor tidak ditampilkan tanpa base rate.', style: _isi),
            ] else ...[
              MergeSemantics(
                child: Wrap(
                  spacing: 14,
                  crossAxisAlignment: WrapCrossAlignment.end,
                  children: [
                    Text(formatDesimal(prob, 3), style: HurufSeluler.judul(40)),
                    Text(
                      'prob_up, banding base rate ${formatDesimal(base, 3)}',
                      style: _isi,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              ExcludeSemantics(
                child: _Skala(prob: prob, base: base),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  IkonSeluler(
                    switch (bulatkanUntukTampil(prob - base, 3)!) {
                      > 0 => JenisIkon.trenNaik,
                      < 0 => JenisIkon.trenTurun,
                      _ => JenisIkon.netral,
                    },
                    ukuran: 15,
                    tebal: 2.6,
                    warna: WarnaSeluler.teks,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      '${teksSelisihHp(prob, base)}. Garis putih: base rate.',
                      style: HurufSeluler.isi(13, berat: FontWeight.w700),
                    ),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 12),
            Text(
              'Peluang harga menyentuh batas atas lebih dulu, bukan peluang '
              'naik. Hanya pendukung minor; arah tetap dari analisa Claude.',
              style: _isi,
            ),
            const SizedBox(height: 10),
            Text(
              jejak.value == null
                  ? 'Rekam jejak live: $teksKosong.'
                  : teksRekamJejak(jejak.value!),
              style: _catatan,
            ),
            const SizedBox(height: 4),
            Text(teksBukanSaran, style: _catatan),
          ],
        ),
      ),
    );
  }
}

/// Batang 0 sampai 1 berisi skor, dengan garis tegak pada base rate.
class _Skala extends StatelessWidget {
  const _Skala({required this.prob, required this.base});

  final double prob;
  final double base;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 28,
    child: LayoutBuilder(
      builder: (context, batas) => Stack(
        children: [
          Positioned(
            left: 0,
            right: 0,
            top: 6,
            height: 16,
            child: Container(
              decoration: const ShapeDecoration(
                color: WarnaSeluler.permukaan3,
                shape: StadiumBorder(),
              ),
            ),
          ),
          Positioned(
            left: 0,
            top: 6,
            height: 16,
            width: batas.maxWidth * prob.clamp(0, 1),
            child: const DecoratedBox(
              decoration: ShapeDecoration(
                color: WarnaSeluler.lavender,
                shape: StadiumBorder(),
              ),
            ),
          ),
          Positioned(
            left: (batas.maxWidth * base.clamp(0, 1) - 1.5).clamp(
              0,
              batas.maxWidth - 3,
            ),
            top: 0,
            bottom: 0,
            width: 3,
            child: const ColoredBox(color: WarnaSeluler.teks),
          ),
        ],
      ),
    ),
  );
}
