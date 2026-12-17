import 'package:flutter/material.dart';

import '../../core/format/format_tanggal.dart';
import '../../core/fundamental/fundamental_calc.dart';
import '../../core/fundamental/fundamental_format.dart';
import '../../core/status/freshness_status.dart';
import '../../data/models/fundamental_models.dart';
import '../../ui/komponen/zy_panel.dart';
import '../../ui/komponen/zy_status_tag.dart';
import '../../ui/komponen/zy_tag.dart';
import '../../ui/tema/zy_colors.dart';
import '../../ui/tema/zy_text.dart';
import 'panel_status_fundamental.dart';

/// Satu KPI: label, nilai, dan satu baris definisi.
typedef Kpi = ({String label, String nilai, String ket});

/// Enam KPI dari [snapshot] dan [harga]. Data tidak ada ditulis "-".
List<Kpi> susunKpi(FundamentalSnapshot? snapshot, HargaAcuan? harga) {
  final s = snapshot;
  final close = harga?.close;
  final eps = s?.epsTtm;
  return [
    (
      label: 'PER (TTM)',
      nilai: teksRasio(hitungPer(close, eps)),
      ket: eps != null && eps < 0
          ? 'laba 12 bulan negatif'
          : (eps == 0 ? 'EPS tidak positif' : 'harga ÷ EPS 12 bulan'),
    ),
    (
      label: 'PBV',
      nilai: teksRasio(hitungPbv(close, s?.nilaiBukuPerSaham)),
      ket: 'harga ÷ nilai buku',
    ),
    (
      label: 'ROE (TTM)',
      nilai: teksPersenPecahan(s?.roeTtm),
      ket: 'laba 12 bulan ÷ ekuitas',
    ),
    (
      label: 'Kapitalisasi',
      nilai: teksKapitalisasi(hitungKapitalisasi(close, s?.sahamBeredar)),
      ket: 'harga × saham beredar',
    ),
    (
      label: 'Free float',
      nilai: teksPersenPecahan(s?.freeFloat),
      ket: 'acuan Keystats',
    ),
    (
      label: 'Dividend yield',
      nilai: teksPersenPecahan(hitungYield(close, s?.dividenTtm)),
      ket: s?.dividenExDate == null
          ? 'dividen 12 bulan'
          : 'dividen 12 bulan · ex ${formatTanggal(s!.dividenExDate)}',
    ),
  ];
}

/// Panel KPI. Saat kosong enam kotak tetap tampil berisi "-".
class PanelKpi extends StatelessWidget {
  /// Membuat panel.
  const PanelKpi({
    required this.status,
    required this.snapshot,
    required this.harga,
    super.key,
  });

  /// Status Keystats.
  final FreshnessStatus status;

  /// Keystats terbaru.
  final FundamentalSnapshot? snapshot;

  /// Harga acuan.
  final HargaAcuan? harga;

  @override
  Widget build(BuildContext context) {
    final tanpa =
        status == FreshnessStatus.kosong ||
        status == FreshnessStatus.dimatikan;
    final acuan = tanpa
        ? '-'
        : harga == null
        ? 'harga belum ada, rasio harga ditulis -'
        : 'dihitung dari penutupan ${formatTanggal(harga!.tanggal)}';
    final grid = Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final k in susunKpi(tanpa ? null : snapshot, harga))
          Expanded(child: _Kotak(k)),
      ],
    );
    return ZyPanel(
      judul: 'Fundamental · angka utama',
      aksi: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (!tanpa && snapshot != null) ...[
            Text(
              'TTM ${snapshot!.periodeLabel ?? snapshot!.periodeKode}',
              style: ZyText.catatan,
            ),
            const SizedBox(width: 8),
          ],
          if (!tanpa && (harga?.basi ?? false)) ...[
            const ZyTag(ZyTagVarian.basi, label: 'HARGA BASI'),
            const SizedBox(width: 6),
          ],
          ZyStatusTag(status),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          status == FreshnessStatus.basi
              ? Opacity(opacity: 0.6, child: grid)
              : grid,
          const SizedBox(height: 6),
          Text(
            status == FreshnessStatus.kosong ? pesanTanpaFundamental : acuan,
            key: const ValueKey('acuan-kpi'),
            style: ZyText.catatan,
          ),
        ],
      ),
    );
  }
}

class _Kotak extends StatelessWidget {
  const _Kotak(this.kpi);

  final Kpi kpi;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      label: '${kpi.label}: ${kpi.nilai}. ${kpi.ket}',
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(kpi.label, style: ZyText.catatan),
            const SizedBox(height: 2),
            Text(
              kpi.nilai,
              key: ValueKey('kpi-${kpi.label}'),
              maxLines: 1,
              softWrap: false,
              style: ZyText.hargaBesar.copyWith(fontSize: 20),
            ),
            const SizedBox(height: 2),
            Text(
              kpi.ket,
              style: ZyText.catatan.copyWith(color: ZyColors.mute),
            ),
          ],
        ),
      ),
    );
  }
}
