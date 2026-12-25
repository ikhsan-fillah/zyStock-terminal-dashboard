import '../../core/pemindai/jenuh_bawah.dart';
import '../models/kondisi_jenuh_harian.dart';
import 'harga_repository_contoh.dart';
import 'kondisi_jenuh_repository.dart';
import 'universe_repository_contoh.dart';

/// Implementasi contoh: dihitung dari bar contoh dengan [hitungJenuhBawah]
/// (J1), jadi sama dengan tab Detail. Hanya untuk mode sample dan uji.
class KondisiJenuhRepositoryContoh implements KondisiJenuhRepository {
  /// Membuat repositori contoh.
  const KondisiJenuhRepositoryContoh();

  static const _harga = HargaRepositoryContoh();

  @override
  Future<List<KondisiJenuhHarian>> semua() async {
    final universe = await const UniverseRepositoryContoh().saham();
    final hasil = <KondisiJenuhHarian>[];
    for (final u in universe) {
      final bar = await _harga.bar(u.ticker);
      final t = hitungJenuhBawah(bar).terakhir;
      final lengkap = [
        for (final b in bar)
          if (b.lengkap) b,
      ];
      hasil.add(
        KondisiJenuhHarian(
          kode: u.ticker,
          tanggal: lengkap.isEmpty ? null : lengkap.last.tradeDate,
          terhitung: t != null,
          kondisi: t?.kondisi,
          mulai: t?.mulai,
          umurBar: t?.umurBar,
          support: t?.support,
          syaratBerbalik: t?.syaratBerbalik,
          nilaiRata20: t?.nilaiRata20,
        ),
      );
    }
    return hasil;
  }
}
