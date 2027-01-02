/// Ketepatan waktu notifikasi jam bursa (MX5). Dart murni.
library;

/// Satu catatan: waktu server mengolah putaran dan waktu tampil (UTC).
typedef CatatanTepat = ({DateTime diolah, DateTime tampil});

/// MX5. Catatan lebih tua dari ini dibuang.
const Duration umurCatatanTepat = Duration(days: 7);

String teksCatatanTepat(CatatanTepat c) =>
    '${c.diolah.toUtc().toIso8601String()}|'
    '${c.tampil.toUtc().toIso8601String()}';

/// Null bila isinya rusak.
CatatanTepat? catatanTepatDari(String teks) {
  final bagian = teks.split('|');
  if (bagian.length != 2) return null;
  final a = DateTime.tryParse(bagian[0]);
  final b = DateTime.tryParse(bagian[1]);
  return a == null || b == null ? null : (diolah: a, tampil: b);
}

/// Yang masih dalam 7 hari terakhir.
List<CatatanTepat> catatanTepatBaru(
  Iterable<CatatanTepat> semua,
  DateTime sekarang,
) => [
  for (final c in semua)
    if (sekarang.difference(c.tampil) <= umurCatatanTepat) c,
];

/// Median dan terlama dalam menit; null bila belum ada yang bisa diukur.
/// Selisih negatif (jam HP meleset) dibuang.
({int median, int terlama})? ketepatanNotifikasi(
  Iterable<CatatanTepat> semua,
  DateTime sekarang,
) {
  final menit = [
    for (final c in catatanTepatBaru(semua, sekarang))
      if (!c.tampil.isBefore(c.diolah)) c.tampil.difference(c.diolah).inMinutes,
  ]..sort();
  if (menit.isEmpty) return null;
  final t = menit.length ~/ 2;
  final median = menit.length.isOdd
      ? menit[t]
      : ((menit[t - 1] + menit[t]) / 2).round();
  return (median: median, terlama: menit.last);
}
