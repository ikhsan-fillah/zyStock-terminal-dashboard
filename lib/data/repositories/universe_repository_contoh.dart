import '../../core/data_contoh/bar_contoh.dart';
import '../../core/idx/kode_saham.dart';
import '../models/freshness_row.dart';
import 'universe_repository.dart';

/// Implementasi contoh [UniverseRepository]: belasan kode dengan riwayat
/// cukup, tanpa jaringan.
class UniverseRepositoryContoh implements UniverseRepository {
  /// Membuat repositori contoh.
  const UniverseRepositoryContoh();

  static const List<String> _kode = [
    'AALI',
    'ADRO',
    'ANTM',
    'ASII',
    'BBCA',
    'BBRI',
    'BMRI',
    'CUAN',
    'DOOH',
    'GOTO',
    'MMIX',
    'TLKM',
    'UNVR',
  ];

  @override
  Future<List<FreshnessRow>> saham() async => [
    for (final k in _kode)
      if (!isIndeks(k))
        FreshnessRow(
          ticker: k,
          isMacro: false,
          nBars: 1240,
          status: 'segar',
          lagDays: 0,
          refDate: tanggalAkhirContoh,
          lastDate: tanggalAkhirContoh,
        ),
  ];
}
