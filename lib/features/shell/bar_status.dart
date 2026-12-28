import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/config/versi_build.dart';
import '../../ui/komponen/zy_status_tag.dart';
import '../../ui/komponen/zy_tag.dart';
import '../../ui/tema/zy_colors.dart';
import '../../ui/tema/zy_text.dart';
import '../../bersama/data_status.dart';
import 'baris_susut.dart';
import 'item_claude_code.dart';

/// Bar status 26 px: "KESEGARAN DATA" dan enam sumber (Harga, ML, Broker,
/// Berita, Analisa Claude, Status swing), lalu status alat Claude Code (B5,
/// selalu tampil) dan versi di kanan.
///
/// Tiap sumber: nama, tag status (ikon bentuk ● ◐ ○ plus kata) dan keterangan
/// ("Yahoo · 17 Nov"). Statusnya dari provider per sumber di `data_status.dart`
/// (P14); memuat dan galat tetap terlihat, tidak dianggap segar.
///
/// Enam sumber diutamakan. Makin sempit bar, makin banyak yang mengalah
/// (USULAN, lihat [lebarPenuh] dan [lebarVersi]). Bila masih tidak muat, hanya
/// keterangan sumber yang dipendekkan dengan "…", mulai dari yang paling kanan
/// (utuh di tooltip); nama dan tag status tidak dipotong.
class BarStatus extends ConsumerWidget {
  /// Membuat bar status.
  const BarStatus({super.key});

  /// Tinggi bar.
  static const double tinggi = 26;

  /// Di bawah lebar ini (piksel logis) item Claude Code tanpa keterangan,
  /// versi Flutter pindah ke tooltip, dan jarak antar sumber dirapatkan.
  /// USULAN.
  static const double lebarPenuh = 1700;

  /// Di bawah lebar ini versi tidak ditulis di bar; pindah ke tooltip item
  /// Claude Code. USULAN.
  static const double lebarVersi = 1536;

  static const String _versiLengkap =
      'zyStock v$versiAplikasi · Flutter $versiFlutter';

  @override
  Widget build(BuildContext context, WidgetRef ref) => LayoutBuilder(
    builder: (context, batas) => _isi(ref, lebar: batas.maxWidth),
  );

  Widget _isi(WidgetRef ref, {required double lebar}) {
    final ringkas = lebar < lebarPenuh;
    final tampilVersi = lebar >= lebarVersi;
    final sumber = <(String, StatusSumberAsync)>[
      ('Harga', ref.watch(statusHargaProvider)),
      ('ML', ref.watch(statusMlProvider)),
      ('Broker', ref.watch(statusBrokerProvider)),
      ('Berita', ref.watch(statusSumberBeritaProvider)),
      ('Analisa Claude', ref.watch(statusAnalisaProvider)),
      ('Status swing', ref.watch(statusSwingProvider)),
    ];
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
            // Tanpa gulir: bila nama dan tag saja sudah tidak muat (jauh di
            // bawah jendela minimum), ujung kanan terpotong, bukan galat.
            child: ClipRect(
              child: BarisSusut(
                children: [
                  for (final (i, (nama, status)) in sumber.indexed) ...[
                    if (i > 0) SizedBox(width: ringkas ? 6 : 16), // DD17
                    _KepalaSumber(nama: nama, status: status),
                    if (_keterangan(status) case final teks?)
                      Susut(child: _KeteranganSumber(teks)),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(width: 12),
          ItemClaudeCode(
            ringkas: ringkas,
            catatan: tampilVersi ? null : _versiLengkap,
          ),
          if (tampilVersi) ...[
            const SizedBox(width: 12),
            if (ringkas)
              const Tooltip(
                message: 'Flutter $versiFlutter',
                child: Text('zyStock v$versiAplikasi', style: ZyText.catatan),
              )
            else
              const Text(_versiLengkap, style: ZyText.catatan),
          ],
        ],
      ),
    );
  }

  /// Keterangan yang ditulis di samping tag; null selama memuat atau galat,
  /// dan bila hanya mengulang kata status ("kosong").
  static String? _keterangan(StatusSumberAsync status) => status.whenOrNull(
    data: (s) => s.keterangan.toLowerCase() == s.status.label.toLowerCase()
        ? null
        : s.keterangan,
  );
}

/// Nama dan tag status satu sumber; tidak pernah dipendekkan.
class _KepalaSumber extends StatelessWidget {
  const _KepalaSumber({required this.nama, required this.status});

  final String nama;
  final StatusSumberAsync status;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Text(nama, style: ZyText.isiTabelRapat.copyWith(color: ZyColors.dim)),
      const SizedBox(width: 5),
      status.when(
        loading: () => const ZyTag(ZyTagVarian.info, label: '… MEMUAT'),
        error: (_, _) => const ZyTag(ZyTagVarian.gagal, label: 'GAGAL DIBACA'),
        data: (s) => ZyStatusTag(s.status),
      ),
    ],
  );
}

/// Keterangan satu sumber; dipendekkan bila sempit, utuh di tooltip.
class _KeteranganSumber extends StatelessWidget {
  const _KeteranganSumber(this.teks);

  final String teks;

  @override
  Widget build(BuildContext context) => Tooltip(
    message: teks,
    excludeFromSemantics: true,
    child: Padding(
      padding: const EdgeInsets.only(left: 5),
      child: Text(
        teks,
        maxLines: 1,
        softWrap: false,
        overflow: TextOverflow.ellipsis,
        style: ZyText.catatan,
      ),
    ),
  );
}
