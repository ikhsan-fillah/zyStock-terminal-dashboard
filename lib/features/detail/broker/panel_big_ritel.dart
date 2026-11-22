import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/broker/kategori_broker.dart';
import '../../../core/status/freshness_status.dart';
import '../../../ui/komponen/zy_empty_state.dart';
import '../../../ui/komponen/zy_panel.dart';
import '../../../ui/komponen/zy_tag.dart';
import '../../../ui/komponen/zy_toggle_group.dart';
import '../../../ui/tema/zy_colors.dart';
import '../../../ui/tema/zy_text.dart';
import 'rentang_broker.dart';

/// Panel "Big player vs ritel" (Detail, N5). Pemilih rentang memakai state
/// bersama dengan Broker summary. Isi kategori per rentang masih KOSONG: data
/// broker 7D, 1M, 3M belum ada (K1) dan pemetaan tabel belum dicek (S3), jadi
/// tampil "-". Bar chart tiga batang dan top 5 net adalah N6 (menunggu S3, S4).
class PanelBigRitel extends ConsumerWidget {
  /// Membuat panel.
  const PanelBigRitel({this.kategori, super.key});

  /// Kategori hasil server; null = belum ada (keadaan sekarang).
  final KategoriBroker? kategori;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final rentang = ref.watch(rentangBrokerProvider);
    final k = kategori;
    final ket = keteranganRentang(rentang);
    return ZyPanel(
      judul: 'Big player vs ritel',
      aksi: const ZyTag(ZyTagVarian.kosong, label: 'BELUM ADA DATA'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ZyToggleGroup<RentangBroker>(
            kecil: true,
            value: rentang,
            onChanged: (r) => ref.read(rentangBrokerProvider.notifier).pilih(r),
            items: [
              for (final r in RentangBroker.values) ZyToggleItem(r, r.label),
            ],
          ),
          if (ket != null)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(ket, style: ZyText.catatan),
            ),
          const SizedBox(height: 10),
          _BarisKelompok(
            nama: 'BIG',
            teks: (k?.big ?? KategoriKelompok.kosong).teks,
          ),
          _BarisKelompok(
            nama: 'RITEL',
            teks: (k?.ritel ?? KategoriKelompok.kosong).teks,
          ),
          const SizedBox(height: 10),
          const ZyEmptyState(
            judul: 'Menunggu data broker',
            penjelasan:
                'Rentang 7D, 1M, dan 3M belum ada di database. Kategori dan '
                'bar top 5 diisi setelah datanya ada.',
            status: FreshnessStatus.kosong,
          ),
        ],
      ),
    );
  }
}

class _BarisKelompok extends StatelessWidget {
  const _BarisKelompok({required this.nama, required this.teks});

  final String nama;
  final String teks;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      label: '$nama: $teks',
      excludeSemantics: true,
      child: Container(
        height: 26,
        decoration: const BoxDecoration(
          border: Border(bottom: BorderSide(color: ZyColors.rowLine)),
        ),
        child: Row(
          children: [
            SizedBox(
              width: 56,
              child: Text(
                nama,
                style: ZyText.isiTabel.copyWith(color: ZyColors.dim),
              ),
            ),
            Expanded(child: Text(teks, style: ZyText.isiTabelAngka)),
          ],
        ),
      ),
    );
  }
}
