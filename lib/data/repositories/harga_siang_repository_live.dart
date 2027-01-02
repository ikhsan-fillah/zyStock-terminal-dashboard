import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/harga_siang.dart';
import '../models/json_helper.dart';
import '../supabase/ambil_berhalaman.dart';
import 'harga_siang_repository.dart';
import 'harian_saham_repository_live.dart';

/// SELECT baca-saja ke `harga_siang`, `harga_siang_potret`,
/// `harga_siang_putaran` (sql/031, 032) dan `kekuatan_harian` (sql/029).
class HargaSiangRepositoryLive implements HargaSiangRepository {
  const HargaSiangRepositoryLive(this._klien);

  final SupabaseClient _klien;

  static const String tabelPeringkat = 'kekuatan_harian';

  /// Null bila tabelnya belum ada.
  Future<T?> _baca<T>(Future<T> Function() baca) async {
    try {
      return await baca();
    } on PostgrestException catch (e) {
      if (HarianSahamRepositoryLive.tabelBelumAda(e)) return null;
      rethrow;
    }
  }

  @override
  Future<List<PutaranSiang>?> putaranSejak(DateTime awal) => _baca(() async {
    final baris = await ambilBerhalaman(
      (dari, sampai) => _klien
          .from(PutaranSiang.tabel)
          .select(PutaranSiang.kolomSelect)
          .gte('dikirim', awal.toUtc().toIso8601String())
          .order('id', ascending: true)
          .range(dari, sampai),
    );
    return [for (final b in baris) PutaranSiang.fromJson(b)];
  });

  @override
  Future<PutaranSiang?> putaranTerakhir() =>
      _baca<PutaranSiang?>(() async {
    final baris = await _klien
        .from(PutaranSiang.tabel)
        .select(PutaranSiang.kolomSelect)
        .not('diolah', 'is', null)
        .order('id', ascending: false)
        .limit(1);
    return baris.isEmpty ? null : PutaranSiang.fromJson(baris.first);
  });

  @override
  Future<List<HargaSiang>> harga() async =>
      await _baca(() async {
        final baris = await ambilBerhalaman(
          (dari, sampai) => _klien
              .from(HargaSiang.tabel)
              .select(HargaSiang.kolomSelect)
              .order('kode', ascending: true)
              .range(dari, sampai),
        );
        return [for (final b in baris) HargaSiang.fromJson(b)];
      }) ??
      const [];

  @override
  Future<List<PotretSiang>> potret(
    String kode, {
    required DateTime sesudah,
  }) async =>
      await _baca(() async {
        final baris = await ambilBerhalaman(
          (dari, sampai) => _klien
              .from(PotretSiang.tabel)
              .select(PotretSiang.kolomSelect)
              .eq('kode', kode)
              .gt('waktu_harga', sesudah.toUtc().toIso8601String())
              .order('waktu_harga', ascending: true)
              .range(dari, sampai),
        );
        return [for (final b in baris) PotretSiang.fromJson(b)];
      }) ??
      const [];

  @override
  Future<Map<DateTime, double>> peringkat(String kode) async =>
      await _baca(() async {
        final baris = await ambilBerhalaman(
          (dari, sampai) => _klien
              .from(tabelPeringkat)
              .select('tanggal, peringkat')
              .eq('kode', kode)
              .order('tanggal', ascending: true)
              .range(dari, sampai),
        );
        return {
          for (final b in baris)
            if (toDateOrNull(b['tanggal']) != null &&
                toDoubleOrNull(b['peringkat']) != null)
              toDateOrNull(b['tanggal'])!: toDoubleOrNull(b['peringkat'])!,
        };
      }) ??
      const {};
}
