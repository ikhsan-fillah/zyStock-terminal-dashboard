import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/format/format_tanggal.dart';
import '../../core/orbit/orbit_model.dart';
import '../../core/status/freshness_status.dart';
import '../../ui/komponen/zy_button.dart';
import '../../ui/komponen/zy_empty_state.dart';
import '../../ui/komponen/zy_status_tag.dart';
import '../../ui/komponen/zy_tag.dart';
import '../../ui/tema/zy_colors.dart';
import '../../ui/tema/zy_text.dart';
import '../utama/data_utama.dart' show tanggalAcuanProvider;
import 'orbit_state.dart';
import 'orbit_view.dart';
import 'panel_orbit.dart';

/// Di bawah tinggi ini Orbit pasar (minimal 300) dan kartu pilihan tidak muat
/// bersama.
const double _tinggiMinKolomKiri = 560;

/// Tab Orbit (tab pertama, T4 sampai T12): IHSG sebagai matahari, saham
/// sebagai planet 3D per sektor. Panel kaca melayang di atas kanvas (acuan
/// 1440 x 900; lebar minimum jendela 1280, K9). DD93 sampai DD98.
class LayarOrbit extends ConsumerStatefulWidget {
  /// Membuat layar. [kodeAwal] (deep link `?kode=`) dipilih setelah data siap.
  const LayarOrbit({this.kodeAwal, super.key});

  /// Kode yang dipilih dan dituju kamera saat dibuka, atau null.
  final String? kodeAwal;

  @override
  ConsumerState<LayarOrbit> createState() => _LayarOrbitState();
}

class _LayarOrbitState extends ConsumerState<LayarOrbit> {
  bool _kodeAwalTerpakai = false;

  void _pakaiKodeAwal(OrbitSnapshot d) {
    final kode = widget.kodeAwal?.trim().toUpperCase();
    if (_kodeAwalTerpakai || kode == null || kode.isEmpty) return;
    _kodeAwalTerpakai = true;
    final ada = kode == kodeIhsgOrbit || d.saham.any((s) => s.kode == kode);
    if (!ada) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) ref.read(orbitProvider.notifier).pilih(kode);
    });
  }

  @override
  Widget build(BuildContext context) {
    final snap = ref.watch(orbitSnapshotProvider);
    return ColoredBox(
      color: ZyColors.orbitLatar,
      child: snap.when(
        loading: () => const Center(
          child: Text('Memuat data orbit…', style: ZyText.catatan),
        ),
        error: (e, _) => Center(
          child: PanelKaca(
            lebar: 360,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const ZyEmptyState(
                  judul: 'Gagal memuat data orbit',
                  penjelasan: 'Coba lagi. Panel di tab lain tidak terpengaruh.',
                  tag: ZyTag(ZyTagVarian.gagal, label: 'GAGAL DIBACA'),
                ),
                const SizedBox(height: 8),
                ZyButton(
                  label: 'Coba lagi',
                  onPressed: () => ref.invalidate(orbitSnapshotProvider),
                ),
              ],
            ),
          ),
        ),
        data: (d) {
          _pakaiKodeAwal(d);
          return _IsiOrbit(data: d);
        },
      ),
    );
  }
}

class _IsiOrbit extends ConsumerWidget {
  const _IsiOrbit({required this.data});

  final OrbitSnapshot data;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final acuan = ref.watch(tanggalAcuanProvider);
    final status = statusOrbit(data, acuan);
    final hariKe = ref.watch(orbitProvider.select((s) => s.hariKe));
    final tanggal = data.tanggalPada(hariKe);
    return LayoutBuilder(
      builder: (context, c) {
        // DD93: jarak 14 dari sisi dan bawah, 11 dari bawah kepala.
        const tepi = 14.0;
        const atas = 11.0;
        const sisi = 360.0;
        final tengah = (c.maxWidth - sisi * 2 - tepi * 4).clamp(320.0, 640.0);
        return Stack(
          children: [
            Positioned.fill(
              child: OrbitView(
                data: data,
                redup: status == FreshnessStatus.basi,
              ),
            ),
            Positioned(
              left: tepi,
              top: atas,
              bottom: tepi,
              width: sisi,
              child: _KolomKiri(data: data),
            ),
            Positioned(
              right: tepi,
              top: atas,
              bottom: tepi,
              width: sisi,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Flexible(
                    child: SingleChildScrollView(
                      child: PanelLegenda(key: ValueKey('orbit-cara')),
                    ),
                  ),
                  const SizedBox(height: 6),
                  PanelKondisiOrbit(
                    key: const ValueKey('orbit-kondisi'),
                    data: data,
                  ),
                ],
              ),
            ),
            Positioned(
              top: tepi,
              left: 0,
              right: 0,
              child: IgnorePointer(
                child: Center(
                  child: _BarAtas(
                    tanggal: tanggal,
                    status: status,
                    replay: hariKe > 0,
                  ),
                ),
              ),
            ),
            Positioned(
              bottom: tepi,
              left: 0,
              right: 0,
              child: Center(
                child: BarKontrolOrbit(
                  key: const ValueKey('orbit-kontrol'),
                  data: data,
                  lebar: tengah,
                ),
              ),
            ),
            if (status == FreshnessStatus.kosong)
              const Positioned.fill(
                child: IgnorePointer(
                  child: Center(
                    child: PanelKaca(
                      lebar: 360,
                      child: ZyEmptyState(
                        judul: 'Belum ada data harian untuk Orbit',
                        penjelasan:
                            'Data teknikal saham belum terbaca. Angka ditulis '
                            '-, bukan 0.',
                        status: FreshnessStatus.kosong,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

/// Kolom kiri: Orbit pasar di atas, kartu pilihan di bawah. Bila jendela
/// terlalu pendek untuk keduanya, seluruh kolom digulir (DD97).
class _KolomKiri extends StatelessWidget {
  const _KolomKiri({required this.data});

  final OrbitSnapshot data;

  @override
  Widget build(BuildContext context) {
    final pasar = ConstrainedBox(
      constraints: const BoxConstraints(maxHeight: 464),
      child: PanelOrbitPasar(key: const ValueKey('orbit-pasar'), data: data),
    );
    final kartu = KartuPilihan(key: const ValueKey('orbit-kartu'), data: data);
    return LayoutBuilder(
      builder: (context, ruang) => ruang.maxHeight < _tinggiMinKolomKiri
          ? SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [pasar, const SizedBox(height: 6), kartu],
              ),
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Flexible(child: pasar),
                const SizedBox(height: 6),
                kartu,
              ],
            ),
    );
  }
}

class _BarAtas extends StatelessWidget {
  const _BarAtas({
    required this.tanggal,
    required this.status,
    required this.replay,
  });

  final DateTime? tanggal;
  final FreshnessStatus status;
  final bool replay;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: ZyColors.orbitKaca,
        border: Border.all(color: ZyColors.line),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const ZyTag(ZyTagVarian.info, label: 'DATA AKHIR HARI'),
          const SizedBox(width: 8),
          Text(
            formatPenutupan(tanggal),
            key: const ValueKey('orbit-penutupan'),
            style: ZyText.isiTabelAngka,
          ),
          const SizedBox(width: 8),
          ZyStatusTag(status),
          if (replay) ...[
            const SizedBox(width: 8),
            const ZyTag(ZyTagVarian.sebagian, label: 'REPLAY'),
          ],
        ],
      ),
    );
  }
}
