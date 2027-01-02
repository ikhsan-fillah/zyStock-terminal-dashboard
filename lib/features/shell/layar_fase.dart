import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/idx/kode_saham.dart';
import '../../ui/komponen/zy_empty_state.dart';
import '../../ui/komponen/zy_panel.dart';
import '../../ui/komponen/zy_tag.dart';
import '../../bersama/saham_terpilih.dart';

/// Halaman yang dikerjakan di tahap berikutnya (Detail saham, Analisa swing,
/// Berita). Menampilkan saham terpilih dan status kosong dengan tag FASE
/// BERIKUTNYA (hanya selama pengembangan).
class LayarFase extends ConsumerWidget {
  /// Membuat halaman tahap berikutnya.
  const LayarFase({
    required this.judul,
    required this.tahap,
    required this.keterangan,
    super.key,
  });

  /// Nama halaman, mis. "Detail saham".
  final String judul;

  /// Tahap pembangunan, mis. "P8".
  final String tahap;

  /// Isi halaman yang akan datang.
  final String keterangan;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final kode = labelKode(ref.watch(sahamTerpilihProvider));
    return Padding(
      padding: const EdgeInsets.all(12),
      child: ZyPanel(
        judul: '$judul · $kode',
        child: ZyEmptyState(
          judul: '$judul belum dibuat',
          penjelasan: '$keterangan Dikerjakan di $tahap. Saham terpilih: $kode.',
          tag: const ZyTag(ZyTagVarian.faseBerikutnya),
        ),
      ),
    );
  }
}
