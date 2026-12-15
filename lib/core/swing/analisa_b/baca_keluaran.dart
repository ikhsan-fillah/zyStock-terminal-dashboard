/// Pembaca stdout `claude -p --output-format json` (G13). Murni Dart.
///
/// Hasilnya bertipe: [KeluaranSukses] (structured_output, pemakaian, biaya)
/// atau [KeluaranGagal] (penyebab, rincian). Gagal bila salah satu:
/// - kode keluar bukan 0;
/// - stdout bukan satu objek JSON;
/// - `is_error` true;
/// - `structured_output` null atau bukan objek (boleh diulang SEKALI oleh
///   pemanggil, lihat [KeluaranGagal.bolehUlang]; B3 yang mengulang).
///
/// PERLU DICEK (dua hal):
/// 1. Bentuk stdout asli. Kunci `mentah` di `contoh/hasil-uji/*.json` kosong,
///    jadi parser ini mengikuti bentuk yang terdokumentasi
///    (`type`, `subtype`, `is_error`, `result`, `structured_output`, `usage`,
///    `total_cost_usd`), bukan bukti stdout nyata.
/// 2. Pola pesan batas kuota atau rate limit belum punya contoh nyata. Pola
///    di [cocokBatasLangganan] sengaja longgar; salah tebak hanya mengubah
///    penyebab yang ditampilkan, tidak pernah membuat hasil yang gagal jadi
///    sukses.
library;

import 'dart:convert';

import 'penyebab_gagal.dart';

/// Pemakaian token dari kunci `usage` (null bila kunci tidak ada).
class PemakaianClaudeB {
  /// Membuat pemakaian.
  const PemakaianClaudeB({
    this.inputTokens,
    this.outputTokens,
    this.cacheCreationInputTokens,
    this.cacheReadInputTokens,
  });

  /// Token masukan biasa.
  final int? inputTokens;

  /// Token keluaran.
  final int? outputTokens;

  /// Token pembuatan cache.
  final int? cacheCreationInputTokens;

  /// Token baca cache.
  final int? cacheReadInputTokens;

  /// Jumlah semua token masukan yang diketahui; null bila tidak ada satu pun.
  int? get totalMasuk {
    final bagian = [
      inputTokens,
      cacheCreationInputTokens,
      cacheReadInputTokens,
    ].whereType<int>();
    return bagian.isEmpty ? null : bagian.reduce((a, b) => a + b);
  }
}

/// Hasil [bacaKeluaranClaude].
sealed class HasilKeluaranClaude {
  const HasilKeluaranClaude();
}

/// Claude selesai dan memberi `structured_output` objek.
final class KeluaranSukses extends HasilKeluaranClaude {
  /// Membuat hasil sukses.
  const KeluaranSukses({
    required this.structuredOutput,
    this.usage,
    this.biayaUsd,
    this.teksResult,
  });

  /// Objek hasil analisa (belum divalidasi; lihat `validasiHasilB`).
  final Map<String, dynamic> structuredOutput;

  /// Pemakaian token, bila ada.
  final PemakaianClaudeB? usage;

  /// `total_cost_usd` (perkiraan Claude Code; di langganan tidak ditagih),
  /// bila ada. Null = tidak ada, bukan 0 (aturan d).
  final double? biayaUsd;

  /// Teks `result`, bila ada.
  final String? teksResult;
}

/// Claude gagal atau hasilnya tidak bisa dipakai.
final class KeluaranGagal extends HasilKeluaranClaude {
  /// Membuat hasil gagal.
  const KeluaranGagal({
    required this.penyebab,
    required this.rincian,
    this.bolehUlang = false,
  });

  /// Penyebab untuk tampilan.
  final PenyebabGagal penyebab;

  /// Rincian teknis singkat untuk log (bukan untuk pengguna).
  final String rincian;

  /// True bila `structured_output` kosong pada jalan yang selesai normal:
  /// G13 mengizinkan SATU kali ulang dengan flag G8 yang sama.
  final bool bolehUlang;

