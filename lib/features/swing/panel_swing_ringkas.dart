import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/format/format_angka.dart';
import '../../core/format/format_tanggal.dart';
import '../../core/idx/kode_saham.dart';
import '../../core/status/freshness_status.dart';
import '../../core/swing/kalimat_permintaan.dart';
import '../../core/swing/permintaan.dart';
import '../../core/swing/rencana_level.dart';
import '../../core/swing/ringkasan_hasil.dart';
import '../../data/models/swing_analisa.dart';
import '../../ui/komponen/zy_button.dart';
import '../../ui/komponen/zy_empty_state.dart';
import '../../ui/komponen/zy_kv_row.dart';
import '../../ui/komponen/zy_panel.dart';
import '../../ui/komponen/zy_tag.dart';
import '../../ui/tema/zy_colors.dart';
import '../../ui/tema/zy_text.dart';
import '../shell/rute.dart';
import '../shell/saham_terpilih.dart';
import 'data_swing.dart';
import 'donat_hasil.dart';
import 'format_swing.dart';
import 'kartu_level.dart';
import 'panel_donat_riwayat.dart';
import 'panel_minta_analisa.dart';
import 'pemeriksaan.dart';
import 'permintaan_swing.dart';

/// Panel ringkas "Analisa swing · Claude" di kolom kanan baris 1 Utama
/// (lebar 370): kode, tag MANUAL, bias, tanggal, level dan R:R (atau "Belum
/// ada analisa"), donat ringkas, kalimat permintaan, tombol salin, dan tautan
/// "Buka" ke halaman Analisa swing. Mengikuti saham terpilih.
class PanelSwingRingkas extends ConsumerWidget {
  /// Membuat panel.
  const PanelSwingRingkas({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final kode = ref.watch(sahamTerpilihProvider);
    final nama = labelKode(kode);
    return ZyPanel(
      judul: 'Analisa swing · Claude',
      aksi: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(nama, style: ZyText.isiTabelAngka.copyWith(color: ZyColors.dim)),
          const SizedBox(width: 6),
          const ZyTag(ZyTagVarian.manual),
          const SizedBox(width: 6),
          ZyButton(
            label: 'Buka',
            kecil: true,
            semanticLabel: 'Buka halaman Analisa swing',
            onPressed: () => context.go(rutSwing),
          ),
        ],
      ),
      child: isIndeks(kode)
          ? const ZyEmptyState(
              judul: 'Analisa swing hanya untuk saham',
              penjelasan: pesanIndeksBukanSaham,
              status: FreshnessStatus.kosong,
            )
          : _Isi(kode: kode),
    );
  }
}

class _Isi extends ConsumerWidget {
  const _Isi({required this.kode});

  final String kode;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final terbaru = ref.watch(swingTerbaruProvider(kode));
    final ringkasan = ref.watch(ringkasanHasilProvider).value;
    final periksa = ref.watch(pemeriksaanSwingProvider(kode));
    final menunggu = ref.watch(permintaanMenungguProvider(kode));
    final tanggal = periksa.tanggalPenutupan;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        terbaru.when(
          loading: () => const Text('Memuat analisa…', style: ZyText.catatan),
          error: (_, _) => const ZyEmptyState(
            judul: 'Analisa gagal dibaca',
            penjelasan: 'Riwayat analisa swing tidak bisa dibaca saat ini.',
            status: FreshnessStatus.kosong,
            tag: ZyTag(ZyTagVarian.gagal, label: 'GAGAL DIBACA'),
          ),
          data: (a) => a == null
              ? ZyEmptyState(
                  judul: 'Belum ada analisa',
                  penjelasan: 'Belum ada analisa swing untuk $kode. Salin '
                      'permintaan di bawah lalu jalankan di Claude Code.',
                  status: FreshnessStatus.kosong,
                )
              : _Ringkas(analisa: a),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            DonatHasil(
              ringkasan: ringkasan ?? const RingkasanHasil(),
              ukuran: 72,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                ringkasan == null || ringkasan.selesai == 0
                    ? 'Hasil analisa selesai: -'
                    : 'n = ${formatInt(ringkasan.selesai)}'
                        '${ringkasan.nKecil ? ' (terlalu kecil)' : ''}'
                        '${ringkasan.berjalan > 0 ? '\n${pesanMasihBerjalan(ringkasan.berjalan)}' : ''}',
                style: ZyText.isiTabelRapat.copyWith(color: ZyColors.dim),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        if (menunggu != null) ...[
          KartuMenunggu(permintaan: menunggu),
          const SizedBox(height: 8),
        ] else
          Text(
            tanggal == null
                ? 'Kalimat permintaan: -'
                : bangunKalimatPermintaan(kode, tanggal),
            style: ZyText.catatan,
          ),
        const SizedBox(height: 8),
        Align(
          alignment: Alignment.centerLeft,
          child: TombolSalinSwing(
            kode: kode,
            label: 'Salin permintaan analisa swing',
          ),
        ),
        const SizedBox(height: 4),
        const Text(keteranganTombolSalin, style: ZyText.catatan),
      ],
    );
  }
}

class _Ringkas extends ConsumerWidget {
  const _Ringkas({required this.analisa});

  final SwingAnalisa analisa;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final level = levelEfektif(ref.watch(levelDisesuaikanProvider), analisa);
    final berubah = disesuaikan(analisa.saran, level);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 4,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            // Tag arah, sama dengan judul di halaman Analisa swing (disetujui
            // Ikhsan 3 Des 2026). USULAN: hapus fallback bias di Tahap B;
            // sesudahnya arah null cukup `TagArahSwing(null)` ("ARAH: -").
            if (analisa.arah != null)
              TagArahSwing(analisa.arah)
            else if (analisa.bias != null)
              TagBiasSwing(analisa.bias!)
            else
              const ZyTag(ZyTagVarian.kosong, label: 'BIAS: -'),
            TagHasilSwing(analisa.hasil),
            if (berubah) const TagDisesuaikan(),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          'Analisa per ${formatTanggal(analisa.tanggal)}',
          style: ZyText.catatan,
        ),
        const SizedBox(height: 6),
        ZyKvRow(
          label: 'Zona entry',
          nilai: level == null
              ? teksKosong
              : '${teksLevel(level.zonaBawah)}–${teksLevel(level.zonaAtas)}',
        ),
        ZyKvRow(label: 'Stop loss', nilai: teksLevel(level?.sl)),
        ZyKvRow(label: 'TP 1', nilai: teksLevel(level?.tp1)),
        ZyKvRow(label: 'TP 2', nilai: teksLevel(level?.tp2)),
        ZyKvRow(
          label: 'R : R (TP1 / TP2)',
          nilai: level == null ? teksKosong : teksRR(level.rr),
        ),
      ],
    );
  }
}
