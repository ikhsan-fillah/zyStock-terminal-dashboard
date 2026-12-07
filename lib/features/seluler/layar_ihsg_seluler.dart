/// Tab IHSG (artboard 2): satu kolom digulir. Peta panas dan Pemindai fase 2.
library;

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../bersama/data_status.dart' show waktuSekarangProvider;
import '../../core/idx/kode_saham.dart';
import '../../core/seluler/tab_ihsg.dart';
import '../../core/seluler/waktu_wib.dart';
import '../../data/seluler/lapisan_cache.dart';
import '../../data/seluler/providers_seluler.dart';
import '../../data/seluler/repositori_cache.dart';
import '../../ui/tema_seluler/huruf_seluler.dart';
import '../../ui/tema_seluler/ikon_seluler.dart';
import '../../ui/tema_seluler/komponen_seluler.dart';
import '../../ui/tema_seluler/warna_seluler.dart';
import '../utama/data_utama.dart';
import 'data_ihsg_seluler.dart';
import 'grafik_ihsg.dart';
import 'halaman_tab.dart';
import 'keadaan_notifikasi.dart';
import 'komponen_ihsg.dart';
import 'kontrol_cache.dart';
import 'panel_ihsg.dart';
import 'panel_pasar_ihsg.dart';
import 'panel_teknikal_ihsg.dart';
import 'panel_watchlist_ihsg.dart';
import 'rute_seluler.dart';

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
    final sekarang = ref.watch(waktuSekarangProvider);
    final belumDibaca = ref.watch(
      notifikasiProvider.select((k) => k.belumDibaca),
    );
    void coba() =>
        segarkanSemua(ProviderScope.containerOf(context, listen: false));

    return HalamanTab(
      // Tanggal data, bukan "hari ini" (R21).
      judul: tanggal == null ? 'IHSG' : tanggalBursaPanjang(tanggal),
      keterangan: tanggal == null
          ? null
          : data!.tertinggal > 0
          ? 'Data tertinggal ${data.tertinggal} hari bursa'
          : teksStatusBursa(sekarang),
      aksi: [
        Stack(
          children: [
            TombolBulat(
              ikon: JenisIkon.lonceng,
              label: belumDibaca
                  ? 'Ringkasan malam, ada yang baru'
                  : 'Ringkasan malam',
              onTekan: () => context.go(rutRingkasanSeluler),
            ),
            if (belumDibaca)
              const Positioned(
                top: 10,
                right: 10,
                child: IgnorePointer(child: _Titik()),
              ),
          ],
        ),
        TombolBulat(
          ikon: JenisIkon.gigi,
          label: 'Pengaturan',
          onTekan: () => context.push(rutPengaturanSeluler),
        ),
      ],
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
        // Isi saringan dikerjakan di A5.
        const BagianIhsg(
          judul: 'Saring saham',
          child: KartuKeadaan('Saringan saham belum tersedia.'),
        ),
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

class _Titik extends StatelessWidget {
  const _Titik();

  @override
  Widget build(BuildContext context) => const SizedBox.square(
    dimension: 9,
    child: DecoratedBox(
      decoration: BoxDecoration(
        color: WarnaSeluler.kunyit,
        shape: BoxShape.circle,
      ),
    ),
  );
}
