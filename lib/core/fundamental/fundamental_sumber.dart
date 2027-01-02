/// Sumber angka fundamental (kolom `source`). Murni Dart.
///
/// PUTUSAN Ikhsan 22 Des 2026: saham `broker_collect` diisi dari Stockbit, saham
/// lain dari Yahoo dan wajib ditandai "perkiraan".
library;

import '../format/format_tanggal.dart';

/// Nilai `source` baris Stockbit (Keystats).
const String sumberStockbit = 'stockbit-keystats';

/// Nilai `source` baris Yahoo dari laporan USD yang dikonversi ke rupiah.
const String sumberYahooKurs = 'yahoo-timeseries-kurs';

/// Sumber berawalan `yahoo` adalah perkiraan.
bool sumberPerkiraan(String? source) => source?.startsWith('yahoo') ?? false;

/// "Stockbit", "Yahoo", atau nilai aslinya; "-" bila tidak ada.
String namaSumber(String? source) {
  if (source == null || source.isEmpty) return '-';
  if (source.startsWith('stockbit')) return 'Stockbit';
  return sumberPerkiraan(source) ? 'Yahoo' : source;
}

/// Tanggal pengambilan menurut WIB (UTC+7), mis. "22 Des 2026"; "-" bila null.
String tanggalAmbil(DateTime? diambil) =>
    formatTanggal(diambil?.toUtc().add(const Duration(hours: 7)));

/// Mis. "Yahoo · 2026-Q3 · diambil 22 Des 2026".
String keteranganSumber(String? source, String periode, DateTime? diambil) => [
  namaSumber(source),
  periode,
  'diambil ${tanggalAmbil(diambil)}',
  if (source == sumberYahooKurs) 'dikonversi kurs',
].join(' · ');
