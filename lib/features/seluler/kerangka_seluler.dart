/// Kerangka setelah masuk: isi tab, dock mengambang, tombol back, dan
/// pembaruan data otomatis yang berhenti saat app di latar belakang.
///
/// Tombol back: dari Detail dan Analisa kembali ke IHSG; dari IHSG keluar app.
/// Lembar atau dialog yang terbuka ditutup lebih dulu oleh Navigator.
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../bersama/pembaru_live.dart';
import '../../data/seluler/providers_seluler.dart';
import '../../ui/tema_seluler/bentuk_seluler.dart';
import 'dock_seluler.dart';
import 'kontrol_cache.dart';

/// Kerangka tiga tab.
class KerangkaSeluler extends ConsumerStatefulWidget {
  /// Membuat kerangka.
  const KerangkaSeluler({required this.shell, super.key});

  /// Cabang tab dari router.
  final StatefulNavigationShell shell;

  @override
  ConsumerState<KerangkaSeluler> createState() => _KerangkaSelulerState();
}

class _KerangkaSelulerState extends ConsumerState<KerangkaSeluler>
    with WidgetsBindingObserver {
  ProviderSubscription<void>? _pembaru;
  StreamSubscription<String>? _cacheBaru;
  late final ProviderContainer _wadah;

  @override
  void initState() {
    super.initState();
    _wadah = ProviderScope.containerOf(context, listen: false);
    WidgetsBinding.instance.addObserver(this);
    // Dipasang sebelum isi tab dibangun, supaya hasil pertama tidak terlewat.
    _cacheBaru = ref
        .read(lapisanCacheProvider)
        ?.kunciBaru
        .listen((kunci) => bacaUlangKunci(ref, kunci));
    _sambung();
  }

  void _sambung() =>
      _pembaru ??= ref.listenManual<void>(pembaruLiveProvider, (_, _) {});

  /// Menghentikan Realtime dan pemeriksaan berita berkala. `invalidate`
  /// menjalankan pembersihan provider walau tidak ada frame di latar belakang.
  void _putus() {
    if (_pembaru == null) return;
    _pembaru!.close();
    _pembaru = null;
    ref.invalidate(pembaruLiveProvider);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    switch (state) {
      case AppLifecycleState.hidden ||
          AppLifecycleState.paused ||
          AppLifecycleState.detached:
        _putus();
      case AppLifecycleState.resumed:
        if (_pembaru != null) return;
        _sambung();
        unawaited(
          segarkanSemua(ProviderScope.containerOf(context, listen: false)),
        );
      case AppLifecycleState.inactive:
        // Mis. panel notifikasi ditarik: app masih terlihat.
        break;
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _pembaru?.close();
    unawaited(_cacheBaru?.cancel());
    // Kerangka hilang = sesi berakhir (keluar atau kedaluwarsa). Ditunda
    // karena provider tidak boleh diubah selagi pohon widget dibongkar.
    scheduleMicrotask(() => akhiriSesiData(_wadah));
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final shell = widget.shell;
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
              // Bilah sistem atau poni di sisi (mis. mode lanskap).
              left: BentukSeluler.tepi + media.viewPadding.left,
              right: BentukSeluler.tepi + media.viewPadding.right,
              bottom: BentukSeluler.bawahDock + bawahAman,
              child: DockSeluler(
                aktif: shell.currentIndex,
                onPilih: (i) =>
                    shell.goBranch(i, initialLocation: i == shell.currentIndex),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
