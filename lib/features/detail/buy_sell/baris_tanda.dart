/// LB3, IN1. Baris "Tanda" di bawah toolbar chart Detail.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../ui/tema/zy_colors.dart';
import '../../../ui/tema/zy_text.dart';
import '../../utama/chart/baris_detail.dart' show ChipChart;
import 'data_buy_sell.dart';

const double tinggiBarisTanda = 33;

const String petunjukTanda =
    'Klik tanda untuk potensi awal, tekan tahan untuk rentang';

class BarisTanda extends ConsumerWidget {
  const BarisTanda({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pilihan = ref.watch(pilihanTandaProvider);
    return Container(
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
                if (pilihan == PilihanTanda.mati)
                  return const SizedBox.shrink();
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
  }
}
