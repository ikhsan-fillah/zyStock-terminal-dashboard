/// Kerangka setelah masuk: isi tab, dock mengambang, tombol back, dan
/// pembaruan data otomatis yang berhenti saat app di latar belakang.
///
/// Tombol back: dari Detail dan Analisa kembali ke IHSG; dari IHSG keluar app.
/// Lembar atau dialog yang terbuka ditutup lebih dulu oleh Navigator.
library;

import '../../bersama/saham_terpilih.dart';
import 'data_permintaan_hp.dart';

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../bersama/data_status.dart' show waktuSekarangProvider;
import '../../bersama/pembaru_live.dart';
import '../../bersama/data_siang.dart';
import '../../core/berita/hari_bursa.dart' show perluUnduhUlang;
import '../../data/repositories/providers_chat_hp.dart';
import '../../data/seluler/pengirim_notifikasi.dart';
import '../../data/seluler/providers_seluler.dart';
import '../../ui/tema_seluler/bentuk_seluler.dart';
import 'data_analisa_hp.dart' show lencanaAnalisaProvider;
import 'dock_seluler.dart';
import '../../data/models/permintaan_analisa.dart';
import '../../data/models/permintaan_laptop.dart';
import 'data_laptop_hp.dart';
import 'gerak_getar.dart';
import 'terbang_hp.dart';
import 'gulir_tab.dart';
import 'keadaan_notifikasi.dart';
import 'kontrol_cache.dart';
import 'rute_seluler.dart';
import '../utama/data_utama.dart' show tanggalAcuanProvider;
import 'pesan_seluler.dart';
import 'mekar_seluler.dart';
import 'tombol_tanya_hp.dart';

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
  // MS2. Pemeriksaan harga siang hanya saat app di depan.
  ProviderSubscription<void>? _pemeriksaSiang;
  StreamSubscription<String>? _cacheBaru;
  late final ProviderContainer _wadah;
  void Function()? _lepasLatar;

  @override
  void initState() {
    super.initState();
    _wadah = ProviderScope.containerOf(context, listen: false);
    WidgetsBinding.instance.addObserver(this);
    // Antrean analisa tetap dipantau walau pengguna pindah tab.
    if (ref.read(permintaanAnalisaRepositoryProvider) != null) {
      ref.listenManual(permintaanAnalisaProvider, (_, _) {});
    }
    // Dipasang sebelum isi tab dibangun, supaya hasil pertama tidak terlewat.
    _cacheBaru = ref
        .read(lapisanCacheProvider)
        ?.kunciBaru
        .listen((kunci) => bacaUlangKunci(ref, kunci));
    _sambung();
    // Isolate latar menyegarkan sesi atau menulis ringkasan selagi app hidup.
    _lepasLatar = ref.read(dengarLatarProvider)?.call(() {
      if (mounted) unawaited(_serapLatar());
    });
    WidgetsBinding.instance.addPostFrameCallback((_) => _mulaiNotifikasi());
  }

  Future<void> _serapLatar() async {
    await ref.read(pakaiSesiLatarProvider)();
    if (mounted) await ref.read(notifikasiProvider.notifier).muat();
  }

  /// Dibuka lagi: selain menyerap hasil latar, lupakan tanda sesi berakhir
  /// (pengguna masih masuk) dan jadwalkan lagi.
  Future<void> _lanjutkan() async {
    await ref.read(pakaiSesiLatarProvider)();
    if (mounted) await ref.read(notifikasiProvider.notifier).masukSesi();
  }

  Future<void> _mulaiNotifikasi() async {
    if (!mounted) return;
    await ref.read(notifikasiProvider.notifier).masukSesi();
    if (!mounted) return;
    try {
      final awal = await ref
          .read(pengirimNotifikasiProvider)
          ?.dengarkan(_ikuti);
      if (awal != null) _ikuti(awal);
    } on Object {
      // Tanpa notifikasi app tetap jalan.
    }
  }

  /// Ketukan notifikasi: buka Ringkasan, dan bisukan bila diminta. Notifikasi
  /// analisa membuka saham itu di Detail.
  void _ikuti(TujuanNotifikasi tujuan) {
    if (!mounted || tujuan is BukaMasuk) return;
    if (tujuan is BukaBergerak) {
      GoRouter.of(context).go(rutBergerakSeluler);
      return;
    }
    if (tujuan is BukaAnalisa) {
      ref.read(sahamTerpilihProvider.notifier).pilih(tujuan.kode);
      GoRouter.of(context).go(rutDetailSeluler);
      return;
    }
    if (tujuan is BisukanSaham) {
      unawaited(
        ref.read(notifikasiProvider.notifier).aturBisu(tujuan.kode, bisu: true),
      );
      PesanSeluler.dari(context).tampilkan('${tujuan.kode} dibisukan.');
    }
    GoRouter.of(context).go(rutRingkasanSeluler);
  }

  void _sambung() {
    _pembaru ??= ref.listenManual<void>(pembaruLiveProvider, (_, _) {});
    _pemeriksaSiang ??= ref.listenManual<void>(
      pemeriksaSiangProvider,
      (_, _) {},
    );
  }

  /// Menghentikan Realtime dan pemeriksaan berita berkala. `invalidate`
  /// menjalankan pembersihan provider walau tidak ada frame di latar belakang.
  void _putus() {
    if (_pembaru == null) return;
    _pembaru!.close();
    _pembaru = null;
    ref.invalidate(pembaruLiveProvider);
    _pemeriksaSiang?.close();
    _pemeriksaSiang = null;
    ref.invalidate(pemeriksaSiangProvider);
  }

  /// App dibuka lagi: unduh ulang data pasar hanya bila tanggal bursa dari
  /// server menunjukkan ada yang baru (REV5). Di akhir pekan atau libur dengan
  /// `ref_date` yang sudah sama dengan hari bursa terakhir data pasar tidak
  /// diunduh; hanya analisa swing yang dibaca ulang, karena bisa disimpan dari
  /// laptop kapan saja.
  void _segarkanBilaPerlu() {
    final wadah = ProviderScope.containerOf(context, listen: false);
    wadah.invalidate(waktuSekarangProvider);
    final perlu = perluUnduhUlang(
      sekarang: wadah.read(waktuSekarangProvider),
      refDate: wadah.read(tanggalAcuanProvider),
    );
    if (perlu) {
      unawaited(segarkanSemua(wadah));
    } else {
      bacaUlangAnalisa(wadah);
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    switch (state) {
      case AppLifecycleState.hidden ||
          AppLifecycleState.paused ||
          AppLifecycleState.detached:
        _putus();
      case AppLifecycleState.resumed:
        unawaited(_lanjutkan());
        if (_pembaru != null) return;
        _sambung();
        _segarkanBilaPerlu();
        // MS3. Sekali saat kembali; muat() menolak panggilan ganda.
        unawaited(ref.read(siangProvider.notifier).muat());
      case AppLifecycleState.inactive:
        // Mis. panel notifikasi ditarik: app masih terlihat.
        break;
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _lepasLatar?.call();
    _pembaru?.close();
    _pemeriksaSiang?.close();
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

    // TG5: getar "sukses" sekali per permintaan, di tab mana pun.
    ref.listen(permintaanAnalisaProvider, (_, baru) {
      final d = baru.value ?? const [];
      ref
          .read(getarSelesaiProvider)
          .serap(
            aktif: [
              for (final p in d)
                if (p.aktif) p.id,
            ],
            selesai: [
              for (final p in d)
                if (p.status == StatusPermintaan.selesai) p.id,
            ],
          );
    });
    ref.listen(permintaanLaptopProvider, (_, baru) {
      final d = baru.value ?? const [];
      ref
          .read(getarSelesaiProvider)
          .serap(
            aktif: [
              for (final p in d)
                if (p.aktif) p.id,
            ],
            selesai: [
              for (final p in d)
                if (p.status == StatusLaptop.selesai) p.id,
            ],
          );
    });

    return PopScope(
      canPop: shell.currentIndex == 0,
      onPopInvokedWithResult: (sudah, _) {
        if (sudah) return;
        // Dari Rincian analisa kembali ke daftarnya, bukan ke IHSG.
        final rincian = shell.shellRouteContext.routerState.uri;
        if (rincian.path == rutDetailSeluler &&
            ref.read(mekarProvider) != null) {
          // KM6: tombol kembali menjalankan mundur ke kartu asal.
          ref.read(mekarProvider.notifier).mundur();
        } else if (rincian.path == rutAnalisaSeluler &&
            rincian.queryParameters.containsKey('kode')) {
          shell.goBranch(shell.currentIndex, initialLocation: true);
        } else {
          shell.goBranch(0);
        }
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
                perluKeputusanAnalisa: ref.watch(lencanaAnalisaProvider),
                gerak: ref.watch(sakelarGerakPenuhProvider),
                kunciAnalisa: kunciTabAnalisa,
                pantulAnalisa: ref.watch(pantulAnalisaProvider),
                // DK4: hanya bila fitur chat tersedia (CP3).
                tombolKanan: ref.watch(chatHpTersediaProvider).value ?? false
                    ? TombolTanyaDock(shell: shell)
                    : null,
                onPilih: (i) {
                  final aktif = i == shell.currentIndex;
                  // Ketuk tab aktif: kembali ke akar tab dan gulir ke atas.
                  if (aktif) {
                    unawaited(
                      gulirKeAtas(
                        ref.read(pengendaliGulirTabProvider(i)),
                        animasi: gerakPenuh(context, ref),
                      ),
                    );
                  } else {
                    ref.read(getarProvider)(JenisGetar.pilih); // GD5
                  }
                  shell.goBranch(i, initialLocation: aktif);
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
