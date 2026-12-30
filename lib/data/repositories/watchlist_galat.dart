import 'dart:async';
import 'dart:io';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/watchlist/riwayat.dart';

/// Galat penulisan watchlist dengan pesan Indonesia yang siap ditampilkan.
/// Penyebab asli disimpan di [penyebab], tidak ditelan.
class WatchlistGalat implements Exception {
  /// Membuat galat dengan [pesan].
  const WatchlistGalat(this.pesan, {this.penyebab});

  /// Mengubah galat apa pun menjadi [WatchlistGalat] berpesan Indonesia.
  factory WatchlistGalat.dari(Object galat) {
    if (galat is WatchlistGalat) return galat;
    if (galat is PostgrestException) {
      final kode = galat.code;
      if (kode == '42501') {
        return WatchlistGalat(
          'Database menolak penulisan (izin RLS, kode 42501). Akun ini belum '
          'boleh mengubah watchlist.',
          penyebab: galat,
        );
      }
      // WL4. Pemicu `watchlist_batas_broker` (SQL 028).
      if (kode == '23514') {
        return WatchlistGalat(pesanBatasB, penyebab: galat);
      }
      if (kode == 'PGRST301' || galat.message.contains('JWT')) {
        return WatchlistGalat(
          'Sesi login berakhir. Masuk ulang lalu coba lagi.',
          penyebab: galat,
        );
      }
      return WatchlistGalat(
        'Database menolak permintaan${kode == null ? '' : ' (kode $kode)'}.',
        penyebab: galat,
      );
    }
    if (galat is AuthException) {
      return WatchlistGalat(
        'Sesi login bermasalah. Masuk ulang lalu coba lagi.',
        penyebab: galat,
      );
    }
    if (galat is SocketException || galat is TimeoutException) {
      return WatchlistGalat(
        'Tidak bisa menghubungi server. Periksa koneksi internet lalu coba '
        'lagi.',
        penyebab: galat,
      );
    }
    return WatchlistGalat(
      'Terjadi galat saat mengakses watchlist (${galat.runtimeType}). Coba '
      'lagi.',
      penyebab: galat,
    );
  }

  /// Pesan untuk pengguna.
  final String pesan;

  /// Galat asli, bila ada.
  final Object? penyebab;

  @override
  String toString() => 'WatchlistGalat: $pesan';
}
