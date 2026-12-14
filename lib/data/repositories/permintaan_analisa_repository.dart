/// Antrean analisa otomatis dari HP. Satu-satunya tulisan app HP ke server
/// (permintaan Ikhsan 14 Des 2026): menambah baris `permintaan_analisa`
/// (hanya kolom `ticker`), membatalkannya selagi antre, dan memanggil Edge
/// Function `analisa-swing` dengan sesi login. Pengecualian aturan b di
/// CLAUDE.md: PUTUSAN Ikhsan 14 Des 2026.
library;

import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/permintaan_analisa.dart';

/// Permintaan tidak terkirim; [pesan] boleh ditampilkan apa adanya.
class KirimGagal implements Exception {
  /// Membuat galat.
  const KirimGagal(this.pesan, {this.sudahBerjalan = false});

  /// Penjelasan untuk pengguna.
  final String pesan;

  /// Saham ini sudah punya permintaan aktif.
  final bool sudahBerjalan;

  @override
  String toString() => pesan;
}

/// Akses antrean.
abstract interface class PermintaanAnalisaRepository {
  /// Permintaan milik sendiri sejak [sejak], terbaru dulu.
  Future<List<PermintaanAnalisa>> terbaru(DateTime sejak);

  /// Mengantrekan [ticker] lalu membangunkan server; hasilnya id permintaan.
  /// Melempar [KirimGagal].
  Future<String> kirim(String ticker);

  /// Membatalkan permintaan yang masih antre; yang sudah berjalan dibiarkan.
  Future<void> batalkan(String id);
}

/// Antrean lewat Supabase.
class PermintaanAnalisaRepositoryLive implements PermintaanAnalisaRepository {
  /// Membuat repositori.
  const PermintaanAnalisaRepositoryLive(this._klien);

  final SupabaseClient _klien;

  static const Duration _batasWaktu = Duration(seconds: 30);

  @override
  Future<List<PermintaanAnalisa>> terbaru(DateTime sejak) async {
    final baris = await _klien
        .from('permintaan_analisa')
        .select(
          'id,ticker,status,tahap,dibuat,alasan,tanpa_kuota,durasi_ms,'
          'token_input,token_output,swing_analisa_id',
        )
        .gte('dibuat', sejak.toUtc().toIso8601String())
        .order('dibuat', ascending: false)
        .limit(300)
        .timeout(_batasWaktu);
    return [for (final b in baris) ?PermintaanAnalisa.dariJson(b)];
  }

  @override
  Future<String> kirim(String ticker) async {
    final String id;
    try {
      final baris = await _klien
          .from('permintaan_analisa')
          .insert({'ticker': ticker})
          .select('id')
          .single()
          .timeout(_batasWaktu);
      id = baris['id'] as String;
    } on PostgrestException catch (e) {
      // 23505 = indeks unik "satu permintaan aktif per saham".
      if (e.code == '23505') {
        throw KirimGagal(
          '$ticker sedang dianalisa. Tunggu hasilnya.',
          sudahBerjalan: true,
        );
      }
      // Pemicu batas harian di server.
      if (e.code == 'P0001') {
        throw const KirimGagal(
          'Batas harian sudah tercapai. Dibuka lagi besok 00.00 WIB.',
        );
      }
      throw const KirimGagal(
        'Server menolak permintaan. Tidak ada yang dikirim.',
      );
    } on Object {
      throw const KirimGagal(
        'Server tidak terjangkau. Cek koneksi, lalu coba lagi.',
      );
    }
    try {
      await _klien.functions
          .invoke('analisa-swing', body: {'id': id})
          .timeout(_batasWaktu);
    } on Object {
      // Belum pasti server menerima. Pembatalan hanya berlaku bila masih
      // antre, jadi permintaan yang sudah diambil server tidak terganggu.
      try {
        await batalkan(id);
      } on Object {
        // Penyapu server menandainya gagal tanpa memotong kuota.
      }
      throw const KirimGagal(
        'Server analisa belum bisa dipanggil. Cek daftar permintaan, lalu coba '
        'lagi bila tidak berjalan.',
      );
    }
    return id;
  }

  @override
  Future<void> batalkan(String id) async {
    await _klien
        .from('permintaan_analisa')
        .update({'status': 'batal'})
        .eq('id', id)
        .eq('status', 'antre')
        .timeout(_batasWaktu);
  }
}
