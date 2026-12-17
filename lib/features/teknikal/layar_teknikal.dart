/// Halaman tab Teknikal (edukasi): bilah sembilan sub tab, lalu isi sub tab
/// aktif. Semua grafik DATA CONTOH dari aset lokal; tidak membaca Supabase.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'bar_sub_tab.dart';
import 'data_teknikal.dart';
import 'halaman_contoh.dart';
import 'halaman_v2.dart';

/// Layar tab Teknikal.
class LayarTeknikal extends ConsumerWidget {
  /// Membuat layar.
  const LayarTeknikal({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sub = ref.watch(subTabTeknikalProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const BarSubTab(),
        Expanded(
          child: sub.v2 == null
              ? TampilanHalamanContoh(sub, key: ValueKey(sub))
              : TampilanHalamanV2(sub, key: ValueKey(sub)),
        ),
      ],
    );
  }
}
