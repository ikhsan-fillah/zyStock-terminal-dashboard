import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/status/freshness_status.dart';
import '../../../core/saham/arti_label.dart';
import '../../../core/swing/jurnal/ringkasan_jurnal.dart';
import '../../../ui/komponen/zy_button.dart';
import '../../../ui/komponen/zy_empty_state.dart';
import '../../../ui/komponen/zy_tag.dart';
import '../../../ui/tema/zy_text.dart';
import '../../arti_label/data_arti_label.dart';
import 'data_jurnal.dart';
import 'panel_catatan_jurnal.dart';
import 'panel_berjalan_jurnal.dart';
import 'panel_grafik_jurnal.dart';
import 'panel_kelompok_jurnal.dart';
import 'panel_ringkasan_jurnal.dart';
import 'panel_riwayat_jurnal.dart';

/// Jarak antarpanel Jurnal.
const double _jarak = 6;

/// Isi sub tab "Jurnal dan evaluasi" (artboard 3c).
class LayarJurnal extends ConsumerWidget {
  /// Membuat layar. [onBukaAnalisa] dipanggil setelah saham dipilih dari
  /// sebuah baris, untuk pindah ke sub tab Analisa.
  const LayarJurnal({required this.onBukaAnalisa, super.key});

  /// Pindah ke sub tab Analisa.
  final VoidCallback onBukaAnalisa;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ref
        .watch(jurnalProvider)
        .when(
          skipLoadingOnReload: true,
          loading: () =>
              const Center(child: Text('Memuat…', style: ZyText.catatan)),
          // Galat baca BUKAN "tidak ada data".
          error: (_, _) => const Padding(
            padding: EdgeInsets.all(_jarak),
            child: Align(
              alignment: Alignment.topCenter,
              child: ZyEmptyState(
                judul: 'Jurnal gagal dibaca',
                penjelasan:
                    'Analisa atau status swing tidak bisa dibaca saat ini. Ini '
                    'bukan berarti datanya tidak ada.',
                tag: ZyTag(ZyTagVarian.gagal, label: 'GAGAL DIBACA'),
              ),
            ),
          ),
          data: (data) => _IsiJurnal(data: data, onBukaAnalisa: onBukaAnalisa),
        );
  }
}

class _IsiJurnal extends StatelessWidget {
  const _IsiJurnal({required this.data, required this.onBukaAnalisa});

  final DataJurnal data;
  final VoidCallback onBukaAnalisa;

  @override
  Widget build(BuildContext context) {
    final ringkasan = RingkasanJurnal.dari(data.baris);
    return SingleChildScrollView(
      padding: const EdgeInsets.all(_jarak),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          BannerJurnal(data: data, ringkasan: ringkasan),
          if (data.status == FreshnessStatus.kosong) ...[
            const SizedBox(height: _jarak),
            const ZyEmptyState(
              judul: 'Belum ada analisa swing',
              penjelasan:
                  'Angka jurnal muncul setelah ada analisa yang tercatat.',
              status: FreshnessStatus.kosong,
            ),
          ],
          const SizedBox(height: _jarak),
          TileRingkasanJurnal(data: data, ringkasan: ringkasan),
          const SizedBox(height: _jarak),
          SizedBox(
            height: tinggiPanelKelompok,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: PanelPerArah(data: data)),
                const SizedBox(width: _jarak),
                Expanded(child: PanelPerKeyakinan(data: data)),
              ],
            ),
          ),
          const SizedBox(height: _jarak),
          SizedBox(
            height: tinggiPanelGrafik,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: PanelKurvaEkuitas(data: data)),
                const SizedBox(width: _jarak),
                Expanded(child: PanelDistribusiR(data: data)),
                const SizedBox(width: _jarak),
                Expanded(
                  child: PanelBerjalanJurnal(
                    data: data,
                    onBukaAnalisa: onBukaAnalisa,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: _jarak),
          PanelRiwayatJurnal(data: data, onBukaAnalisa: onBukaAnalisa),
          const SizedBox(height: _jarak),
          const PanelCatatanJurnal(),
          const SizedBox(height: _jarak),
          const _PenjelasanAngka(),
        ],
      ),
    );
  }
}

/// DD47. Membuka tab Angka di panel Arti label.
class _PenjelasanAngka extends ConsumerWidget {
  const _PenjelasanAngka();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Wrap(
      spacing: 10,
      runSpacing: 4,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        ZyButton(
          label: 'Buka penjelasan angka',
          kecil: true,
          tinggi: 26,
          onPressed: () =>
              ref.read(artiLabelProvider.notifier).pilihTab(TabArti.angka),
        ),
        const Text(
          'Definisi angka dan lima status panel.',
          style: ZyText.catatan,
        ),
      ],
    );
  }
}
