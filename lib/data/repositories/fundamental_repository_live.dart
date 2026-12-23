import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/fundamental/fundamental_sumber.dart';
import '../models/fundamental_models.dart';
import '../models/json_helper.dart';
import 'fundamental_repository.dart';

/// Banyak kuartal terbaru yang dibaca.
const int jumlahKuartalFundamental = 8;

/// Banyak baris snapshot terbaru yang dibaca sebelum dipilih satu. Lebih dari
/// satu supaya baris Stockbit yang lebih lama tetap ketemu di antara Yahoo.
const int jumlahSnapshotFundamental = 12;

/// Implementasi live. HANYA `select` pada empat tabel `fundamental_*`, kolom
/// disebut satu per satu. Nama kolom: VERIFIKASI, belum dicek ke database.
class FundamentalRepositoryLive implements FundamentalRepository {
  /// Membuat repositori dari [klien] yang sudah diinisialisasi.
  const FundamentalRepositoryLive(this._klien);

  final SupabaseClient _klien;

  /// Menyusun data dari baris mentah. Dipisah dari klien supaya bisa diuji.
  ///
  /// Snapshot yang dipakai: baris Stockbit periode terbaru; kalau tidak ada,
  /// baris Yahoo periode terbaru (PUTUSAN Ikhsan 22 Des 2026). Penjaga: baris
  /// tanpa `source` diabaikan, walau kuerinya sudah menyaring.
  static DataFundamental susun({
    List<Map<String, dynamic>> snapshot = const [],
    List<Map<String, dynamic>> kuartal = const [],
    List<Map<String, dynamic>> kepemilikan = const [],
    List<Map<String, dynamic>> pemegang = const [],
  }) {
    final calon =
        [for (final b in snapshot) FundamentalSnapshot.fromJson(b)]
            .where((s) => (s.source ?? '').isNotEmpty)
            .toList()
          ..sort((a, b) => b.periodeKode.compareTo(a.periodeKode));
    final snap =
        calon.where((s) => s.source == sumberStockbit).firstOrNull ??
        calon.firstOrNull;
    final q = [for (final b in kuartal) KuartalLaba.fromJson(b)]
      ..sort((a, b) => a.periodeKode.compareTo(b.periodeKode));
    final p = [for (final b in pemegang) Pemegang.fromJson(b)]
      ..sort((a, b) => (b.persen ?? -1).compareTo(a.persen ?? -1));
    return DataFundamental(
      snapshot: snap,
      kuartal: q,
      kepemilikan: kepemilikan.isEmpty
          ? null
          : Kepemilikan.fromJson(kepemilikan.first),
      pemegang: p,
    );
  }

  @override
  Future<DataFundamental> baca(String ticker) async {
    final snapshot = await _klien
        .from(FundamentalSnapshot.tabel)
        .select(FundamentalSnapshot.kolomSelect)
        .eq('ticker', ticker)
        // Baris tanpa sumber tidak dipakai (PUTUSAN 25 Nov 2026).
        .not('source', 'is', null)
        .order('periode_kode', ascending: false)
        .limit(jumlahSnapshotFundamental);
    final kuartal = await _klien
        .from(KuartalLaba.tabel)
        .select(KuartalLaba.kolomSelect)
        .eq('ticker', ticker)
        .order('periode_kode', ascending: false)
        .limit(jumlahKuartalFundamental);
    final kepemilikan = await _klien
        .from(Kepemilikan.tabel)
        .select(Kepemilikan.kolomSelect)
        .eq('ticker', ticker)
        .order('periode_bulan', ascending: false)
        .limit(1);
    var pemegang = const <Map<String, dynamic>>[];
    if (kepemilikan.isNotEmpty) {
      final bulan = toDateOrNull(kepemilikan.first['periode_bulan']);
      if (bulan != null) {
        pemegang = await _klien
            .from(Pemegang.tabel)
            .select(Pemegang.kolomSelect)
            .eq('ticker', ticker)
            .eq('periode_bulan', _iso(bulan))
            .order('persen', ascending: false);
      }
    }
    return susun(
      snapshot: snapshot,
      kuartal: kuartal,
      kepemilikan: kepemilikan,
      pemegang: pemegang,
    );
  }

  static String _iso(DateTime t) =>
      '${t.year.toString().padLeft(4, '0')}-'
      '${t.month.toString().padLeft(2, '0')}-'
      '${t.day.toString().padLeft(2, '0')}';
}
