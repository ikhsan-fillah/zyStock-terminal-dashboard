/// Antrean "ke laptop" (PUTUSAN Ikhsan 18 Des 2026, `sql/020` di repo ML):
/// HP menambah baris `permintaan_laptop` (kolom `jenis` dan `ticker` saja) dan
/// membatalkannya; app desktop yang terbuka mengambil, memperbarui kemajuan,
/// dan menutupnya. Tidak ada delete. Pengecualian aturan b di CLAUDE.md.
library;

import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/permintaan_laptop.dart';

/// Permintaan tidak terkirim; [pesan] boleh ditampilkan apa adanya.
class KirimLaptopGagal implements Exception {
  /// Membuat galat.
  const KirimLaptopGagal(this.pesan, {this.sudahAda = false});

  /// Penjelasan untuk pengguna.
  final String pesan;

  /// Permintaan yang sama masih aktif.
  final bool sudahAda;

  @override
  String toString() => pesan;
}

/// Akses antrean.
abstract interface class PermintaanLaptopRepository {
  /// Permintaan milik sendiri sejak [sejak], terbaru dulu.
  Future<List<PermintaanLaptop>> terbaru(DateTime sejak);

  /// Mengantrekan permintaan; hasilnya id. [ticker] wajib untuk
  /// [JenisLaptop.b] dan harus null untuk [JenisLaptop.naik]. Melempar
  /// [KirimLaptopGagal].
  Future<String> kirim(JenisLaptop jenis, {String? ticker});

  /// Membatalkan permintaan yang masih antre atau menunggu pilihan. Hasilnya
  /// false bila statusnya sudah berubah (tidak ada baris yang berubah).
  Future<bool> batalkan(String id);

  /// Sisi laptop: mengambil permintaan [id] yang masih antre menjadi
  /// berjalan. False bila sudah diambil atau dibatalkan lebih dulu.
  Future<bool> ambil(String id);

  /// Sisi laptop: memperbarui tahap dan teks kemajuan permintaan berjalan.
  Future<void> lapor(String id, {TahapLaptop? tahap, String? kemajuan});

  /// Sisi laptop: menutup permintaan dengan [status] (menunggu pilihan,
  /// selesai, gagal, atau batal) beserta alasan dan jumlah hasil.
  Future<void> tutup(
    String id,
    StatusLaptop status, {
    String? alasan,
    int? jumlahLolos,
    int? jumlahTersimpan,
  });
}

/// Antrean lewat Supabase.
class PermintaanLaptopRepositoryLive implements PermintaanLaptopRepository {
  /// Membuat repositori.
  const PermintaanLaptopRepositoryLive(this._klien);

  final SupabaseClient _klien;

  static const Duration _batasWaktu = Duration(seconds: 30);

  @override
  Future<List<PermintaanLaptop>> terbaru(DateTime sejak) async {
    final baris = await _klien
        .from('permintaan_laptop')
        .select(
          'id,jenis,ticker,status,dibuat,mulai,selesai,tahap,kemajuan,alasan,'
          'jumlah_lolos,jumlah_tersimpan',
        )
        .gte('dibuat', sejak.toUtc().toIso8601String())
        .order('dibuat', ascending: false)
        .limit(300)
        .timeout(_batasWaktu);
    return [for (final b in baris) ?PermintaanLaptop.dariJson(b)];
  }

