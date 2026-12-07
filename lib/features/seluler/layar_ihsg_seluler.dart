/// Tab IHSG. Isinya dikerjakan di A4.
library;

import 'package:flutter/widgets.dart';

import 'halaman_tab.dart';

/// Tab IHSG.
class LayarIhsgSeluler extends StatelessWidget {
  /// Membuat tab.
  const LayarIhsgSeluler({super.key});

  @override
  Widget build(BuildContext context) => const HalamanTab(
    judul: 'IHSG',
    bagian: [KartuBelumDikerjakan('Isi tab IHSG dikerjakan di tahap A4.')],
  );
}
