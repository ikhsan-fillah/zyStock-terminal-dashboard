/// Bahan dan pembangun payload insert `swing_analisa` untuk analisa B (G15).
/// Murni Dart: dapat diuji tanpa Supabase.
///
/// Satu-satunya tempat daftar kolom insert ditulis. Daftar ini harus sama
/// dengan `grant insert (...)` di
/// docs/2026-12-15/analisa-b/permintaan-skema-insert-swing-analisa-2026-12-15.md
/// (PUTUSAN Ikhsan 15 Des 2026 14.35 WIB).
library;

import '../istilah_swing.dart';
import 'konstanta_analisa_b.dart';

/// 15 kolom `swing_analisa` yang diberi hak insert untuk `authenticated`.
/// Kolom lain TIDAK boleh dikirim (G15).
const List<String> kolomInsertAnalisaB = [
  'ticker',
  'tanggal',
  'rule_version',
  'bias',
  'arah',
  'zona_bawah',
  'zona_atas',
  'sl',
  'tp1',
  'tp2',
  'keyakinan',
  'argumen',
  'syarat_batal',
  'level_batal',
  'menggantikan_id',
];

/// Kolom yang terisi default di database atau oleh cron, dan karena itu
/// dilarang dikirim app (G15): pemilik, kunci, waktu buat, dan hasil.
const List<String> kolomTerlarangInsertAnalisaB = [
  'user_id',
  'id',
  'created_at',
  'hasil',
];

/// Analisa B yang sudah lolos validasi (G14) dan siap disimpan. Hanya berisi
/// isi analisa; `rule_version` dan `menggantikan_id` ditentukan repositori,
/// bukan pemanggil.
class AnalisaBUntukSimpan {
  /// Membuat analisa untuk disimpan.
  const AnalisaBUntukSimpan({
    required this.ticker,
    required this.tanggalAcuan,
    required this.bias,
    required this.arah,
    required this.zonaBawah,
    required this.zonaAtas,
    required this.sl,
    required this.tp1,
    required this.tp2,
    required this.keyakinan,
    required this.argumen,
    required this.syaratBatal,
    this.levelBatal,
  });

  /// Kode saham, huruf besar.
  final String ticker;

  /// Tanggal bar acuan data (hari bursa), BUKAN tanggal hari ini (G15).
  /// Hanya bagian tahun, bulan, dan hari yang dipakai.
  final DateTime tanggalAcuan;

  /// Bias.
  final BiasSwing bias;

  /// Arah tren.
  final ArahSwing arah;

  /// Batas bawah zona entry.
  final double zonaBawah;

  /// Batas atas zona entry.
  final double zonaAtas;

  /// Stop loss.
  final double sl;

  /// Target 1.
  final double tp1;

  /// Target 2.
  final double tp2;

  /// Keyakinan 1 sampai 5.
  final int keyakinan;

  /// Dasar argumen.
  final List<ArgumenSwing> argumen;

  /// Syarat batal (teks).
  final String syaratBatal;

  /// Level penutupan pembatal, atau null.
  final double? levelBatal;
}

/// Teks bias di database (`naik`, `menunggu_konfirmasi`).
String teksBiasDatabase(BiasSwing bias) => switch (bias) {
  BiasSwing.naik => 'naik',
  BiasSwing.menungguKonfirmasi => 'menunggu_konfirmasi',
};

/// Tanggal `yyyy-MM-dd` dari tahun, bulan, dan hari [t] tanpa konversi zona.
String teksTanggalDatabase(DateTime t) =>
    '${t.year.toString().padLeft(4, '0')}-'
    '${t.month.toString().padLeft(2, '0')}-'
    '${t.day.toString().padLeft(2, '0')}';

/// Membangun payload insert: tepat [kolomInsertAnalisaB], tanpa
/// [kolomTerlarangInsertAnalisaB] (G15). `rule_version` selalu dari
/// [ruleVersionAnalisaB]; [menggantikanId] dari analisa terakhir milik
/// sendiri untuk saham itu (versi apa pun), atau null.
Map<String, Object?> payloadInsertAnalisaB(
  AnalisaBUntukSimpan a, {
  String? menggantikanId,
}) {
  // G15
  return {
    'ticker': a.ticker,
    'tanggal': teksTanggalDatabase(a.tanggalAcuan),
    'rule_version': ruleVersionAnalisaB,
    'bias': teksBiasDatabase(a.bias),
    'arah': a.arah.name,
    'zona_bawah': a.zonaBawah,
    'zona_atas': a.zonaAtas,
    'sl': a.sl,
    'tp1': a.tp1,
    'tp2': a.tp2,
    'keyakinan': a.keyakinan,
    'argumen': [
      for (final x in a.argumen) {'sumber': x.sumber.name, 'teks': x.teks},
    ],
    'syarat_batal': a.syaratBatal,
    'level_batal': a.levelBatal,
    'menggantikan_id': menggantikanId,
  };
}