  @override
  Future<String> kirim(JenisLaptop jenis, {String? ticker}) async {
    assert((jenis == JenisLaptop.b) == (ticker != null));
    try {
      final baris = await _klien
          .from('permintaan_laptop')
          .insert({'jenis': jenis.name, 'ticker': ?ticker})
          .select('id')
          .single()
          .timeout(_batasWaktu);
      return baris['id'] as String;
    } on PostgrestException catch (e) {
      // Tabel belum ada (SQL 020 belum diterapkan) atau sesi habis.
      if (e.code == '42P01' || e.code == 'PGRST205') {
        throw const KirimLaptopGagal(
          'Antrean ke laptop belum aktif di server. Tidak ada yang dikirim.',
        );
      }
      if (e.code == '42501' || e.code == 'PGRST301') {
        throw const KirimLaptopGagal(
          'Sesi login habis. Masuk lagi, lalu coba lagi.',
        );
      }
      // 23505 = indeks unik "satu permintaan aktif per jenis (dan saham)".
      if (e.code == '23505') {
        throw KirimLaptopGagal(
          jenis == JenisLaptop.b
              ? '$ticker sudah diantrekan ke laptop. Tunggu hasilnya.'
              : 'Analisa naik tinggi sudah diantrekan ke laptop.',
          sudahAda: true,
        );
      }
      // Pemicu batas harian di server.
      if (e.code == 'P0001') {
        throw const KirimLaptopGagal(
          'Batas permintaan ke laptop hari ini sudah tercapai. '
          'Dibuka lagi besok 00.00 WIB.',
        );
      }
      throw const KirimLaptopGagal(
        'Server menolak permintaan. Tidak ada yang dikirim.',
      );
    } on Object {
      throw const KirimLaptopGagal(
        'Server tidak terjangkau. Cek koneksi, lalu coba lagi.',
      );
    }
  }

  @override
  Future<bool> batalkan(String id) async {
    final baris = await _klien
        .from('permintaan_laptop')
        .update({
          'status': 'batal',
          'selesai': DateTime.now().toUtc().toIso8601String(),
          'alasan': 'dibatalkan pengguna',
        })
        .eq('id', id)
        .inFilter('status', ['antre', 'menunggu_pilihan'])
        .select('id')
        .timeout(_batasWaktu);
    return baris.isNotEmpty;
  }

  @override
  Future<bool> ambil(String id) async {
    final baris = await _klien
        .from('permintaan_laptop')
        .update({
          'status': 'berjalan',
          'mulai': DateTime.now().toUtc().toIso8601String(),
        })
        .eq('id', id)
        .eq('status', 'antre')
        .select('id')
        .timeout(_batasWaktu);
    return baris.isNotEmpty;
  }

  @override
  Future<void> lapor(String id, {TahapLaptop? tahap, String? kemajuan}) async {
    final ubah = <String, Object>{
      if (tahap != null) 'tahap': kolomTahapLaptop(tahap),
      'kemajuan': ?_potong(kemajuan, 120),
    };
    if (ubah.isEmpty) return;
    await _klien
        .from('permintaan_laptop')
        .update(ubah)
        .eq('id', id)
        .inFilter('status', ['berjalan', 'menunggu_pilihan'])
        .timeout(_batasWaktu);
  }

  @override
  Future<void> tutup(
    String id,
    StatusLaptop status, {
    String? alasan,
    int? jumlahLolos,
    int? jumlahTersimpan,
  }) async {
    assert(
      status == StatusLaptop.menungguPilihan ||
          status == StatusLaptop.selesai ||
          status == StatusLaptop.gagal ||
          status == StatusLaptop.batal,
    );
    final berakhir = status != StatusLaptop.menungguPilihan;
    await _klien
        .from('permintaan_laptop')
        .update({
          'status': kolomStatusLaptop(status),
          if (berakhir) 'selesai': DateTime.now().toUtc().toIso8601String(),
          'alasan': ?_potong(alasan, 300),
          'jumlah_lolos': ?_jepit(jumlahLolos),
          'jumlah_tersimpan': ?_jepit(jumlahTersimpan),
        })
        .eq('id', id)
        .inFilter('status', ['berjalan', 'menunggu_pilihan'])
        .timeout(_batasWaktu);
  }

  /// Memotong teks sesuai `check (char_length(...) <= n)` di tabel.
  static String? _potong(String? teks, int n) =>
      teks == null || teks.length <= n ? teks : teks.substring(0, n);

  /// Menjepit angka ke rentang `check (between 0 and 5)` di tabel.
  static int? _jepit(int? n) => n?.clamp(0, 5);
}
