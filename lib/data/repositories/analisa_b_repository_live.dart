import 'dart:async';
import 'dart:io';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/swing/analisa_b/hari_wib.dart';
import '../../core/swing/analisa_b/konstanta_analisa_b.dart';
import '../../core/swing/analisa_b/payload_simpan_analisa_b.dart';
import 'analisa_b_repository.dart';

/// Implementasi live [AnalisaBRepository].
///
/// PENGECUALIAN ATURAN b (CLAUDE.md): berkas ini satu-satunya yang boleh
/// `insert` ke `swing_analisa` (PUTUSAN Ikhsan 15 Des 2026 13.39 WIB; SQL hak
/// insert 14.35 WIB, dijalankan di repo ML). Tes
/// `test/kebijakan/hanya_membaca_test.dart` mengunci jalur berkas ini.
/// Tidak ada update, delete, upsert, atau rpc. Pembacaan memakai kolom
/// eksplisit; RLS (`swing_analisa_baca_sendiri`) membatasi ke baris milik
/// pengguna yang login.
class AnalisaBRepositoryLive implements AnalisaBRepository {
  /// Membuat repositori dari [_klien]. [sekarang] (bawaan jam sistem) untuk
  /// tes.
  AnalisaBRepositoryLive(this._klien, {DateTime Function()? sekarang})
    : _sekarang = sekarang ?? DateTime.now;

  final SupabaseClient _klien;
  final DateTime Function() _sekarang;

  static const Duration _batasWaktu = Duration(seconds: 30);

  /// Batas atas baris yang dibaca untuk hitungan harian (jauh di atas batas
  /// harian, hanya pengaman).
  static const int _batasBaca = 1000;

  @override
  Future<bool> adaAnalisaB(String ticker, DateTime tanggalAcuan) async {
    // G3
    final baris = await _klien
        .from('swing_analisa')
        .select('id')
        .eq('ticker', ticker)
        .eq('tanggal', teksTanggalDatabase(tanggalAcuan))
        .inFilter('rule_version', ruleVersionCliAnalisaB.toList())
        .limit(1)
        .timeout(_batasWaktu);
    return baris.isNotEmpty;
  }

  @override
  Future<int> jumlahAnalisaBHariIni() async {
    // G5: hari WIB dari `created_at` (timestamptz), dikirim sebagai UTC.
    final sekarang = _sekarang();
    final baris = await _klien
        .from('swing_analisa')
        .select('id')
        .inFilter('rule_version', ruleVersionCliAnalisaB.toList())
        .gte('created_at', awalHariWib(sekarang).toIso8601String())
        .lt('created_at', awalHariWibBerikutnya(sekarang).toIso8601String())
        .limit(_batasBaca)
        .timeout(_batasWaktu);
    return baris.length;
  }

  @override
  Future<String?> analisaTerakhir(String ticker) async {
    // G15: versi apa pun, tanggal terbaru dulu, lalu yang dibuat paling akhir.
    final baris = await _klien
        .from('swing_analisa')
        .select('id')
        .eq('ticker', ticker)
        .order('tanggal', ascending: false)
        .order('created_at', ascending: false)
        .limit(1)
        .timeout(_batasWaktu);
    if (baris.isEmpty) return null;
    final id = baris.first['id'];
    return id is String ? id : null;
  }

  @override
  Future<HasilSimpanAnalisaB> simpanAnalisaB(
    AnalisaBUntukSimpan analisa, {
    bool Function()? dibatalkan,
  }) async {
    try {
      final menggantikan = await analisaTerakhir(analisa.ticker);
      // G15: hanya 15 kolom berhak; tanpa user_id, id, created_at, hasil.
      final payload = payloadInsertAnalisaB(
        analisa,
        menggantikanId: menggantikan,
      );
      // G12: pemeriksaan terakhir; tidak ada pembacaan lagi sebelum insert.
      if (dibatalkan?.call() ?? false) throw const SimpanAnalisaBDibatalkan();
      // Tanpa .select(): tidak meminta baris kembali, cukup insert.
      await _klien.from('swing_analisa').insert(payload).timeout(_batasWaktu);
      return HasilSimpanAnalisaB(menggantikanId: menggantikan);
    } on SimpanAnalisaBDibatalkan {
      rethrow;
    } on GalatSimpanAnalisaB {
      rethrow;
    } catch (e) {
      throw petaGalatSimpan(e);
    }
  }

  /// Memetakan galat apa pun saat menyimpan menjadi [GalatSimpanAnalisaB]
  /// (G15): 23505 menjadi [SudahAdaAnalisaB], 42501 menjadi
  /// [IzinBelumTerpasangAnalisaB], sisanya [GalatUmumAnalisaB].
  static GalatSimpanAnalisaB petaGalatSimpan(Object galat) {
    if (galat is GalatSimpanAnalisaB) return galat;
    if (galat is PostgrestException) {
      return switch (galat.code) {
        '23505' => SudahAdaAnalisaB(penyebab: galat),
        '42501' => IzinBelumTerpasangAnalisaB(penyebab: galat),
        final kode => GalatUmumAnalisaB(
          'Database menolak penyimpanan${kode == null ? '' : ' (kode $kode)'}.',
          penyebab: galat,
        ),
      };
    }
    if (galat is AuthException) {
      return GalatUmumAnalisaB(
        'Sesi login bermasalah. Masuk ulang lalu coba lagi.',
        penyebab: galat,
      );
    }
    if (galat is SocketException || galat is TimeoutException) {
      return GalatUmumAnalisaB(
        'Tidak bisa menghubungi server. Periksa koneksi internet lalu coba '
        'lagi.',
        penyebab: galat,
      );
    }
    return GalatUmumAnalisaB(
      'Terjadi galat saat menyimpan analisa (${galat.runtimeType}).',
      penyebab: galat,
    );
  }
}
