/// Bagian bersama Ringkasan malam dan Pengaturan: kepala dengan tombol kembali,
/// banner izin ditolak, dan penjelasan sebelum dialog izin (artboard 15).
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../ui/tema_seluler/bentuk_seluler.dart';
import '../../ui/tema_seluler/huruf_seluler.dart';
import '../../ui/tema_seluler/ikon_seluler.dart';
import '../../ui/tema_seluler/komponen_seluler.dart';
import '../../ui/tema_seluler/warna_seluler.dart';
import 'keadaan_notifikasi.dart';
import 'rute_seluler.dart';

/// Tombol kembali, judul, dan aksi.
class KepalaLayar extends StatelessWidget {
  /// Membuat kepala.
  const KepalaLayar(this.judul, {this.keterangan, this.aksi, super.key});

  /// Judul layar.
  final String judul;

  /// Satu baris keterangan di bawah judul, atau null.
  final String? keterangan;

  /// Tombol di kanan.
  final Widget? aksi;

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
                judul,
                style: HurufSeluler.isi(17, berat: FontWeight.w700),
              ),
            ),
            if (keterangan != null)
              Text(
                keterangan!,
                style: HurufSeluler.isi(
                  13,
                  berat: FontWeight.w600,
                  warna: WarnaSeluler.teks3,
                ),
              ),
          ],
        ),
      ),
      ?aksi,
    ],
  );
}

/// "Notifikasi mati": ringkasan tetap dihitung, hanya tidak dikirim.
class BannerIzinMati extends ConsumerWidget {
  /// Membuat banner.
  const BannerIzinMati({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => KartuSeluler(
    warna: WarnaSeluler.kunyit,
    isi: const EdgeInsets.all(18),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Notifikasi mati',
          style: HurufSeluler.isi(
            15,
            berat: FontWeight.w700,
            warna: WarnaSeluler.dasar,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Ringkasan malam tetap dihitung dan bisa dibuka dari ikon lonceng, '
          'tapi tidak dikirim ke laci notifikasi.',
          style: HurufSeluler.isi(15, warna: WarnaSeluler.dasar),
        ),
        const SizedBox(height: 12),
        TombolPil(
          label: 'Buka pengaturan Android',
          latar: WarnaSeluler.dasar,
          teks: WarnaSeluler.kunyit,
          tinggi: BentukSeluler.sentuhMinimum,
          lebarPenuh: true,
          onTekan: () =>
              ref.read(notifikasiProvider.notifier).bukaPengaturanIzin(),
        ),
      ],
    ),
  );
}

/// Menyalakan saklar. Bila izin belum pernah ditanyakan, jelaskan dulu lalu
/// tampilkan dialog sistem. Saklar tetap tersimpan walau izin ditolak.
Future<void> nyalakanDenganIzin(
  BuildContext context,
  WidgetRef ref,
  Future<void> Function() nyalakan,
) async {
  final notifikasi = ref.read(notifikasiProvider.notifier);
  if (notifikasi.perluJelaskanIzin) {
    final izinkan = await showDialog<bool>(
      context: context,
      builder: (_) => const _PenjelasanIzin(),
    );
    if (izinkan == true) {
      await notifikasi.mintaIzin();
    } else {
      await notifikasi.tundaIzin();
    }
  }
  await nyalakan();
}

class _PenjelasanIzin extends StatelessWidget {
  const _PenjelasanIzin();

  @override
  Widget build(BuildContext context) => Dialog(
    backgroundColor: WarnaSeluler.lavender,
    insetPadding: const EdgeInsets.all(BentukSeluler.tepi),
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(BentukSeluler.radiusHero),
    ),
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const CircleAvatar(
            radius: 24,
            backgroundColor: WarnaSeluler.dasar,
            child: IkonSeluler(JenisIkon.lonceng, warna: WarnaSeluler.lavender),
          ),
          const SizedBox(height: 16),
          Text(
            'Ringkasan tiap malam bursa',
            style: HurufSeluler.judul(28, warna: WarnaSeluler.dasar),
          ),
          const SizedBox(height: 12),
          Text(
            'Sekitar 22.00 WIB, satu notifikasi: status level swing yang '
            'berubah, saham yang mendekati level, dan kesegaran data. Tidak '
            'ada notifikasi per kejadian.',
            style: HurufSeluler.isi(15, warna: WarnaSeluler.dasar),
          ),
          const SizedBox(height: 16),
          TombolPil(
            label: 'Izinkan notifikasi',
            latar: WarnaSeluler.dasar,
            teks: WarnaSeluler.lavender,
            lebarPenuh: true,
            onTekan: () => Navigator.of(context).pop(true),
          ),
          const SizedBox(height: 8),
          TombolPil(
            label: 'Nanti saja',
            latar: WarnaSeluler.lavender,
            teks: WarnaSeluler.dasar,
            lebarPenuh: true,
            onTekan: () => Navigator.of(context).pop(false),
          ),
        ],
      ),
    ),
  );
}
