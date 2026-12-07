/// Tab Analisa. Isinya dikerjakan di A9.
library;

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'halaman_tab.dart';
import 'teks_saham_terpilih.dart';

/// Tab Analisa.
class LayarAnalisaSeluler extends ConsumerWidget {
  /// Membuat tab.
  const LayarAnalisaSeluler({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => HalamanTab(
    judul: 'Analisa',
    keterangan: teksSahamTerpilih(ref),
    bagian: const [
      KartuBelumDikerjakan('Isi tab Analisa dikerjakan di tahap A9.'),
    ],
  );
}
