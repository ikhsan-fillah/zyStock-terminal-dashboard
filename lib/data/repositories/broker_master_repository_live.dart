import 'package:supabase_flutter/supabase_flutter.dart';

import 'broker_master_repository.dart';

/// HANYA `select` pada `broker_master` (`broker_code`, `nama_sekuritas`;
/// Lampiran B, SELECT untuk semua pengguna login, 89 baris).
class BrokerMasterRepositoryLive implements BrokerMasterRepository {
  /// Membuat repositori.
  const BrokerMasterRepositoryLive(this._klien);

  final SupabaseClient _klien;

  @override
  Future<Map<String, String>> namaSekuritas() async {
    final baris = await _klien
        .from('broker_master')
        .select('broker_code, nama_sekuritas');
    return susun(baris);
  }

  /// Menyusun peta; baris tanpa kode atau tanpa nama dilewati.
  static Map<String, String> susun(List<Map<String, dynamic>> baris) => {
    for (final b in baris)
      if (b
          case {
            'broker_code': final String kode,
            'nama_sekuritas': final String nama,
          }
          when kode.trim().isNotEmpty && nama.trim().isNotEmpty)
        kode.trim(): nama.trim(),
  };
}
