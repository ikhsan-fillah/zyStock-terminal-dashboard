/// Bagian bersama dua widget ringkas di tab Fundamental Detail (D7).
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../data/models/fundamental_models.dart';
import '../../ui/komponen/zy_button.dart';
import '../../ui/komponen/zy_empty_state.dart';
import '../../ui/komponen/zy_panel.dart';
import '../../ui/komponen/zy_tag.dart';
import '../../ui/tema/zy_text.dart';
import '../shell/rute.dart';
import '../../bersama/saham_terpilih.dart';
import 'data_fundamental.dart';

/// Tinggi isi panel ringkas: area tab 420 dikurangi header 33, garis 2, dan
/// padding 16, supaya panel tidak memunculkan bilah gulir yang tidak perlu.
const double tinggiIsiRingkas = 369;

/// Tombol "Lihat lengkap" ke tab atas Fundamental. Halaman itu memakai saham
/// terpilih global, jadi sahamnya sama. Aktif untuk semua saham (PUTUSAN
/// Ikhsan 22 Des 2026).
class TombolLihatLengkap extends ConsumerWidget {
  /// Membuat tombol.
  const TombolLihatLengkap({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final kode = ref.watch(sahamTerpilihProvider);
    return ZyButton(
      label: 'Lihat lengkap ›',
      kecil: true,
      semanticLabel: 'Lihat fundamental lengkap $kode',
      onPressed: () => context.go(rutFundamental),
    );
  }
}

/// Memuat data fundamental saham terpilih lalu membangun [builder]. Simulasi
/// status debug halaman penuh sengaja tidak berlaku di sini.
class MuatRingkas extends ConsumerWidget {
  /// Membuat pemuat.
  const MuatRingkas({required this.judul, required this.builder, super.key});

  /// Judul panel saat memuat atau gagal.
  final String judul;

  /// Pembangun panel dari data.
  final Widget Function(
    BuildContext context,
    String kode,
    TampilanFundamental tampilan,
    HargaAcuan? harga,
  )
  builder;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final kode = ref.watch(sahamTerpilihProvider);
    return ref
        .watch(fundamentalProvider(kode))
        .when(
          loading: () => ZyPanel(
            judul: judul,
            child: const Text('Memuat…', style: ZyText.catatan),
          ),
          error: (_, _) => ZyPanel(
            judul: judul,
            child: const ZyEmptyState(
              judul: 'Fundamental gagal dibaca',
              penjelasan: 'Panel lain tidak terpengaruh.',
              tag: ZyTag(ZyTagVarian.gagal, label: 'GAGAL DIBACA'),
            ),
          ),
          data: (data) => builder(
            context,
            kode,
            TampilanFundamental.dari(
              data,
              sekarang: ref.watch(sekarangFundamentalProvider),
              aktif: ref.watch(fundamentalAktifProvider),
            ),
            ref.watch(hargaFundamentalProvider(kode)),
          ),
        );
  }
}
