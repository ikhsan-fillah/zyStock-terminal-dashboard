/// Penjelasan sebelum dialog izin notifikasi (artboard 3, PUTUSAN 13 Des 2026):
/// layar sendiri yang muncul sekali. Hasilnya true bila pengguna memilih
/// mengizinkan, false untuk "Nanti saja" atau tombol back, dan null bila
/// layarnya terbuang tanpa dijawab (mis. sesi berakhir).
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/seluler/jadwal_ringkasan.dart';
import '../../ui/tema_seluler/bentuk_seluler.dart';
import '../../ui/tema_seluler/huruf_seluler.dart';
import '../../ui/tema_seluler/ikon_seluler.dart';
import '../../ui/tema_seluler/komponen_seluler.dart';
import '../../ui/tema_seluler/warna_seluler.dart';
import 'keadaan_notifikasi.dart';

/// Layar penjelasan izin notifikasi.
class LayarIzinNotifikasi extends ConsumerWidget {
  /// Membuat layar.
  const LayarIzinNotifikasi({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final jam = ref.watch(notifikasiProvider.select((k) => k.jamRingkasan));
    // Teks besar: bantalan menyempit supaya "Ringkasan" di judul tidak patah
    // di tengah kata pada layar 360 dp. Teksnya sendiri tidak dikecilkan.
    final sisi = MediaQuery.textScalerOf(context).scale(1) > 1.3 ? 16.0 : 24.0;
    return PopScope<bool>(
      canPop: false,
      onPopInvokedWithResult: (sudahTertutup, _) {
        if (!sudahTertutup) Navigator.of(context).pop(false);
      },
      child: Scaffold(
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(BentukSeluler.tepi),
              child: KartuSeluler(
                warna: WarnaSeluler.lavender,
                radius: BentukSeluler.radiusHero,
                isi: EdgeInsets.symmetric(horizontal: sisi, vertical: 24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const CircleAvatar(
                      radius: 24,
                      backgroundColor: WarnaSeluler.dasar,
                      child: IkonSeluler(
                        JenisIkon.lonceng,
                        warna: WarnaSeluler.lavender,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Semantics(
                      header: true,
                      child: Text(
                        'Ringkasan tiap malam bursa',
                        style: HurufSeluler.judul(
                          28,
                          warna: WarnaSeluler.dasar,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Sekitar ${teksJam(jam)}-${teksJam(menitBatas(jam))} WIB, '
                      'satu notifikasi: status level swing yang '
                      'berubah, saham yang mendekati level, dan kesegaran data. '
                      'Tidak ada notifikasi per kejadian.',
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
            ),
          ),
        ),
      ),
    );
  }
}
