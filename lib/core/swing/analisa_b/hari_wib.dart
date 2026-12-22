/// Batas hari WIB untuk hitungan batas harian analisa B (G5). Murni Dart.
///
/// Hari dihitung di WIB (UTC+7 tetap, tanpa DST), bukan UTC dan bukan zona
/// perangkat, supaya batas 5 per hari tidak bergeser antara 00.00 sampai
/// 07.00 WIB.
library;

import 'konstanta_analisa_b.dart';

/// Awal hari WIB (00.00 WIB) yang memuat [sekarang], dinyatakan sebagai
/// waktu UTC (siap dikirim sebagai `timestamptz`). G5.
///
/// Contoh: 15 Des 2026 23.59 WIB (16.59 UTC) dan 15 Des 2026 00.00 WIB
/// (14 Des 17.00 UTC) sama-sama berawal di 14 Des 2026 17.00 UTC; 16 Des 2026
/// 00.00 WIB (15 Des 17.00 UTC) sudah hari berikutnya.
DateTime awalHariWib(DateTime sekarang) {
  // G5
  final wib = sekarang.toUtc().add(selisihWibAnalisaB);
  return DateTime.utc(
    wib.year,
    wib.month,
    wib.day,
  ).subtract(selisihWibAnalisaB);
}

/// Awal hari WIB berikutnya (batas atas eksklusif hari yang memuat
/// [sekarang]), dalam UTC. G5.
DateTime awalHariWibBerikutnya(DateTime sekarang) {
  // G5
  final awal = awalHariWib(sekarang);
  // Penambahan jam, bukan hari kalender: WIB tidak punya DST dan DateTime UTC
  // tidak punya anomali hari.
  return awal.add(const Duration(hours: 24));
}
