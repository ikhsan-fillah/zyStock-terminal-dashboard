/// Kerangka setelah masuk: isi tab, dock mengambang, tombol back, dan
/// pembaruan data otomatis.
///
/// Tombol back: dari Detail dan Analisa kembali ke IHSG; dari IHSG keluar app.
/// Lembar atau dialog yang terbuka ditutup lebih dulu oleh Navigator.
library;

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../bersama/pembaru_live.dart';
import '../../ui/tema_seluler/bentuk_seluler.dart';
import 'dock_seluler.dart';

/// Kerangka tiga tab.
class KerangkaSeluler extends StatelessWidget {
  /// Membuat kerangka.
  const KerangkaSeluler({required this.shell, super.key});

  /// Cabang tab dari router.
  final StatefulNavigationShell shell;

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final bawahAman = media.viewPadding.bottom;
    // Isi digulir di bawah dock; ruang bawahnya diberikan lewat padding media.
    final ruangDock =
        BentukSeluler.tinggiDock + BentukSeluler.bawahDock + bawahAman;

    return PopScope(
      canPop: shell.currentIndex == 0,
      onPopInvokedWithResult: (sudah, _) {
        if (!sudah) shell.goBranch(0);
      },
      child: PembaruData(
        child: Scaffold(
          body: Stack(
            children: [
              Positioned.fill(
                child: MediaQuery(
                  data: media.copyWith(
                    padding: media.padding.copyWith(bottom: ruangDock),
                  ),
                  child: shell,
                ),
              ),
              Positioned(
                left: BentukSeluler.tepi,
                right: BentukSeluler.tepi,
                bottom: BentukSeluler.bawahDock + bawahAman,
                child: DockSeluler(
                  aktif: shell.currentIndex,
                  onPilih: (i) => shell.goBranch(
                    i,
                    initialLocation: i == shell.currentIndex,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
