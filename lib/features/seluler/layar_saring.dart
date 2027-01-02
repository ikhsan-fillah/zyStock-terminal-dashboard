/// Saring saham layar lengkap (artboard 18). Chip Akum dan Dist membuka
/// kategori per saham B dengan kolom 7D, 1M, 3M; chip lain membuka daftar
/// lengkapnya. Filter sektor disembunyikan sampai tabel sektor terisi (K19).
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/config/app_config.dart';
import '../../core/pemindai/daftar_jenuh.dart';
import '../../core/seluler/saring.dart';
import '../../core/status/freshness_status.dart';
import '../../core/status/sumber_status.dart' show tanggalSingkat;
import '../../data/repositories/providers.dart';
import '../../ui/tema_seluler/bentuk_seluler.dart';
import '../../ui/tema_seluler/huruf_seluler.dart';
import '../../ui/tema_seluler/ikon_seluler.dart';
import '../../ui/tema_seluler/komponen_seluler.dart';
import '../../ui/tema_seluler/warna_seluler.dart';
import '../ihsg/data_pasar.dart' show ringkasanBrokerBProvider, statusBrokerB;
import '../orbit/orbit_state.dart' show orbitSnapshotProvider, statusOrbit;
import '../utama/data_utama.dart' show tanggalAcuanProvider;
import '../watchlist/data_universe.dart' show universeMentahProvider;
import 'data_saring.dart';
import 'komponen_ihsg.dart';
import 'kontrol_cache.dart';
import 'panel_jenuh_saring.dart';
import 'panel_kategori_saring.dart';
import 'panel_saring_daftar.dart';
import 'panel_saring_ihsg.dart';
import 'rute_seluler.dart';
import '../../core/seluler/istilah.dart';
import 'lembar_istilah.dart';

/// Layar lengkap.
class LayarSaring extends ConsumerWidget {
  /// Membuat layar.
  const LayarSaring({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pilihan = ref.watch(pilihanSaringProvider);
    final orbit = ref.watch(orbitSnapshotProvider);
    final d = orbit.value;
    final acuan = ref.watch(tanggalAcuanProvider);
    final contoh = ref.watch(appConfigProvider).mode == ModeData.sample;
    final media = MediaQuery.of(context);

    // HJ9 dan HJ10.
    final jenuhAktif = ref.watch(saringJenuhProvider);
    final keadaanJenuh = ref.watch(keadaanJenuhHpProvider);

    final String keterangan;
    final List<Widget> isi;
    FreshnessStatus? statusLabel;
    if (jenuhAktif) {
      final t = keadaanJenuh.tanggal;
      keterangan = t == null
          ? 'Jenuh bawah'
          : 'Jenuh bawah, data ${tanggalSingkat(t)}';
      isi = const [IsiDaftarJenuh()];
    } else if (pilihan.broker) {
      final saham = ref.watch(sahamBProvider);
      final ringkasan = ref.watch(ringkasanBrokerBProvider).value;
      final broker = ringkasan == null ? null : statusBrokerB(ringkasan, acuan);
      final tanggal = broker?.tanggalData;
      keterangan =
          'Saham B, data broker '
          '${tanggal == null ? '-' : tanggalSingkat(tanggal)}';
      isi = [
        switch (saham) {
          AsyncValue(:final value?) => IsiKategori(
            value,
            sisi: ref.watch(sisiBrokerProvider),
            utama: pilihan,
            basi: broker?.status == FreshnessStatus.basi,
            onSisi: ref.read(sisiBrokerProvider.notifier).pilih,
            onBuka: (kode) => bukaDetail(context, ref, kode),
          ),
          AsyncValue(hasError: true, isLoading: false) => KartuKeadaan(
            'Daftar saham B gagal dimuat.',
            onCoba: () => ref.invalidate(universeMentahProvider),
          ),
          _ => const KartuTunggu(),
        },
      ];
    } else if (d == null) {
      keterangan = '-';
      isi = [
        orbit.hasError && !orbit.isLoading
            ? KartuKeadaan(
                'Saringan saham gagal dimuat.',
                onCoba: () => ref.invalidate(orbitSnapshotProvider),
              )
            : const KartuTunggu(),
      ];
    } else {
      final status = statusOrbit(d, acuan);
      final tanggal = d.tanggalAcuan;
      keterangan = tanggal == null
          ? '-'
          : 'Label dari penutupan ${tanggalSingkat(tanggal)}';
      statusLabel = status;
      isi = [
        if (status == FreshnessStatus.dimatikan)
          const KartuKeadaan('Sumber data ini sedang dimatikan.')
        else if (status == FreshnessStatus.kosong)
          const KartuKeadaan('Angka harian saham belum tersedia.')
        else
          // MR1, MR2.
          IsiSaringSinyal(
            d,
            pilihan: pilihan,
            redup: status == FreshnessStatus.basi,
          ),
        Text(
          catatanSaring,
          textAlign: TextAlign.center,
          style: HurufSeluler.isi(13, warna: WarnaSeluler.teks3),
        ),
      ];
    }

    final bagian = <Widget>[
      _Kepala(
        keterangan,
        status: jenuhAktif
            ? (keadaanJenuh.memuat ? null : keadaanJenuh.status)
            : statusLabel,
      ),
      if (contoh)
        const Align(
          alignment: Alignment.centerLeft,
          child: TagSeluler('Data contoh'),
        ),
      BarisChipSaring(
        jumlah: d == null || d.terisiPada(0).isEmpty ? null : hitungSaring(d),
        pilihan: pilihan,
        onPilih: (p) {
          ref.read(saringJenuhProvider.notifier).atur(false);
          ref.read(pilihanSaringProvider.notifier).pilih(p);
        },
        jenuhAktif: jenuhAktif,
        jumlahJenuh: keadaanJenuh.ringkas?.jumlah,
        onJenuh: () => ref.read(saringJenuhProvider.notifier).atur(true),
      ),
      ...isi,
      if (!jenuhAktif) const BarisIstilah([Istilah.akumDist, Istilah.sahamB]),
    ];

    return SafeArea(
      bottom: false,
      child: RefreshIndicator(
        color: WarnaSeluler.dasar,
        backgroundColor: WarnaSeluler.lavender,
        onRefresh: () =>
            segarkanSemua(ProviderScope.containerOf(context, listen: false)),
        child: ListView.separated(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.fromLTRB(
            BentukSeluler.tepi,
            4,
            BentukSeluler.tepi,
            media.padding.bottom + BentukSeluler.tepi,
          ),
          itemCount: bagian.length,
          separatorBuilder: (_, _) => const SizedBox(height: 20),
          itemBuilder: (_, i) => bagian[i],
        ),
      ),
    );
  }
}

class _Kepala extends StatelessWidget {
  const _Kepala(this.keterangan, {this.status});

  final String keterangan;
  final FreshnessStatus? status;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      TombolBulat(
        ikon: JenisIkon.kembali,
        label: 'Kembali',
        onTekan: () =>
            context.canPop() ? context.pop() : context.go(rutIhsgSeluler),
      ),
      const SizedBox(width: 8),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Semantics(
              header: true,
              child: Text(
                'Saring saham',
                style: HurufSeluler.isi(17, berat: FontWeight.w800),
              ),
            ),
            Text(
              keterangan,
              style: HurufSeluler.isi(
                13,
                berat: FontWeight.w600,
                warna: WarnaSeluler.teks3,
              ),
            ),
          ],
        ),
      ),
      if (status case final s?) TagStatus(s),
    ],
  );
}