  @override
  String toString() => 'KeluaranGagal($penyebab, $rincian)';
}

final RegExp _polaBatasLangganan = RegExp(
  r'\blimits?\b|\brate\b|\bquota\b|\b429\b|usage[ _-]?limit|'
  r'rate[ _-]?limit|too many requests|resets? (at|in)\b',
  caseSensitive: false,
);

final RegExp _polaBelumLogin = RegExp(
  r'not logged in|please run /login|run /login|invalid api key|'
  r'authentication[_ ]error|oauth token has expired|\b401\b',
  caseSensitive: false,
);

/// Apakah [teks] terlihat seperti pesan batas kuota atau rate limit
/// (kecocokan longgar, PERLU DICEK).
bool cocokBatasLangganan(String teks) => _polaBatasLangganan.hasMatch(teks);

/// Apakah [teks] terlihat seperti pesan belum login (PERLU DICEK).
bool cocokBelumLogin(String teks) => _polaBelumLogin.hasMatch(teks);

/// Membaca hasil satu proses `claude`. [stdout] teks mentah, [kodeKeluar] kode
/// keluar proses, [stderr] opsional (hanya untuk mencocokkan pesan galat).
HasilKeluaranClaude bacaKeluaranClaude({
  required int kodeKeluar,
  required String stdout,
  String stderr = '',
}) {
  // G13
  Object? decoded;
  var jsonRusak = false;
  final bersih = stdout.trim().replaceFirst('﻿', '');
  if (bersih.isNotEmpty) {
    try {
      decoded = jsonDecode(bersih);
    } on FormatException {
      jsonRusak = true;
    }
  }
  final peta = decoded is Map<String, dynamic> ? decoded : null;
  final teksResult = peta?['result'] is String
      ? peta!['result'] as String
      : null;

  KeluaranGagal gagal(String rincian, {bool bolehUlang = false}) {
    final gabungan =
        '${teksResult ?? ''}\n$stderr\n${peta == null ? stdout : ''}';
    final PenyebabGagal penyebab;
    if (cocokBatasLangganan(gabungan)) {
      penyebab = PenyebabGagal.langganan;
    } else if (cocokBelumLogin(gabungan)) {
      penyebab = PenyebabGagal.login;
    } else {
      // Penyebab umum untuk semua galat lain.
      penyebab = PenyebabGagal.periksa;
    }
    return KeluaranGagal(
      penyebab: penyebab,
      rincian: rincian,
      bolehUlang: bolehUlang && penyebab == PenyebabGagal.periksa,
    );
  }

  if (kodeKeluar != 0) {
    return gagal('Kode keluar $kodeKeluar.');
  }
  if (bersih.isEmpty) return gagal('stdout kosong.');
  if (jsonRusak) return gagal('stdout bukan JSON yang valid.');
  if (peta == null) return gagal('stdout bukan objek JSON.');
  if (peta['is_error'] == true) {
    return gagal('is_error true (subtype: ${peta['subtype']}).');
  }
  final so = peta['structured_output'];
  if (so == null) {
    return gagal('structured_output kosong.', bolehUlang: true);
  }
  if (so is! Map<String, dynamic>) {
    return gagal('structured_output bukan objek.');
  }
  return KeluaranSukses(
    structuredOutput: so,
    usage: _bacaUsage(peta['usage']),
    biayaUsd: _angka(peta['total_cost_usd']),
    teksResult: teksResult,
  );
}

PemakaianClaudeB? _bacaUsage(Object? usage) {
  if (usage is! Map) return null;
  int? bulat(String k) {
    final v = usage[k];
    return v is num && v.isFinite ? v.toInt() : null;
  }

  return PemakaianClaudeB(
    inputTokens: bulat('input_tokens'),
    outputTokens: bulat('output_tokens'),
    cacheCreationInputTokens: bulat('cache_creation_input_tokens'),
    cacheReadInputTokens: bulat('cache_read_input_tokens'),
  );
}

double? _angka(Object? v) => v is num && v.isFinite ? v.toDouble() : null;
