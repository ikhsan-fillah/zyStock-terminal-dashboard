/// Tab IHSG (artboard 2): satu kolom digulir. Urutan dan pilihan tampil kartu
/// mengikuti `susunanIhsgProvider` (UX5); kartu yang disembunyikan tidak
/// dibangun di layar. Data untuk ringkasan malam dibaca langsung dari
/// repositori oleh pemeriksa malam, bukan dari kartu ini.
library;

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../bersama/data_status.dart' show waktuSekarangProvider;
import '../../core/idx/kode_saham.dart';
import '../../core/seluler/susunan_ihsg.dart';
import '../../core/seluler/tab_ihsg.dart';
import '../../core/seluler/waktu_wib.dart';
import '../../data/seluler/lapisan_cache.dart';
import '../../data/seluler/providers_seluler.dart';
import '../../data/seluler/repositori_cache.dart';
import '../../ui/tema_seluler/huruf_seluler.dart';
import '../../ui/tema_seluler/warna_seluler.dart';
import 'aksi_kepala.dart';
import 'data_daftar_saham.dart';
import 'panel_pasar_siang.dart';
import 'panel_petak_sinyal.dart';
import 'data_ihsg_seluler.dart';
import 'grafik_ihsg.dart';
import 'halaman_tab.dart';
import 'gulir_tab.dart';
import 'kontrol_cache.dart';
import 'panel_ihsg.dart';
import 'panel_pasar_ihsg.dart';
import 'panel_peta_panas_ihsg.dart';
import 'panel_saring_ihsg.dart';
import 'panel_rekap_ihsg.dart';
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
    final jam = ref.watch(jamSiangProvider);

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
        ...susunKartuTabIhsg(
          ref.watch(susunanIhsgProvider),
          // MI1, MI3. Siang: IHSG hari ini dan Pasar dalam satu kartu.
          hero: jam != null
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    KepalaIhsgSiang(jam),
                    const SizedBox(height: 20),
                    const KartuPasar(),
                  ],
                )
              : _heroMalam(
                  ref,
                  ringkasan,
                  sajian?.diambilPada,
                  coba,
                ),
        ),
        Text(
          jam != null
              ? 'Harga Yahoo, telat sekitar 10 menit. Label, MA, dan broker '
                    'tetap dari penutupan malam.'
              : 'Tarik ke bawah untuk menyegarkan.',
          textAlign: TextAlign.center,
          style: HurufSeluler.isi(13, warna: WarnaSeluler.teks3),
        ),
      ],
    );
  }
}

/// Kartu IHSG malam; saat harga hari ini belum ada ditambah pesan dan Pasar
/// dari penutupan (artboard 02d, MU4).
Widget _heroMalam(
  WidgetRef ref,
  AsyncValue<RingkasanIhsg> ringkasan,
  DateTime? diperbarui,
  VoidCallback coba,
) {
  final kartu = switch (ringkasan) {
    AsyncValue(:final value?) => KartuIhsg(
      value,
      diperbarui: diperbarui,
      grafik: (lavender) => GrafikIhsg(diAtasLavender: lavender),
    ),
    AsyncValue(:final error?) => KartuGagalMuat(
      offline: jenisGagal(error) == JenisGagal.offline,
      onCoba: coba,
    ),
    _ => const KartuMemuat(),
  };
  if (!ref.watch(tanpaHargaHariIniProvider)) return kartu;
  return Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      kartu,
      const SizedBox(height: 14),
      const PesanSiang(
        'Harga hari ini belum ada. Harga pertama masuk sekitar 09.10 WIB.',
      ),
      const SizedBox(height: 20),
      const KartuPasar(),
    ],
  );
}

/// Widget tiap kartu yang tampil, menurut urutan [susunan]. Analisa swing dan
/// ML yang bersebelahan digabung dua kolom seperti susunan awal.
List<Widget> susunKartuTabIhsg(SusunanIhsg susunan, {required Widget hero}) {
  final tampil = susunan.tampil;
  final hasil = <Widget>[];
  for (var i = 0; i < tampil.length; i++) {
    final k = tampil[i];
    switch (k) {
      case KartuTabIhsg.ihsg:
        hasil.add(hero);
      case KartuTabIhsg.petakSinyal:
        hasil.add(const BagianPetakSinyal());
      case KartuTabIhsg.watchlist:
        hasil.add(const BagianWatchlist());
      case KartuTabIhsg.petaPanas:
        hasil.add(const BagianPetaPanas());
      case KartuTabIhsg.saring:
        hasil.add(const BagianSaring());
      case KartuTabIhsg.teknikal:
        hasil.add(const BagianTeknikalIhsg());
      case KartuTabIhsg.rekapIhsg:
        hasil.add(const BagianRekapIhsg());
      case KartuTabIhsg.kalenderBursa:
        hasil.add(const BagianKalenderBursa());
      case KartuTabIhsg.statusData:
        hasil.add(const BagianStatusData());
      case KartuTabIhsg.swing:
        final berpasangan =
            i + 1 < tampil.length && tampil[i + 1] == KartuTabIhsg.ml;
        hasil.add(BagianSwingMl(ml: berpasangan));
        if (berpasangan) i++;
      case KartuTabIhsg.ml:
        hasil.add(const BagianSwingMl(swing: false));
      case KartuTabIhsg.pasarGlobal:
        hasil.add(const BagianPasarGlobal());
      case KartuTabIhsg.berita:
        hasil.add(const BagianBeritaPasar());
    }
  }
  return hasil;
}
