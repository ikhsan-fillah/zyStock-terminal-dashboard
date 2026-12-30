/// Halaman Fundamental (D6, tab navigasi atas). USULAN tata letak: artboard 6
/// belum dilihat, panel disusun dari daftar di
/// `docs/fase2/implementasi-tab-fundamental.md` bagian 5.
library;

import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/config/app_config.dart';
import '../../core/idx/kode_saham.dart';
import '../../core/status/freshness_status.dart';
import '../../data/repositories/providers.dart';
import '../../ui/komponen/zy_button.dart';
import '../../ui/komponen/zy_empty_state.dart';
import '../../ui/komponen/zy_tag.dart';
import '../../ui/komponen/zy_toggle_group.dart';
import '../../ui/tema/zy_text.dart';
import '../../bersama/saham_terpilih.dart';
import 'data_fundamental.dart';
import 'panel_kelengkapan.dart';
import 'panel_kepemilikan.dart';
import 'panel_kpi.dart';
import 'panel_kuartal.dart';
import 'panel_skala.dart';
import 'strip_fundamental.dart';

/// Ukuran tata letak (piksel logis).
abstract final class UkuranFundamental {
  /// Jarak antarpanel.
  static const double jarak = 6;

  /// Tinggi baris grafik kuartal dan valuasi (DD89).
  static const double tinggiBaris2 = 424;

  /// Lebar panel valuasi.
  static const double lebarSkala = 400;

  /// Tinggi baris pemegang dan kelengkapan.
  static const double tinggiBaris3 = 350;

  /// Lebar panel kelengkapan laporan.
  static const double lebarKelengkapan = 560;
}

/// Halaman Fundamental. Menampilkan saham terpilih global (PUTUSAN Ikhsan
/// 22 Des 2026, menggantikan "hanya ber-B" 25 Nov). Chip berisi saham ber-B,
/// ditambah saham terpilih bila bukan ber-B. Bila yang terpilih IHSG (bukan
/// saham), yang ditampilkan chip pertama.
class LayarFundamental extends ConsumerWidget {
  /// Membuat layar.
  const LayarFundamental({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final daftar = ref.watch(kodeFundamentalProvider);
    final terpilih = ref.watch(sahamTerpilihProvider);
    final sample = ref.watch(appConfigProvider).mode == ModeData.sample;
    const j = UkuranFundamental.jarak;

    final berB = daftar.value ?? const <String>[];
    final adaSaham = terpilih != kodeIhsgYahoo;
    final chip = [...berB, if (adaSaham && !berB.contains(terpilih)) terpilih];
    final kode = adaSaham ? terpilih : berB.firstOrNull;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(j),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Wrap(
                  spacing: 4,
                  runSpacing: 4,
                  children: [
                    for (final k in chip)
                      ZyButton(
                        key: ValueKey('chip-fund-$k'),
                        label: k,
                        selected: k == kode,
                        onPressed: () =>
                            ref.read(sahamTerpilihProvider.notifier).pilih(k),
                      ),
                  ],
                ),
              ),
              if (kDebugMode && sample) const _PemilihStatus(),
            ],
          ),
          const SizedBox(height: j),
          daftar.when(
            loading: () => const Text('Memuat…', style: ZyText.catatan),
            error: (_, _) => const ZyEmptyState(
              judul: 'Watchlist gagal dibaca',
              penjelasan: 'Daftar saham ber-B tidak bisa ditampilkan.',
              tag: ZyTag(ZyTagVarian.gagal, label: 'GAGAL DIBACA'),
            ),
            data: (_) => kode == null
                ? const ZyEmptyState(
                    judul: 'Belum ada saham bertanda B',
                    penjelasan:
                        'Pilih saham di Detail saham lalu tekan "Lihat '
                        'lengkap", atau tandai saham lewat tombol B.',
                    status: FreshnessStatus.kosong,
                  )
                : _Isi(kode),
          ),
        ],
      ),
    );
  }
}

