/// Tab IHSG. A2 menampilkan ringkasan IHSG; isi lengkapnya dikerjakan di A4.
library;

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/config/app_config.dart';
import '../../core/idx/kode_saham.dart';
import '../../core/seluler/waktu_wib.dart';
import '../../data/repositories/providers.dart';
import '../../data/seluler/lapisan_cache.dart';
import '../../data/seluler/providers_seluler.dart';
import '../../data/seluler/repositori_cache.dart';
import '../../ui/tema_seluler/ikon_seluler.dart';
import '../../ui/tema_seluler/komponen_seluler.dart';
import '../utama/data_utama.dart';
import 'data_ihsg_seluler.dart';
import 'halaman_tab.dart';
import 'keluar_akun.dart';
import 'kontrol_cache.dart';
import 'panel_ihsg.dart';

/// Tab IHSG.
class LayarIhsgSeluler extends ConsumerWidget {
  /// Membuat tab.
  const LayarIhsgSeluler({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ringkasan = ref.watch(ringkasanIhsgProvider);
    // Diawasi supaya "diperbarui" ikut berubah saat keadaan cache berubah.
    ref.watch(keadaanCacheProvider);
    final sajian = ref
        .watch(lapisanCacheProvider)
        ?.sajian(KunciCache.bar(kodeIhsgYahoo, jumlahBarUtama));
    final data = ringkasan.value;
    final tanggal = data?.tanggal;
    final live = ref.watch(appConfigProvider).mode == ModeData.live;
    void coba() =>
        segarkanSemua(ProviderScope.containerOf(context, listen: false));

    return HalamanTab(
      // Tanggal data, bukan "hari ini" (R21).
      judul: tanggal == null ? 'IHSG' : tanggalBursaPanjang(tanggal),
      keterangan: tanggal == null
          ? null
          : data!.tertinggal > 0
          ? 'Data tertinggal ${data.tertinggal} hari bursa'
          : 'Data hari bursa terakhir',
      aksi: [
        // Sementara di sini; pindah ke Pengaturan di A3.
        if (live)
          TombolBulat(
            ikon: JenisIkon.keluar,
            label: 'Keluar',
            onTekan: () => keluarAkun(context),
          ),
      ],
      bagian: [
        switch (ringkasan) {
          AsyncValue(:final value?) => KartuIhsg(
            value,
            diperbarui: sajian?.diambilPada,
          ),
          AsyncValue(:final error?) => KartuGagalMuat(
            offline: jenisGagal(error) == JenisGagal.offline,
            onCoba: coba,
          ),
          _ => const KartuMemuat(),
        },
        const KartuBelumDikerjakan(
          'Bagian lain tab IHSG dikerjakan di tahap A4.',
        ),
      ],
    );
  }
}
