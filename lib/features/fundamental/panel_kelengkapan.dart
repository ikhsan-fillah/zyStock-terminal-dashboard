/// Panel kelengkapan laporan (DD89): kuartal yang tersedia dan umur data.
library;

import 'package:flutter/material.dart';

import '../../core/format/format_angka.dart';
import '../../core/format/format_ringkas.dart';
import '../../core/format/format_tanggal.dart';
import '../../core/status/freshness_status.dart';
import '../../data/models/fundamental_models.dart';
import '../../ui/komponen/zy_panel.dart';
import '../../ui/komponen/zy_status_tag.dart';
import '../../ui/tema/zy_colors.dart';
import '../../ui/tema/zy_text.dart';
import 'strip_fundamental.dart' show teksUmur;

/// Kuartal yang tersedia, sumber dan umur data. Yang tidak ada ditulis "-".
class PanelKelengkapan extends StatelessWidget {
  /// Membuat panel.
  const PanelKelengkapan({
    required this.status,
    required this.statusProfile,
    required this.data,
    required this.sekarang,
    super.key,
  });

  /// Status Keystats.
  final FreshnessStatus status;

  /// Status Profile.
  final FreshnessStatus statusProfile;

  /// Data saham.
  final DataFundamental data;

  /// Waktu acuan umur.
  final DateTime sekarang;

  @override
  Widget build(BuildContext context) {
    final s = data.snapshot;
    final k = data.kepemilikan;
    final asal = s?.perkiraan ?? false ? 'Yahoo' : 'Keystats';
    final semua = data.kuartal;
    final kuartal = semua.length > 8 ? semua.sublist(semua.length - 8) : semua;
    return ZyPanel(
      tinggiJudul: ZyPanel.tinggiJudulLaman,
      judul: 'Kelengkapan laporan',
      aksi: ZyStatusTag(status),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text('Laba per kuartal yang tersedia', style: ZyText.catatan),
          const SizedBox(height: 4),
          if (kuartal.isEmpty)
            const Text(teksKosong, style: ZyText.isiTabelAngka)
          else
            Row(
              children: [
                for (final (i, q) in kuartal.indexed) ...[
                  if (i > 0) const SizedBox(width: 6),
                  Expanded(child: _KotakKuartal(q)),
                ],
              ],
            ),
          const SizedBox(height: 8),
          _Sumber(
            judul: '$asal (per kuartal)',
            isi: s == null
                ? teksKosong
                : '${s.periodeLabel ?? s.periodeKode}, diambil '
                      '${formatTanggal(s.capturedAt)}',
            status: status,
          ),
          _Sumber(
            judul: 'Profile (bulanan)',
            isi: k == null
                ? teksKosong
                : 'diperbarui ${formatTanggal(k.tanggalUpdate)}',
            status: statusProfile,
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: _Umur('Umur $asal', teksUmur(s?.capturedAt, sekarang)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _Umur('Umur Profile', teksUmur(k?.capturedAt, sekarang)),
              ),
            ],
          ),
          const SizedBox(height: 8),
          const Text(
            'Angka tidak diganti sampai laporan atau profil baru masuk.',
            style: ZyText.catatan,
          ),
        ],
      ),
    );
  }
}

class _KotakKuartal extends StatelessWidget {
  const _KotakKuartal(this.q);

  final KuartalLaba q;

  @override
  Widget build(BuildContext context) {
    final m = RegExp(r'^\d{2}(\d{2})-(Q\d)$').firstMatch(q.periodeKode);
    final nama = m == null ? q.periodeKode : '${m.group(2)} ${m.group(1)}';
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 2),
      decoration: BoxDecoration(
        color: ZyColors.rowSel,
        border: Border.all(color: ZyColors.accent),
        borderRadius: BorderRadius.circular(3),
      ),
      child: Column(
        children: [
          Text(nama, maxLines: 1, style: ZyText.catatan.copyWith(fontSize: 11)),
          const SizedBox(height: 8),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              teksRingkas(q.labaBersih),
              style: ZyText.isiTabelAngka.copyWith(fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}

class _Sumber extends StatelessWidget {
  const _Sumber({required this.judul, required this.isi, required this.status});

  final String judul;
  final String isi;
  final FreshnessStatus status;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(vertical: 4),
    decoration: const BoxDecoration(
      border: Border(top: BorderSide(color: ZyColors.rowLine)),
    ),
    child: Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(judul, style: ZyText.isiTabel),
              Text(
                isi,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: ZyText.catatan,
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        ZyStatusTag(status),
      ],
    ),
  );
}

class _Umur extends StatelessWidget {
  const _Umur(this.label, this.nilai);

  final String label;
  final String nilai;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
    decoration: BoxDecoration(
      border: Border.all(color: ZyColors.line),
      borderRadius: BorderRadius.circular(3),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, maxLines: 1, style: ZyText.catatan),
        Text(
          nilai,
          maxLines: 1,
          style: ZyText.hargaBesar.copyWith(fontSize: 16),
        ),
      ],
    ),
  );
}
