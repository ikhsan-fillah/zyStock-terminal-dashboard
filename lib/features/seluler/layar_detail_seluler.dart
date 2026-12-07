/// Tab Detail saham terpilih. Isinya dikerjakan di A6.
library;

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'halaman_tab.dart';
import 'teks_saham_terpilih.dart';

/// Tab Detail.
class LayarDetailSeluler extends ConsumerWidget {
  /// Membuat tab.
  const LayarDetailSeluler({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => HalamanTab(
    judul: 'Detail',
    keterangan: teksSahamTerpilih(ref),
    bagian: const [
      KartuBelumDikerjakan('Isi tab Detail dikerjakan di tahap A6.'),
    ],
  );
}
