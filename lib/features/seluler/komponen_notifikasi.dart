/// Bagian bersama Ringkasan malam dan Pengaturan: kepala dengan tombol kembali,
/// banner izin ditolak, dan alur menyalakan saklar beserta izinnya.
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
import 'layar_izin_notifikasi.dart';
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

/// Menyalakan saklar. Bila izin belum pernah ditanyakan, tampilkan layar
/// penjelasan lalu dialog sistem. Saklar tetap tersimpan walau izin ditolak,
/// tetapi tidak bila layar penjelasan terbuang sebelum dijawab.
Future<void> nyalakanDenganIzin(
  BuildContext context,
  WidgetRef ref,
  Future<void> Function() nyalakan,
) async {
  final notifikasi = ref.read(notifikasiProvider.notifier);
  final perlu = await notifikasi.perluJelaskanIzin();
  if (perlu == null) return;
  if (perlu) {
    if (!context.mounted) return;
    final izinkan = await Navigator.of(context, rootNavigator: true).push<bool>(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => const LayarIzinNotifikasi(),
      ),
    );
    if (izinkan == null) return;
    if (izinkan) {
      await notifikasi.mintaIzin();
    } else {
      await notifikasi.tundaIzin();
    }
  }
  await nyalakan();
}
