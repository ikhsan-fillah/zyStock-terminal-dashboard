/// DD80. "Pemeriksaan data" dan "Kesiapan laptop" saat saham belum pernah
/// dianalisa (susunan artboard 07c). Hanya butir yang benar-benar diketahui
/// app yang ditulis; status masuk akun Claude tidak bisa dibaca app, jadi
/// tidak ditampilkan.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/idx/kode_saham.dart';
import '../../../core/status/freshness_status.dart';
import '../../../core/swing/analisa_b/konstanta_analisa_b.dart';
import '../../../data/analisa_b/deteksi_claude.dart';
import '../../../data/analisa_b/providers_penjalan_claude.dart';
import '../../../ui/tema/zy_colors.dart';
import '../../../ui/tema/zy_text.dart';
import '../../../core/swing/permintaan.dart';
import 'analisa_b_notifier.dart';
import 'pemeriksaan_analisa_b.dart';

/// Ikon bentuk dan warna per status (aturan e dan f). null = memuat.
(String, Color) _tanda(FreshnessStatus? s) => switch (s) {
  FreshnessStatus.segar => ('✓', ZyColors.up),
  FreshnessStatus.sebagian => ('◐', ZyColors.warn),
  FreshnessStatus.basi => ('◔', ZyColors.warn),
  FreshnessStatus.kosong || FreshnessStatus.dimatikan => ('○', ZyColors.dim),
  null => ('…', ZyColors.dim),
};

/// Dua kelompok chip pemeriksaan untuk saham [kode].
class KesiapanLaptop extends ConsumerWidget {
  /// Membuat tampilan.
  const KesiapanLaptop({required this.kode, super.key});

  /// Kode saham.
  final String kode;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final periksa = ref.watch(pemeriksaanAnalisaBProvider(kode));
    final data = periksa.baris;
    final info = ref.watch(infoClaudeProvider);
    final adaKunci = ref.watch(peringatanEnvTerlarangProvider);
    final terpakai = ref.watch(terpakaiAnalisaBHariIniProvider);

    final claude = info.when(
      loading: () => (null, 'memeriksa…'),
      error: (_, _) => (FreshnessStatus.kosong, 'gagal diperiksa'),
      data: (i) => i.ada
          ? (FreshnessStatus.segar, 'terpasang')
          : (FreshnessStatus.kosong, 'tidak ditemukan'),
    );
    final penuh = terpakai != null && terpakai >= batasHarianAnalisaB;

    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const _Judul('Pemeriksaan data'),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              for (final b in data)
                _Chip(label: b.label, nilai: b.keterangan, status: b.status),
            ],
          ),
          if (!periksa.hargaAda) ...[
            const SizedBox(height: 6),
            Text(
              pesanBelumBisaDianalisa(labelKode(kode)),
              style: ZyText.catatan.copyWith(color: ZyColors.warn),
            ),
          ],
          const SizedBox(height: 12),
          const _Judul('Kesiapan laptop untuk analisa otomatis'),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              _Chip(label: 'Claude Code', nilai: claude.$2, status: claude.$1),
              _Chip(
                label: 'Kunci API Anthropic',
                nilai: adaKunci
                    ? 'terdeteksi, analisa ditahan'
                    : 'kosong, tanpa tagihan API',
                status: adaKunci
                    ? FreshnessStatus.dimatikan
                    : FreshnessStatus.segar,
              ),
              _Chip(
                label: 'Kuota zyStock',
                nilai: '${terpakai ?? '-'} dari $batasHarianAnalisaB hari ini',
                status: penuh
                    ? FreshnessStatus.dimatikan
                    : (terpakai == null ? null : FreshnessStatus.segar),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            'Tombol Analisa dengan Claude menjalankan Claude Code di laptop '
            'ini dengan prosedur analisa yang sama seperti cara manual. '
            'Hasilnya masuk sebagai analisa baru.',
            style: ZyText.isiTabel.copyWith(
              fontSize: 12,
              height: 1.5,
              color: ZyColors.dim,
            ),
          ),
        ],
      ),
    );
  }
}

class _Judul extends StatelessWidget {
  const _Judul(this.teks);

  final String teks;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 6),
    child: Text(
      teks,
      style: ZyText.catatan.copyWith(fontWeight: FontWeight.w600),
    ),
  );
}

class _Chip extends StatelessWidget {
  const _Chip({required this.label, required this.nilai, required this.status});

  final String label;
  final String nilai;
  final FreshnessStatus? status;

  @override
  Widget build(BuildContext context) {
    final (ikon, warna) = _tanda(status);
    return Semantics(
      container: true,
      label: '$label: $nilai',
      excludeSemantics: true,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: ZyColors.bg1,
          border: Border.all(color: ZyColors.line),
          borderRadius: BorderRadius.circular(3),
        ),
        child: Text.rich(
          TextSpan(
            children: [
              TextSpan(
                text: '$ikon  ',
                style: TextStyle(color: warna),
              ),
              TextSpan(
                text: '$label  ',
                style: const TextStyle(color: ZyColors.textBright),
              ),
              TextSpan(
                text: nilai,
                style: TextStyle(color: warna),
              ),
            ],
          ),
          style: ZyText.catatan.copyWith(fontSize: 11),
        ),
      ),
    );
  }
}
