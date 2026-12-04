/// Pembuat CSV jurnal swing (fungsi murni; penulisan berkas ada di
/// `lib/features/swing/`).
///
/// USULAN D5: data yang tidak ada ditulis sebagai SEL KOSONG, bukan "-".
/// Ini sengaja berbeda dari aturan d untuk layar: "-" di CSV membuat kolom
/// angka terbaca sebagai teks saat dibuka di spreadsheet.
///
/// Format mesin: titik desimal, minus ASCII, tanpa pemisah ribuan, tanggal
/// ISO `YYYY-MM-DD`, baris diakhiri CRLF (RFC 4180).
library;

import 'baris_jurnal.dart';

/// Kolom CSV, urut (USULAN di rangkuman).
const List<String> kolomCsvJurnal = [
  'tanggal_analisa',
  'kode',
  'arah',
  'keyakinan',
  'zona_entry_bawah',
  'zona_entry_atas',
  'sl',
  'tp1',
  'tp2',
  'status',
  'tanggal_status',
  'hari_bursa',
  'r',
];

/// Nama berkas ekspor untuk [hari] (tanggal ekspor).
String namaBerkasCsvJurnal(DateTime hari) =>
    'jurnal-swing-${_iso(hari)}.csv';

String _iso(DateTime? t) => t == null
    ? ''
    : '${t.year.toString().padLeft(4, '0')}-'
          '${t.month.toString().padLeft(2, '0')}-'
          '${t.day.toString().padLeft(2, '0')}';

String _angka(double? x) {
  if (x == null || !x.isFinite) return '';
  return x == x.roundToDouble() ? x.toStringAsFixed(0) : x.toString();
}

/// Sel teks: awalan `=`, `+`, `-`, `@` (juga tab dan CR) diberi tanda kutip
/// tunggal supaya tidak dijalankan sebagai rumus oleh spreadsheet.
String _teks(String? s) {
  if (s == null || s.isEmpty) return '';
  return RegExp(r'^[=+\-@\t\r]').hasMatch(s) ? "'$s" : s;
}

/// Kutip menurut RFC 4180 bila sel memuat koma, tanda kutip, atau baris baru.
String _kutip(String s) => RegExp('[,"\r\n]').hasMatch(s)
    ? '"${s.replaceAll('"', '""')}"'
    : s;

List<String> _sel(BarisJurnal b) => [
  _iso(b.tanggal),
  _teks(b.ticker),
  b.arah?.name ?? '',
  b.keyakinan?.toString() ?? '',
  _angka(b.zonaBawah),
  _angka(b.zonaAtas),
  _angka(b.sl),
  _angka(b.tp1),
  _angka(b.tp2),
  b.status?.teksDb ?? '',
  _iso(b.tanggalStatus),
  b.hari?.toString() ?? '',
  b.r == null ? '' : b.r!.toStringAsFixed(4),
];

/// CSV lengkap (baris judul lalu satu baris per [baris], urutan apa adanya).
String bangunCsvJurnal(Iterable<BarisJurnal> baris) {
  final hasil = StringBuffer()
    ..write(kolomCsvJurnal.join(','))
    ..write('\r\n');
  for (final b in baris) {
    hasil
      ..write(_sel(b).map(_kutip).join(','))
      ..write('\r\n');
  }
  return hasil.toString();
}
