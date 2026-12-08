/// Broker flow: status panel dan keterangan cakupan (D3). Murni Dart.
library;

import '../../format/format_angka.dart';
import '../../status/freshness_status.dart';
import '../../chart/label_sumbu.dart';
import 'seri_flow.dart';

/// Peringatan keterbatasan klasifikasi (dokumen implementasi-tab-broker 4.3).
const String catatanKelompokFlow =
    'Big dan Ritel hanya dari broker terklasifikasi, jadi bukan net seluruh '
    'pasar.';

/// Keterangan bila ada hari yang barisnya kurang.
const String catatanBarisTertangkap = 'Hari tak penuh: baris tertangkap saja';

/// Status panel dari seri: `kosong` bila tidak ada satu hari pun berdata,
/// `basi` bila hari terbaru tidak berdata, `sebagian` bila ada hari tidak
/// lengkap, selain itu `segar`.
FreshnessStatus statusFlow(SeriBrokerFlow seri) {
  if (!seri.hari.any((h) => h.adaData)) return FreshnessStatus.kosong;
  if (!seri.hari.last.adaData) return FreshnessStatus.basi;
  if (seri.hari.any((h) => !h.lengkap)) return FreshnessStatus.sebagian;
  return FreshnessStatus.segar;
}

/// Keterangan di header panel:
/// - segar: `15 hari · 28 Okt – 17 Nov`;
/// - sebagian: `13 dari 15 hari terambil`; bila ada hari berdata yang
///   barisnya kurang, `13 dari 15 hari · 2 tak penuh` (pendek supaya muat di
///   panel 600 px);
/// - basi: `terakhir 13 Nov · 13 dari 15 hari`;
/// - kosong: "-".
String keteranganFlow(SeriBrokerFlow seri) {
  final c = seri.cakupan;
  switch (statusFlow(seri)) {
    case FreshnessStatus.segar:
      return '${c.total} hari · ${labelTanggalSumbu(seri.hari.first.tanggal)}'
          ' – ${labelTanggalSumbu(seri.hari.last.tanggal)}';
    case FreshnessStatus.sebagian:
      final kurang = seri.hariTidakPenuh;
      final dasar = '${c.terisi} dari ${c.total} hari';
      return kurang > 0 ? '$dasar · $kurang tak penuh' : '$dasar terambil';
    case FreshnessStatus.basi:
      final akhir = seri.hari.lastWhere((h) => h.adaData).tanggal;
      return 'terakhir ${labelTanggalSumbu(akhir)} · '
          '${c.terisi} dari ${c.total} hari';
    case FreshnessStatus.kosong:
    case FreshnessStatus.dimatikan:
      return teksKosong;
  }
}
