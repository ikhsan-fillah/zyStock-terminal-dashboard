import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/pemindai/jenuh_bawah.dart';
import '../models/json_helper.dart';
import '../models/kondisi_jenuh_harian.dart';
import '../supabase/ambil_berhalaman.dart';
import 'harian_saham_repository_live.dart';
import 'kondisi_jenuh_repository.dart';

/// Implementasi live [KondisiJenuhRepository]: SELECT baca-saja ke
/// `kondisi_jenuh_harian`.
///
/// USULAN, BELUM DITERAPKAN: nama tabel dan kolom mengikuti
/// `025_kondisi_jenuh_harian.sql`. Selama SQL itu belum diterapkan, tabelnya
/// tidak ada dan hasilnya daftar kosong (JB17).
class KondisiJenuhRepositoryLive implements KondisiJenuhRepository {
  /// Membuat repositori dari [klien].
  const KondisiJenuhRepositoryLive(this._klien);

  final SupabaseClient _klien;

  /// Nama tabel.
  static const String tabel = 'kondisi_jenuh_harian';

  /// Kolom yang dibaca.
  static const String kolom =
      'kode, tanggal, terhitung, kondisi, mulai, umur_bar, support, '
      's_momentum, s_harga, s_volume, nilai_rata20';

  /// Mengubah baris tabel menjadi model. Null tetap null. Kondisi di luar
  /// yang dikenal dibaca "belum dihitung", bukan "tidak ada kondisi".
  static List<KondisiJenuhHarian> susun(List<Map<String, dynamic>> baris) => [
    for (final b in baris)
      if (b['kode'] is String && (b['kode'] as String).isNotEmpty) _satu(b),
  ];

  static KondisiJenuhHarian _satu(Map<String, dynamic> b) {
    final kondisi = KondisiJenuh.values
        .where((k) => k.name == b['kondisi'])
        .firstOrNull;
    final m = toBoolOrNull(b['s_momentum']);
    final h = toBoolOrNull(b['s_harga']);
    final v = toBoolOrNull(b['s_volume']);
    return KondisiJenuhHarian(
      kode: b['kode'] as String,
      tanggal: toDateOrNull(b['tanggal']),
      terhitung:
          (toBoolOrNull(b['terhitung']) ?? false) &&
          (b['kondisi'] == null || kondisi != null),
      kondisi: kondisi,
      mulai: toDateOrNull(b['mulai']),
      umurBar: toIntOrNull(b['umur_bar']),
      support: toDoubleOrNull(b['support']),
      syaratBerbalik: m == null || h == null || v == null
          ? null
          : SyaratBerbalik(momentum: m, harga: h, volume: v),
      nilaiRata20: toDoubleOrNull(b['nilai_rata20']),
    );
  }

  @override
  Future<List<KondisiJenuhHarian>> semua() async {
    try {
      final baris = await ambilBerhalaman(
        (dari, sampai) => _klien
            .from(tabel)
            .select(kolom)
            .order('kode', ascending: true)
            .range(dari, sampai),
        maksBaris: 5000,
      );
      return susun(baris);
    } on PostgrestException catch (e) {
      // JB17.
      if (HarianSahamRepositoryLive.tabelBelumAda(e)) return const [];
      rethrow;
    }
  }
}
