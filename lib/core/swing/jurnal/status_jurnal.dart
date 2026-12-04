/// Status panel Jurnal dengan lima nilai [FreshnessStatus] (aturan e).
/// Murni Dart.
library;

import '../../status/freshness_status.dart';
import '../status_sentuh.dart';
import 'baris_jurnal.dart';

/// Apakah [b] punya status yang diketahui.
bool punyaStatus(BarisJurnal b) =>
    b.status != null && b.status != StatusSentuh.tidakDikenal;

/// Status panel Jurnal, urut prioritas:
/// - [dimatikan] (tidak ada pemicu live saat ini);
/// - kosong: tidak ada analisa;
/// - basi: [evaluasiBasi], yaitu evaluasi terakhir tertinggal lebih dari satu
///   hari bursa;
/// - sebagian: ada analisa tanpa status yang diketahui;
/// - segar: selain itu.
FreshnessStatus statusPanelJurnal({
  required Iterable<BarisJurnal> baris,
  required bool evaluasiBasi,
  bool dimatikan = false,
}) {
  if (dimatikan) return FreshnessStatus.dimatikan;
  if (baris.isEmpty) return FreshnessStatus.kosong;
  if (evaluasiBasi) return FreshnessStatus.basi;
  return baris.every(punyaStatus)
      ? FreshnessStatus.segar
      : FreshnessStatus.sebagian;
}
