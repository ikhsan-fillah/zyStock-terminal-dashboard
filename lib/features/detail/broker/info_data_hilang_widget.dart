import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/broker/info_data_hilang.dart';
import '../../../core/format/format_angka.dart';
import '../../../core/format/format_tanggal.dart';
import '../../../ui/tema/zy_colors.dart';
import '../../../ui/tema/zy_text.dart';
import 'data_broker.dart';

/// Baris info data hilang di Broker summary: strip 20 hari bursa kecil dan
/// teks singkat. ○ hari bolong, ✕ janggal, kotak bergaris perlu cek.
class InfoDataHilang extends ConsumerWidget {
  /// Membuat baris untuk [kode].
  const InfoDataHilang({required this.kode, super.key});

  /// Kode saham.
  final String kode;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final info = ref.watch(infoDataBrokerProvider(kode));
    return info.when(
      loading: () => const SizedBox.shrink(),
      // Gagal baca: panel utama tetap tampil; baris ini jujur "-".
      error: (_, _) => const Text('Info data hilang: -', style: ZyText.catatan),
      data: (i) {
        final strip = stripTerbaru(i.hari);
        final teks = teksInfoDataHilang(strip, i.streak);
        return Semantics(
          container: true,
          label: 'Info data hilang: $teks',
          excludeSemantics: true,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (strip.isNotEmpty)
                SizedBox(
                  height: 14,
                  child: Row(
                    children: [
                      for (final h in strip)
                        Padding(
                          padding: const EdgeInsets.only(right: 2),
                          child: _Sel(h),
                        ),
                    ],
                  ),
                ),
              const SizedBox(height: 2),
              Text(
                teks == teksKosong ? 'Info data hilang: -' : teks,
                key: const ValueKey('teks-data-hilang'),
                style: ZyText.catatan,
              ),
            ],
          ),
        );
      },
    );
  }
}

class _Sel extends StatelessWidget {
  const _Sel(this.h);

  final HariCakupan h;

  @override
  Widget build(BuildContext context) {
    final k = keadaanSel(h);
    return Tooltip(
      message: '${formatTanggal(h.tanggal)}: ${k.kata}',
      child: SizedBox(
        width: 10,
        child: switch (k) {
          KeadaanSel.ada => const DecoratedBox(
            decoration: BoxDecoration(color: ZyColors.up),
          ),
          KeadaanSel.perluCek => DecoratedBox(
            decoration: BoxDecoration(border: Border.all(color: ZyColors.warn)),
          ),
          KeadaanSel.janggal => const Center(
            child: Text(
              '✕',
              style: TextStyle(fontSize: 10, color: ZyColors.down),
            ),
          ),
          KeadaanSel.bolong => const Center(
            child: Text(
              '○',
              style: TextStyle(fontSize: 10, color: ZyColors.mute),
            ),
          ),
        },
      ),
    );
  }
}
