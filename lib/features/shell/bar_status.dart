import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/config/versi_build.dart';
import '../../ui/komponen/zy_status_tag.dart';
import '../../ui/komponen/zy_tag.dart';
import '../../ui/tema/zy_colors.dart';
import '../../ui/tema/zy_text.dart';
import '../../bersama/data_status.dart';
import 'item_claude_code.dart';

/// Bar status 26 px: "KESEGARAN DATA" dan enam sumber (Harga, ML, Broker,
/// Berita, Analisa Claude, Status swing), lalu status alat Claude Code (B5,
/// selalu tampil, tidak ikut terpotong) dan versi di kanan.
///
/// Tiap sumber: nama, tag status (ikon bentuk ● ◐ ○ plus kata) dan keterangan
/// ("Yahoo · 17 Nov"). Statusnya dari provider per sumber di `data_status.dart`
/// (P14); memuat dan galat tetap terlihat, tidak dianggap segar.
class BarStatus extends ConsumerWidget {
  /// Membuat bar status.
  const BarStatus({super.key});

  /// Tinggi bar.
  static const double tinggi = 26;

  /// Di bawah lebar ini (piksel logis) item Claude Code tanpa keterangan dan
  /// versi Flutter pindah ke tooltip, supaya enam sumber tetap punya ruang.
  /// USULAN.
  static const double lebarPenuh = 1700;

  @override
  Widget build(BuildContext context, WidgetRef ref) => LayoutBuilder(
    builder: (context, batas) =>
        _isi(ref, ringkas: batas.maxWidth < lebarPenuh),
  );

  Widget _isi(WidgetRef ref, {required bool ringkas}) {
    return Container(
      height: tinggi,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: const BoxDecoration(
        color: ZyColors.bg1,
        border: Border(top: BorderSide(color: ZyColors.line)),
      ),
      child: Row(
        children: [
          const Text('KESEGARAN DATA', style: ZyText.panelJudul),
          const SizedBox(width: 12),
          Expanded(
            // Tanpa gulir: pada lebar sangat sempit ujung kanan terpotong,
            // bukan galat tata letak (jendela minimum menjamin cukup).
            child: ClipRect(
              child: OverflowBox(
                alignment: Alignment.centerLeft,
                minWidth: 0,
                maxWidth: double.infinity,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _Sumber(
                      nama: 'Harga',
                      status: ref.watch(statusHargaProvider),
                    ),
                    _Sumber(nama: 'ML', status: ref.watch(statusMlProvider)),
                    _Sumber(
                      nama: 'Broker',
                      status: ref.watch(statusBrokerProvider),
                    ),
                    _Sumber(
                      nama: 'Berita',
                      status: ref.watch(statusSumberBeritaProvider),
                    ),
                    _Sumber(
                      nama: 'Analisa Claude',
                      status: ref.watch(statusAnalisaProvider),
                    ),
                    _Sumber(
                      nama: 'Status swing',
                      status: ref.watch(statusSwingProvider),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          ItemClaudeCode(ringkas: ringkas),
          const SizedBox(width: 12),
          if (ringkas)
            const Tooltip(
              message: 'Flutter $versiFlutter',
              child: Text('zyStock v$versiAplikasi', style: ZyText.catatan),
            )
          else
            const Text(
              'zyStock v$versiAplikasi · Flutter $versiFlutter',
              style: ZyText.catatan,
            ),
        ],
      ),
    );
  }
}

class _Sumber extends StatelessWidget {
  const _Sumber({required this.nama, required this.status});

  final String nama;
  final StatusSumberAsync status;

  @override
  Widget build(BuildContext context) {
    final Widget isi = status.when(
      loading: () => const ZyTag(ZyTagVarian.info, label: '… MEMUAT'),
      error: (_, _) => const ZyTag(ZyTagVarian.gagal, label: 'GAGAL DIBACA'),
      data: (s) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          ZyStatusTag(s.status),
          // Keterangan yang hanya mengulang kata status ("kosong") dilewati.
          if (s.keterangan.toLowerCase() != s.status.label.toLowerCase()) ...[
            const SizedBox(width: 5),
            Text(s.keterangan, style: ZyText.catatan),
          ],
        ],
      ),
    );
    return Padding(
      padding: const EdgeInsets.only(right: 16),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(nama, style: ZyText.isiTabelRapat.copyWith(color: ZyColors.dim)),
          const SizedBox(width: 5),
          isi,
        ],
      ),
    );
  }
}
