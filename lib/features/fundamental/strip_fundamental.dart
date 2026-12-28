import 'package:flutter/material.dart';

import '../../core/format/format_tanggal.dart';
import '../../core/status/freshness_status.dart';
import '../../data/models/fundamental_models.dart';
import '../../ui/komponen/zy_panel.dart';
import '../../ui/komponen/zy_status_tag.dart';
import '../../ui/tema/zy_text.dart';

/// Catatan terbuka 1 sampai 4, diringkas dari dokumen implementasi Detail
/// bagian 8 (berkas daftar field aslinya belum ada di repo).
const List<String> catatanTerbukaFundamental = [
  'DER dan dividen yang tampil "-" di terminal belum jelas nol atau kosong.',
  'Free float (Keystats) dan persentase publik (Profile) berbeda sumber.',
  'Angka terminal dibulatkan: laba dan pendapatan kuartal berupa perkiraan.',
  'Prosedur pengambilan data belum dijadwalkan.',
];

/// Arti tiap status pada halaman ini.
String artiStatusFundamental(FreshnessStatus s) => switch (s) {
  FreshnessStatus.segar => 'data lengkap dan baru',
  FreshnessStatus.sebagian => 'ada kolom inti yang belum terisi',
  FreshnessStatus.basi => 'Keystats > 14 hari atau Profile > 40 hari (USULAN)',
  FreshnessStatus.kosong => 'tidak ada data, ditulis -',
  FreshnessStatus.dimatikan => 'fitur dimatikan',
};

/// Umur data, mis. "3 hari lalu", "hari ini", atau "-".
String teksUmur(DateTime? diambil, DateTime sekarang) {
  if (diambil == null) return '-';
  final hari = sekarang.difference(diambil).inDays;
  return hari <= 0 ? 'hari ini' : '$hari hari lalu';
}

/// Strip bawah: periode, umur data, legenda status, catatan terbuka.
class StripFundamental extends StatelessWidget {
  /// Membuat strip.
  const StripFundamental({
    required this.data,
    required this.sekarang,
    super.key,
  });

  /// Data saham.
  final DataFundamental data;

  /// Waktu acuan umur.
  final DateTime sekarang;

  @override
  Widget build(BuildContext context) {
    final s = data.snapshot;
    final k = data.kepemilikan;
    final periode = s == null
        ? '-'
        : s.periodeLabel == null
        ? s.periodeKode
        : '${s.periodeLabel} (${s.periodeKode})';
    final asal = s?.perkiraan ?? false ? 'Yahoo' : 'Keystats';
    final bulan = k == null
        ? '-'
        : '${namaBulanSingkat(k.periodeBulan.month)} ${k.periodeBulan.year}';
    return ZyPanel(
      tinggiJudul: ZyPanel.tinggiJudulLaman,
      judul: 'Keterangan data',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Periode $asal: $periode · Profile: $bulan',
            key: const ValueKey('periode-fundamental'),
            style: ZyText.isiTabel,
          ),
          Text(
            'Umur data: $asal ${teksUmur(s?.capturedAt, sekarang)} · '
            'Profile ${teksUmur(k?.capturedAt, sekarang)} · '
            'Profile diperbarui di sumber ${formatTanggal(k?.tanggalUpdate)}',
            key: const ValueKey('umur-fundamental'),
            style: ZyText.isiTabel,
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 16,
            runSpacing: 4,
            children: [
              for (final st in FreshnessStatus.values)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    ZyStatusTag(st),
                    const SizedBox(width: 4),
                    Text(artiStatusFundamental(st), style: ZyText.catatan),
                  ],
                ),
            ],
          ),
          const SizedBox(height: 8),
          const Text('Catatan terbuka', style: ZyText.panelJudul),
          for (var i = 0; i < catatanTerbukaFundamental.length; i++)
            Text(
              '${i + 1}. ${catatanTerbukaFundamental[i]}',
              style: ZyText.catatan,
            ),
          const SizedBox(height: 4),
          const Text(
            'Edukatif, bukan saran investasi. Fundamental tidak dipakai dalam '
            'skor, rekomendasi, atau analisa swing.',
            style: ZyText.catatan,
          ),
        ],
      ),
    );
  }
}
