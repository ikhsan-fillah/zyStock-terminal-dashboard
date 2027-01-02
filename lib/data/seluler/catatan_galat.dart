/// Log galat lokal yang bisa disalin dari Pengaturan (R16).
///
/// Hanya waktu, tahap, dan jenis galat (plus kode server). Pesan galat sengaja
/// tidak ditulis: bisa memuat token, alamat, atau isi data.
library;

import 'dart:async';
import 'dart:io';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/seluler/waktu_wib.dart';

/// Log di satu berkas teks.
class CatatanGalat {
  /// Membuat log di [berkas].
  const CatatanGalat(this.berkas);

  /// Baris terbanyak yang disimpan.
  static const int maksBaris = 100;

  /// Berkas log.
  final File berkas;

  /// Jenis galat yang aman ditulis.
  static String jenis(Object galat) {
    String kode(String? k) =>
        k != null && RegExp(r'^[A-Za-z0-9_]{1,40}$').hasMatch(k) ? ' $k' : '';
    return switch (galat) {
      // Tanpa kode status: umumnya permintaan tidak sampai ke server.
      AuthRetryableFetchException(statusCode: null) => 'jaringan (auth)',
      AuthRetryableFetchException(:final statusCode) =>
        'server (auth)${kode(statusCode)}',
      AuthException(:final code) => 'auth${kode(code)}',
      PostgrestException(:final code) => 'server${kode(code)}',
      SocketException() => 'jaringan',
      TimeoutException() => 'waktu habis',
      FileSystemException() => 'berkas',
      FormatException() => 'format data',
      _ => 'galat lain',
    };
  }

  /// Mencatat [tahap] gagal. Tidak pernah melempar.
  void catat(String tahap, Object galat, {required DateTime waktu}) {
    try {
      final lama = baca().split('\n').where((b) => b.isNotEmpty).toList();
      lama.add('${tanggalJamWib(waktu)} | $tahap | ${jenis(galat)}');
      final awal = lama.length > maksBaris ? lama.length - maksBaris : 0;
      berkas.parent.createSync(recursive: true);
      berkas.writeAsStringSync('${lama.sublist(awal).join('\n')}\n');
    } on Object {
      // Log hanya pelengkap.
    }
  }

  /// Isi log, kosong bila belum ada.
  String baca() {
    try {
      return berkas.existsSync() ? berkas.readAsStringSync() : '';
    } on Object {
      return '';
    }
  }
}
