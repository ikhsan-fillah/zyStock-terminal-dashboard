import 'package:flutter/material.dart';

import '../../core/format/format_angka.dart';
import '../../core/format/format_tanggal.dart';
import '../../core/fundamental/fundamental_calc.dart';
import '../../core/fundamental/fundamental_format.dart';
import '../../core/fundamental/fundamental_sumber.dart';
import '../../core/status/freshness_status.dart';
import '../../core/status/sumber_status.dart' show tanggalSingkat;
import '../../data/models/fundamental_models.dart';
import '../../ui/komponen/zy_status_tag.dart';
import '../../ui/komponen/zy_tag.dart';
import '../../ui/tema/zy_colors.dart';
import '../../ui/tema/zy_text.dart';
import 'panel_status_fundamental.dart';
import 'susun_kpi.dart';

export 'susun_kpi.dart';

/// Tag "perkiraan" untuk angka dari Yahoo (teks, bukan warna saja).
const Widget tagPerkiraan = ZyTag(ZyTagVarian.info, label: 'PERKIRAAN');

/// Bar identitas dan enam angka kunci (DD89), tinggi 94. Saat kosong enam
/// kotak tetap tampil berisi "-".
class PanelKpi extends StatelessWidget {
  /// Membuat panel.
  const PanelKpi({
    required this.kode,
    required this.status,
    required this.snapshot,
    required this.harga,
    super.key,
  });

  /// Kode saham.
  final String kode;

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
        : teksAcuanHarga(harga!);
    final sumber = !tanpa && snapshot != null
        ? 'TTM · ${keteranganSumber(snapshot!.source, snapshot!.periodeKode, snapshot!.capturedAt)}'
        : null;
    final grid = Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final k in susunKpi(tanpa ? null : snapshot, harga))
          Expanded(child: _Kotak(k)),
      ],
    );
    return Container(
      height: 94,
      decoration: BoxDecoration(
        color: ZyColors.panel,
        border: Border.all(color: ZyColors.line),
        borderRadius: BorderRadius.circular(3),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // DD89: identitas. Nama perusahaan dan sektor belum ada di data.
          Container(
            width: 299,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            decoration: const BoxDecoration(
              border: Border(right: BorderSide(color: ZyColors.line)),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(kode, style: ZyText.judulIsi.copyWith(fontSize: 14)),
                if (sumber != null)
                  Text(
                    sumber,
                    key: const ValueKey('sumber-kpi'),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: ZyText.catatan.copyWith(color: ZyColors.textBright),
                  ),
                Text(
                  status == FreshnessStatus.kosong
                      ? pesanTanpaFundamental
                      : acuan,
                  key: const ValueKey('acuan-kpi'),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: ZyText.catatan,
                ),
              ],
            ),
          ),
          Expanded(
            child: status == FreshnessStatus.basi
                ? Opacity(opacity: 0.6, child: grid)
                : grid,
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                ZyStatusTag(status),
                if (!tanpa && (harga?.basi ?? false)) ...[
                  const SizedBox(height: 6),
                  const ZyTag(ZyTagVarian.basi, label: 'HARGA BASI'),
                ],
              ],
            ),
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
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14),
        decoration: const BoxDecoration(
          border: Border(right: BorderSide(color: ZyColors.rowLine)),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(kpi.label, maxLines: 1, style: ZyText.catatan),
            const SizedBox(height: 2),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                kpi.nilai,
                key: ValueKey('kpi-${kpi.label}'),
                maxLines: 1,
                softWrap: false,
                style: ZyText.hargaBesar.copyWith(fontSize: 20),
              ),
            ),
            if (kpi.perkiraan) tagPerkiraan,
            Tooltip(
              message: kpi.ket,
              child: Text(
                kpi.ket,
                maxLines: kpi.perkiraan ? 1 : 2,
                overflow: TextOverflow.ellipsis,
                style: ZyText.catatan.copyWith(
                  fontSize: 11,
                  color: ZyColors.mute,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
