import 'package:flutter/material.dart';

import '../../core/format/format_angka.dart';
import '../../core/format/format_tanggal.dart';
import '../../core/fundamental/fundamental_calc.dart';
import '../../core/fundamental/fundamental_format.dart';
import '../../core/fundamental/fundamental_sumber.dart';
import '../../core/status/freshness_status.dart';
import '../../data/models/fundamental_models.dart';
import '../../ui/komponen/zy_panel.dart';
import '../../ui/komponen/zy_status_tag.dart';
import '../../ui/komponen/zy_tag.dart';
import '../../ui/tema/zy_colors.dart';
import '../../ui/tema/zy_text.dart';
import 'panel_status_fundamental.dart';

/// Satu KPI: label, nilai, satu baris definisi, dan apakah angkanya perkiraan.
typedef Kpi = ({String label, String nilai, String ket, bool perkiraan});

/// Enam KPI dari [snapshot] dan [harga]. Data tidak ada ditulis "-".
List<Kpi> susunKpi(FundamentalSnapshot? snapshot, HargaAcuan? harga) {
  final s = snapshot;
  final close = harga?.close;
  final eps = s?.epsTtm;
  final yahoo = s?.perkiraan ?? false;
  final kurs = s?.source == sumberYahooKurs;
  // Tag hanya untuk angka yang ada; "-" bukan perkiraan.
  Kpi kpi(String label, String nilai, String ket) => (
    label: label,
    nilai: nilai,
    ket: ket,
    perkiraan: yahoo && nilai != teksKosong,
  );
  return [
    kpi(
      'PER (TTM)',
      teksRasio(hitungPer(close, eps)),
      kurs && eps == null
          ? 'laporan USD: EPS dikosongkan'
          : eps != null && eps < 0
          ? 'laba 12 bulan negatif'
          : (eps == 0 ? 'EPS tidak positif' : 'harga ÷ EPS 12 bulan'),
    ),
    kpi(
      'PBV',
      teksRasio(hitungPbv(close, s?.nilaiBukuPerSaham)),
      kurs ? 'harga ÷ nilai buku · dikonversi kurs' : 'harga ÷ nilai buku',
    ),
    kpi('ROE (TTM)', teksPersenPecahan(s?.roeTtm), 'laba 12 bulan ÷ ekuitas'),
    kpi(
      'Kapitalisasi',
      teksKapitalisasi(hitungKapitalisasi(close, s?.sahamBeredar)),
      'harga × saham beredar',
    ),
    kpi(
      'Free float',
      teksPersenPecahan(s?.freeFloat),
      yahoo ? 'tidak tersedia dari Yahoo' : 'acuan Keystats',
    ),
    kpi(
      'Dividend yield',
      teksPersenPecahan(hitungYield(close, s?.dividenTtm)),
      s?.dividenExDate == null
          ? 'dividen 12 bulan'
          : 'dividen 12 bulan · ex ${formatTanggal(s!.dividenExDate)}',
    ),
  ];
}

/// Tag "perkiraan" untuk angka dari Yahoo (teks, bukan warna saja).
const Widget tagPerkiraan = ZyTag(ZyTagVarian.info, label: 'PERKIRAAN');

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
        status == FreshnessStatus.kosong || status == FreshnessStatus.dimatikan;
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
      tinggiJudul: ZyPanel.tinggiJudulLaman,
      judul: 'Fundamental · angka utama',
      aksi: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (!tanpa && snapshot != null) ...[
            Text(
              'TTM · ${keteranganSumber(snapshot!.source, snapshot!.periodeKode, snapshot!.capturedAt)}',
              key: const ValueKey('sumber-kpi'),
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
      label:
          '${kpi.label}: ${kpi.nilai}${kpi.perkiraan ? ' perkiraan' : ''}. '
          '${kpi.ket}',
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
            if (kpi.perkiraan) tagPerkiraan,
            const SizedBox(height: 2),
            Text(kpi.ket, style: ZyText.catatan.copyWith(color: ZyColors.mute)),
          ],
        ),
      ),
    );
  }
}
