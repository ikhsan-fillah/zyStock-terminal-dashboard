import 'package:flutter/widgets.dart';

import '../../data/models/news_item.dart';
import '../../ui/komponen/zy_tag.dart';

/// Teks label sentimen (tanpa glif), untuk filter dan keterangan.
String namaSentimen(SentimenLabel label) => switch (label) {
  SentimenLabel.positif => 'Positif',
  SentimenLabel.negatif => 'Negatif',
  SentimenLabel.netral => 'Netral',
  SentimenLabel.belumDinilai => 'Belum dinilai',
};

/// Glif bentuk label sentimen: ▲ positif, ▼ negatif, ◆ netral, ? belum dinilai.
String glifSentimen(SentimenLabel label) => switch (label) {
  SentimenLabel.positif => '▲',
  SentimenLabel.negatif => '▼',
  SentimenLabel.netral => '◆',
  SentimenLabel.belumDinilai => '?',
};

/// Penanda sentimen berita. Makna selalu ada di glif dan kata, bukan hanya
/// warna (aturan f). "? belum dinilai" memakai garis putus-putus tanpa isi
/// warna supaya tidak terbaca sebagai netral (◆, kotak berisi abu); berita
/// gagal dinilai tetap tampil dengan tag ini.
class TandaSentimen extends StatelessWidget {
  /// Membuat penanda untuk [label].
  const TandaSentimen(this.label, {super.key});

  /// Label sentimen.
  final SentimenLabel label;

  @override
  Widget build(BuildContext context) => switch (label) {
    SentimenLabel.positif => const ZyTag(
      ZyTagVarian.segar,
      ikon: '▲',
      label: 'positif',
    ),
    SentimenLabel.negatif => const ZyTag(
      ZyTagVarian.basi,
      ikon: '▼',
      label: 'negatif',
    ),
    SentimenLabel.netral => const ZyTag(
      ZyTagVarian.info,
      ikon: '◆',
      label: 'netral',
    ),
    SentimenLabel.belumDinilai => const ZyTag(
      ZyTagVarian.belumDinilai,
      label: '? belum dinilai',
    ),
  };
}
