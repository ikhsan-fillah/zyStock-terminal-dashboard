/// Keluar akun: konfirmasi, hapus cache JSON, lalu akhiri sesi lokal.
///
/// `keluar()` memakai `SignOutScope.local`. Mencabut sesi dari jauh bila HP
/// hilang: PERLU DICEK.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../bersama/auth_provider.dart';
import '../../data/seluler/providers_seluler.dart';
import '../../ui/tema_seluler/bentuk_seluler.dart';
import '../../ui/tema_seluler/huruf_seluler.dart';
import '../../ui/tema_seluler/komponen_seluler.dart';
import '../../ui/tema_seluler/warna_seluler.dart';

/// Menanyakan konfirmasi lalu keluar.
Future<void> keluarAkun(BuildContext context) async {
  final yakin = await showDialog<bool>(
    context: context,
    builder: (_) => const _Konfirmasi(),
  );
  if (yakin != true || !context.mounted) return;
  // Diambil sebelum menunggu: layar ini hilang begitu sesi berakhir.
  final wadah = ProviderScope.containerOf(context, listen: false);
  final pesan = ScaffoldMessenger.of(context);
  var cacheBersih = true;
  // Penanda dinaikkan SEBELUM cache dihapus (lihat `PenandaKeluar`).
  wadah.read(berkasSelulerProvider)?.penanda.naikkan();
  for (final bereskan in [
    () async => wadah.read(penjadwalLatarProvider)?.batalkan(),
    () async => wadah.read(pengirimNotifikasiProvider)?.hapusSemua(),
    () async => wadah.read(pengaturanSelulerProvider)?.lupakanRingkasan(),
    // Riwayat Cari milik pengguna ini, bukan pengguna berikutnya (UX1c).
    () async => wadah.read(riwayatCariProvider.notifier).hapusSemua(),
  ]) {
    try {
      await bereskan().timeout(const Duration(seconds: 3));
    } on Object {
      // Keluar akun tidak boleh tertahan oleh ini.
    }
  }
  try {
    final lapisan = wadah.read(lapisanCacheProvider);
    if (lapisan != null) {
      lapisan.hapus();
    } else {
      wadah.read(cacheJsonProvider)?.hapusSemua();
    }
  } on Object {
    // Sesi tetap diakhiri; pengguna diberi tahu cache belum bersih.
    cacheBersih = false;
  }
  // Data di memori dibuang kerangka saat ia hilang (`akhiriSesiData`).
  await wadah.read(authProvider.notifier).keluar();
  if (!cacheBersih) {
    pesan.showSnackBar(
      const SnackBar(
        content: Text(
          'Sudah keluar, tetapi data tersimpan gagal dihapus. Hapus data app '
          'di pengaturan HP.',
        ),
      ),
    );
  }
}

class _Konfirmasi extends StatelessWidget {
  const _Konfirmasi();

  @override
  Widget build(BuildContext context) => Dialog(
    backgroundColor: WarnaSeluler.permukaan,
    insetPadding: const EdgeInsets.all(BentukSeluler.tepi),
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(BentukSeluler.radiusKartu),
    ),
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Keluar dari akun?', style: HurufSeluler.judul(24)),
          const SizedBox(height: 8),
          Text(
            'Data tersimpan di HP ini akan dihapus.',
            style: HurufSeluler.isi(15, warna: WarnaSeluler.teks2),
          ),
          const SizedBox(height: 20),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              TombolPil(
                label: 'Batal',
                latar: WarnaSeluler.permukaan2,
                teks: WarnaSeluler.teks,
                onTekan: () => Navigator.of(context).pop(false),
              ),
              TombolPil(
                label: 'Keluar',
                onTekan: () => Navigator.of(context).pop(true),
              ),
            ],
          ),
        ],
      ),
    ),
  );
}
