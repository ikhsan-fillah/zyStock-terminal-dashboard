/// Broker flow: status panel dan keterangan cakupan (D3). Murni Dart.
library;

import '../../format/format_angka.dart';
import '../../status/freshness_status.dart';
import '../../chart/label_sumbu.dart';
import 'seri_flow.dart';

/// Apakah hari [h] punya data broker sama sekali.
bool _adaData(HariFlow h) => h.lengkap || h.net.isNotEmpty;

/// Status panel dari seri: `kosong` bila tidak ada satu hari pun berdata,
/// `basi` bila hari terbaru tidak berdata, `sebagian` bila ada hari tidak
/// lengkap, selain itu `segar`.
FreshnessStatus statusFlow(SeriBrokerFlow seri) {
  if (!seri.hari.any(_adaData)) return FreshnessStatus.kosong;
  if (!_adaData(seri.hari.last)) return FreshnessStatus.basi;
  if (seri.hari.any((h) => !h.lengkap)) return FreshnessStatus.sebagian;
  return FreshnessStatus.segar;
}

/// Keterangan di header panel:
/// - segar: `15 hari · 28 Okt – 17 Nov`;
/// - sebagian: `13 dari 15 hari terambil`;
/// - basi: `terakhir 13 Nov · 13 dari 15 hari`;
/// - kosong: "-".
String keteranganFlow(SeriBrokerFlow seri) {
  final c = seri.cakupan;
  switch (statusFlow(seri)) {
    case FreshnessStatus.segar:
      return '${c.total} hari · ${labelTanggalSumbu(seri.hari.first.tanggal)}'
          ' – ${labelTanggalSumbu(seri.hari.last.tanggal)}';
    case FreshnessStatus.sebagian:
      return '${c.terisi} dari ${c.total} hari terambil';
    case FreshnessStatus.basi:
      final akhir = seri.hari.lastWhere(_adaData).tanggal;
      return 'terakhir ${labelTanggalSumbu(akhir)} · '
          '${c.terisi} dari ${c.total} hari';
    case FreshnessStatus.kosong:
    case FreshnessStatus.dimatikan:
      return teksKosong;
  }
}
