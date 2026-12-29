/// LB3, IN1, ST9. Baris "Tanda" dan "Label" di bawah toolbar chart Detail.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/buy_sell/saham_terkuat.dart';
import '../../../ui/tema/zy_colors.dart';
import '../../../ui/tema/zy_text.dart';
import '../../utama/chart/baris_detail.dart' show ChipChart;
import 'data_buy_sell.dart';

const double tinggiBarisTanda = 33;

const String petunjukTanda =
    'Klik tanda untuk potensi awal, tekan tahan untuk rentang';

/// Tinggi satu deret tombol label berikut jaraknya.
const double _tinggiDeret = 27;

double _lebarTeks(String teks, TextStyle gaya, TextScaler skala) {
  final p = TextPainter(
    text: TextSpan(text: teks, style: gaya),
    textDirection: TextDirection.ltr,
    textScaler: skala,
  )..layout();
  final w = p.width;
  p.dispose();
  return w;
}

/// Tinggi baris "Label" pada panel chart selebar [lebarPanel]. Tombol yang
/// tidak muat turun ke deret berikutnya (putusan tahap 0).
double tinggiBarisLabel(double lebarPanel, TextScaler skala) {
  final gaya = ZyText.keterangan.copyWith(fontSize: 11.5);
  // Bingkai panel 2, jarak dalam 24, "Label" dan jaraknya.
  final ruang =
      lebarPanel - 26 - _lebarTeks('Label', ZyText.keterangan, skala) - 6;
  var deret = 1;
  var terpakai = 0.0;
  for (final l in LabelTerkuat.values) {
    // Jarak dalam 12 dan garis tepi 2.
    final w = _lebarTeks(l.nama, gaya, skala) + 14;
    if (terpakai > 0 && terpakai + 6 + w > ruang) {
      deret++;
      terpakai = w;
    } else {
      terpakai += (terpakai > 0 ? 6 : 0) + w;
    }
  }
  return tinggiBarisTanda + (deret - 1) * _tinggiDeret;
}

class BarisTanda extends ConsumerWidget {
  const BarisTanda({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pilihan = ref.watch(pilihanTandaProvider);
    final baris = Container(
      height: tinggiBarisTanda,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: ZyColors.line)),
      ),
      child: Row(
        children: [
          const Text('Tanda', style: ZyText.keterangan),
          for (final p in PilihanTanda.values) ...[
            const SizedBox(width: 6),
            ChipChart(
              key: Key('bs-pilih-${p.name}'),
              label: p.nama,
              nyala: p == pilihan,
              rapat: true,
              ucap: 'Tanda ${p.nama}',
              onTap: () => ref.read(pilihanTandaProvider.notifier).pilih(p),
            ),
          ],
          const SizedBox(width: 12),
          Expanded(
            // Petunjuk disembunyikan bila tidak muat; isinya di tooltip.
            child: LayoutBuilder(
              builder: (context, batas) {
                final p = TextPainter(
                  text: const TextSpan(
                    text: petunjukTanda,
                    style: ZyText.keterangan,
                  ),
                  textDirection: TextDirection.ltr,
                  textScaler: MediaQuery.textScalerOf(context),
                )..layout();
                final muat = p.width <= batas.maxWidth;
                p.dispose();
                // Petunjuk hanya untuk Titik balik (acuan 05g).
                if (pilihan != PilihanTanda.titikBalik) {
                  return const SizedBox.shrink();
                }
                return muat
                    ? const Text(
                        petunjukTanda,
                        textAlign: TextAlign.right,
                        style: ZyText.keterangan,
                      )
                    : const Align(
                        alignment: Alignment.centerRight,
                        child: Tooltip(
                          message: petunjukTanda,
                          child: Text('ⓘ', style: ZyText.keterangan),
                        ),
                      );
              },
            ),
          ),
        ],
      ),
    );
    if (pilihan != PilihanTanda.terkuat) return baris;
    final nyala = ref.watch(labelNyalaProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        baris,
        LayoutBuilder(
          builder: (context, batas) => Container(
            height: tinggiBarisLabel(
              batas.maxWidth + 2,
              MediaQuery.textScalerOf(context),
            ),
            padding: const EdgeInsets.fromLTRB(12, 4, 12, 4),
            decoration: const BoxDecoration(
              border: Border(bottom: BorderSide(color: ZyColors.line)),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Padding(
                  padding: EdgeInsets.only(top: 4),
                  child: Text('Label', style: ZyText.keterangan),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    children: [
                      for (final l in LabelTerkuat.values)
                        ChipChart(
                          key: Key('bs-label-pilih-${l.kode}'),
                          label: l.nama,
                          nyala: nyala.contains(l),
                          rapat: true,
                          ucap: 'Label ${l.nama}',
                          onTap: () =>
                              ref.read(labelNyalaProvider.notifier).ganti(l),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
