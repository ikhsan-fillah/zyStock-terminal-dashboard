import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/config/versi_build.dart';
import '../../core/status/freshness_status.dart';
import '../../ui/komponen/zy_status_tag.dart';
import '../../ui/komponen/zy_tag.dart';
import '../../ui/tema/zy_colors.dart';
import '../../ui/tema/zy_text.dart';
import '../utama/data_utama.dart';
import 'saham_terpilih.dart';

/// Bar status 26 px: "KESEGARAN DATA" dan lima sumber (Harga, ML, Broker,
/// Berita, Analisa Claude), lalu versi di kanan.
///
/// Isi nyata semua sumber dikerjakan di P14. Sampai itu, hanya Harga yang
/// punya status nyata (dari `v_price_freshness`, sudah dimuat untuk judul
/// harga); keempat lainnya jujur ditulis KOSONG, bukan segar.
class BarStatus extends ConsumerWidget {
  /// Membuat bar status.
  const BarStatus({super.key});

  /// Tinggi bar.
  static const double tinggi = 26;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final kode = ref.watch(sahamTerpilihProvider);
    final segar = ref.watch(kesegaranProvider(kode));
    final Widget harga = segar.when(
      loading: () => const ZyTag(ZyTagVarian.info, label: '… MEMUAT'),
      error: (_, _) => const ZyTag(ZyTagVarian.gagal, label: 'GAGAL DIBACA'),
      data: (baris) => ZyStatusTag(
        baris?.statusPanel ?? FreshnessStatus.kosong,
      ),
    );

    return Container(
      height: tinggi,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: const BoxDecoration(
        color: ZyColors.bg1,
        border: Border(top: BorderSide(color: ZyColors.line)),
      ),
      child: Row(
        children: [
          const Text('KESEGARAN DATA', style: ZyText.panelJudul),
          const SizedBox(width: 12),
          _Sumber(nama: 'Harga', status: harga),
          const _Sumber(nama: 'ML', status: ZyStatusTag(FreshnessStatus.kosong)),
          const _Sumber(nama: 'Broker', status: ZyStatusTag(FreshnessStatus.kosong)),
          const _Sumber(nama: 'Berita', status: ZyStatusTag(FreshnessStatus.kosong)),
          const _Sumber(
            nama: 'Analisa Claude',
            status: ZyStatusTag(FreshnessStatus.kosong),
          ),
          const Spacer(),
          const Text(
            'zyStock v$versiAplikasi · Flutter $versiFlutter',
            style: ZyText.catatan,
          ),
        ],
      ),
    );
  }
}

class _Sumber extends StatelessWidget {
  const _Sumber({required this.nama, required this.status});

  final String nama;
  final Widget status;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 12),
      child: Row(
        children: [
          Text(nama, style: ZyText.isiTabelRapat.copyWith(color: ZyColors.dim)),
          const SizedBox(width: 5),
          status,
        ],
      ),
    );
  }
}
