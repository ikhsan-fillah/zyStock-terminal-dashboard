/// Segmen Jurnal tab Analisa (artboard 5). Datanya `jurnalProvider`, sama
/// dengan desktop; hanya membaca, tanpa ekspor.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/config/app_config.dart';
import '../../core/status/freshness_status.dart';
import '../../core/swing/jurnal/ringkasan_jurnal.dart';
import '../../core/swing/jurnal/teks_jurnal.dart';
import '../../data/repositories/providers.dart';
import '../../ui/tema_seluler/huruf_seluler.dart';
import '../../ui/tema_seluler/komponen_seluler.dart';
import '../../ui/tema_seluler/warna_seluler.dart';
import '../swing/jurnal/data_jurnal.dart';
import 'aksi_kepala.dart';
import 'donat_jurnal_hp.dart';
import 'grafik_jurnal_hp.dart';
import 'halaman_tab.dart';
import 'kelompok_jurnal_hp.dart';
import 'komponen_analisa_hp.dart';
import 'komponen_ihsg.dart';
import 'kontrol_cache.dart';
import 'ringkasan_jurnal_hp.dart';
import 'riwayat_jurnal_hp.dart';

/// Isi segmen Jurnal.
class LayarJurnalHp extends ConsumerWidget {
  /// Membuat layar.
  const LayarJurnalHp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final jurnal = ref.watch(jurnalProvider);
    final data = jurnal.value;

    final List<Widget> isi;
    if (ref.watch(jurnalDimatikanProvider)) {
      isi = const [
        KartuKeadaan(
          'Jurnal sedang dimatikan, jadi angkanya tidak dihitung.',
          judul: 'Jurnal dimatikan',
        ),
        Align(
          alignment: Alignment.centerLeft,
          child: TagStatus(FreshnessStatus.dimatikan),
        ),
      ];
    } else if (jurnal.hasError) {
      // Galat baca BUKAN "tidak ada data".
      isi = [
        KartuKeadaan(
          'Analisa atau status swing tidak bisa dibaca saat ini. Ini bukan '
          'berarti datanya tidak ada.',
          judul: 'Jurnal gagal dibaca',
          onCoba: () =>
              segarkanSemua(ProviderScope.containerOf(context, listen: false)),
        ),
      ];
    } else if (data == null) {
      isi = const [KartuTunggu(tinggi: 320)];
    } else {
      isi = _isiData(data);
    }

    return HalamanTab(
      kunciGulir: const PageStorageKey('gulir-jurnal'),
      judul: 'Jurnal',
      kepalaKhusus: const _Kepala(),
      bagian: [const SegmenAnalisaHp(), ...isi],
    );
  }

  List<Widget> _isiData(DataJurnal data) {
    final r = RingkasanJurnal.dari(data.baris);
    final kosong = data.status == FreshnessStatus.kosong;
    return [
      if (kosong) ...const [
        KartuKeadaan(
          'Angka jurnal muncul setelah ada analisa yang tercatat.',
          judul: 'Belum ada analisa swing',
        ),
        Align(
          alignment: Alignment.centerLeft,
          child: TagStatus(FreshnessStatus.kosong),
        ),
      ],
      PetakWinRate(r),
      ...bannerJurnalHp(data, r),
      // DN1 (USULAN): sesudah win rate, sebelum kurva ekuitas.
      if (!kosong) DonatJurnalHp(r),
      KurvaEkuitasHp(data: data, ringkasan: r),
      DistribusiRHp(data: data),
      PerArahHp(data: data),
      PerKeyakinanHp(data: data),
      BerjalanJurnalHp(data: data, ringkasan: r),
      RiwayatJurnalHp(data: data, ringkasan: r),
      Text(
        data.contoh
            ? '$pesanContohJurnal Ketuk baris membuka analisa aplikasi, bukan '
                  'baris contoh ini. Ekspor CSV hanya ada di laptop.'
            : 'Ekspor CSV hanya ada di laptop.',
        textAlign: TextAlign.center,
        style: HurufSeluler.isi(13, warna: WarnaSeluler.teks3),
      ),
    ];
  }
}

/// Judul segmen dan tombol kepala.
class _Kepala extends ConsumerWidget {
  const _Kepala();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final contoh = ref.watch(appConfigProvider).mode == ModeData.sample;
    final teks = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Swing, semua analisa',
          style: HurufSeluler.isi(
            15,
            berat: FontWeight.w600,
            warna: WarnaSeluler.teks2,
          ),
        ),
        Semantics(
          header: true,
          child: Text('Jurnal', style: HurufSeluler.judul(44)),
        ),
      ],
    );
    const tombol = Wrap(
      spacing: 8,
      children: [TombolRingkasan(), TombolPengaturan()],
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (teksBesar(context)) ...[
          teks,
          const SizedBox(height: 8),
          tombol,
        ] else
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: teks),
              const SizedBox(width: 8),
              tombol,
            ],
          ),
        if (contoh)
          const Padding(
            padding: EdgeInsets.only(top: 8),
            child: TagSeluler('Data contoh'),
          ),
      ],
    );
  }
}
