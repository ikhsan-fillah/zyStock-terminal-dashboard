/// JB15. Tag kondisi jenuh bawah di samping harga (hanya Detail).
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/pemindai/jenuh_bawah.dart';
import '../../../ui/komponen/penanda_jenuh.dart';
import '../../../ui/komponen/zy_focusable.dart';
import '../../../ui/tema/zy_text.dart';
import '../tab_detail.dart';
import 'data_jenuh_bawah.dart';

/// Tag untuk [kode], atau null bila tidak ada kondisi (JB15). Dipakai sebagai
/// `PanelChart.tagHarga`.
Widget? tagJenuhHarga(WidgetRef ref, String kode) {
  final k = ref.watch(hasilJenuhBawahProvider(kode)).value?.terakhir?.kondisi;
  return k == null ? null : TombolTagJenuh(k);
}

/// Tag berkata 22 px; klik membuka tab Jenuh bawah.
class TombolTagJenuh extends ConsumerWidget {
  /// Membuat tag [kondisi].
  const TombolTagJenuh(this.kondisi, {super.key});

  /// Kondisi.
  final KondisiJenuh kondisi;

  @override
  Widget build(BuildContext context, WidgetRef ref) => Tooltip(
    message: 'Buka tab Jenuh bawah',
    child: ZyFocusable(
      semanticLabel: '${kondisi.kata}. Buka tab Jenuh bawah',
      radius: 3,
      onTap: () {
        ref.read(tabDetailProvider.notifier).pilih(TabDetail.jenuhBawah);
        // Tab ada di bawah chart, sering di luar layar.
        ref.read(mintaTampilTabProvider.notifier).minta();
      },
      builder: (context, _, _) => Container(
        height: 22,
        padding: const EdgeInsets.symmetric(horizontal: 9),
        decoration: BoxDecoration(
          color: kondisi.latar,
          borderRadius: BorderRadius.circular(3),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              '${kondisi.simbol} ${kondisi.kata}',
              maxLines: 1,
              softWrap: false,
              style: ZyText.tag.copyWith(fontSize: 11.5, color: kondisi.warna),
            ),
          ],
        ),
      ),
    ),
  );
}
