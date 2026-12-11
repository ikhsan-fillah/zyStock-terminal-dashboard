/// Tab IHSG (artboard 2): satu kolom digulir. Peta panas dan Pemindai fase 2.
library;

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../bersama/data_status.dart' show waktuSekarangProvider;
import '../../core/idx/kode_saham.dart';
import '../../core/seluler/tab_ihsg.dart';
import '../../core/seluler/waktu_wib.dart';
import '../../data/seluler/lapisan_cache.dart';
import '../../data/seluler/providers_seluler.dart';
import '../../data/seluler/repositori_cache.dart';
import '../../ui/tema_seluler/huruf_seluler.dart';
import '../../ui/tema_seluler/warna_seluler.dart';
import 'aksi_kepala.dart';
import 'data_ihsg_seluler.dart';
import 'grafik_ihsg.dart';
import 'halaman_tab.dart';
import 'gulir_tab.dart';
import 'kontrol_cache.dart';
import 'panel_ihsg.dart';
import 'panel_pasar_ihsg.dart';
import 'panel_peta_panas_ihsg.dart';
import 'panel_saring_ihsg.dart';
import 'panel_teknikal_ihsg.dart';
import 'panel_watchlist_ihsg.dart';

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
        ?.sajian(KunciCache.bar(kodeIhsgYahoo));
    final data = ringkasan.value;
    final tanggal = data?.tanggal;
    final sekarang = ref.watch(waktuSekarangProvider);
    void coba() =>
        segarkanSemua(ProviderScope.containerOf(context, listen: false));

    return HalamanTab(
      pengendali: ref.watch(pengendaliGulirTabProvider(tabIhsg)),
      // Tanggal data, bukan "hari ini" (R21).
      judul: tanggal == null ? 'IHSG' : tanggalBursaPanjang(tanggal),
      keterangan: tanggal == null
          ? null
          : keteranganKepalaIhsg(
              sekarang: sekarang,
              tanggalData: tanggal,
              tertinggal: data!.tertinggal,
            ),
      aksi: const [TombolRingkasan(), TombolPengaturan()],
      bagian: [
        switch (ringkasan) {
          AsyncValue(:final value?) => KartuIhsg(
            value,
            diperbarui: sajian?.diambilPada,
            grafik: (lavender) => GrafikIhsg(diAtasLavender: lavender),
          ),
          AsyncValue(:final error?) => KartuGagalMuat(
            offline: jenisGagal(error) == JenisGagal.offline,
            onCoba: coba,
          ),
          _ => const KartuMemuat(),
        },
        const BagianWatchlist(),
        const BagianPetaPanas(),
        const BagianSaring(),
        const BagianTeknikalIhsg(),
        const BagianStatusData(),
        const BagianSwingMl(),
        const BagianPasarGlobal(),
        const BagianBeritaPasar(),
        Text(
          'Tarik ke bawah untuk menyegarkan.',
          textAlign: TextAlign.center,
          style: HurufSeluler.isi(13, warna: WarnaSeluler.teks3),
        ),
      ],
    );
  }
}