class _Isi extends ConsumerWidget {
  const _Isi(this.kode);

  final String kode;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    const j = UkuranFundamental.jarak;
    return ref
        .watch(fundamentalProvider(kode))
        .when(
          loading: () => const Text('Memuat…', style: ZyText.catatan),
          error: (_, _) => const ZyEmptyState(
            judul: 'Fundamental gagal dibaca',
            penjelasan: 'Halaman lain tidak terpengaruh.',
            tag: ZyTag(ZyTagVarian.gagal, label: 'GAGAL DIBACA'),
          ),
          data: (data) {
            final sekarang = ref.watch(sekarangFundamentalProvider);
            final t = TampilanFundamental.dari(
              data,
              sekarang: sekarang,
              aktif: ref.watch(fundamentalAktifProvider),
              paksa: ref.watch(paksaFundamentalProvider),
            );
            final harga = ref.watch(hargaFundamentalProvider(kode));
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                PanelKpi(
                  key: const ValueKey('fund-identitas'),
                  kode: kode,
                  status: t.keystats,
                  snapshot: t.data.snapshot,
                  harga: harga,
                ),
                const SizedBox(height: j),
                SizedBox(
                  height: UkuranFundamental.tinggiBaris2,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(
                        child: PanelKuartal(
                          key: const ValueKey('fund-kuartal'),
                          kode: kode,
                          status: t.kuartal,
                          kuartal: t.data.kuartal,
                        ),
                      ),
                      const SizedBox(width: j),
                      SizedBox(
                        width: UkuranFundamental.lebarSkala,
                        child: PanelSkala(
                          key: const ValueKey('fund-valuasi'),
                          status: t.keystats,
                          snapshot: t.data.snapshot,
                          harga: harga,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: j),
                SizedBox(
                  height: UkuranFundamental.tinggiBaris3,
                  child: LayoutBuilder(
                    builder: (context, batas) {
                      const l = UkuranFundamental.lebarKelengkapan;
                      final lengkap = PanelKelengkapan(
                        key: const ValueKey('fund-kelengkapan'),
                        status: t.keystats,
                        statusProfile: t.profile,
                        data: t.data,
                        sekarang: sekarang,
                      );
                      // Di jendela sempit dibagi menurut perbandingan
                      // kanvas (U).
                      final tetap = batas.maxWidth - l - j >= 800;
                      return Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Expanded(
                            flex: 862,
                            child: PanelPemegang(
                              key: const ValueKey('fund-pemegang'),
                              kode: kode,
                              status: t.profile,
                              data: t.data,
                            ),
                          ),
                          const SizedBox(width: j),
                          if (tetap)
                            SizedBox(width: l, child: lengkap)
                          else
                            Expanded(flex: 560, child: lengkap),
                        ],
                      );
                    },
                  ),
                ),
                const SizedBox(height: j),
                StripFundamental(data: t.data, sekarang: sekarang),
              ],
            );
          },
        );
  }
}

/// Simulasi lima status (hanya build debug dan mode sample).
class _PemilihStatus extends ConsumerWidget {
  const _PemilihStatus();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final paksa = ref.watch(paksaFundamentalProvider);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        const Text('Simulasi status (debug)', style: ZyText.catatan),
        const SizedBox(height: 2),
        ZyToggleGroup<int>(
          kecil: true,
          value: paksa?.index ?? -1,
          onChanged: (i) => ref
              .read(paksaFundamentalProvider.notifier)
              .paksa(i < 0 ? null : FreshnessStatus.values[i]),
          items: [
            const ZyToggleItem(-1, 'Dari data'),
            for (final s in FreshnessStatus.values)
              ZyToggleItem(
                s.index,
                'Sim ${s.label[0]}${s.label.substring(1).toLowerCase()}',
              ),
          ],
        ),
      ],
    );
  }
}
