import '../../core/berita/hari_bursa.dart';
import '../../core/broker/info_data_hilang.dart';
import '../../core/broker/top5_kelompok.dart';
import '../../core/data_contoh/bar_contoh.dart';
import '../models/broker_models.dart';
import 'broker_lanjutan_repository.dart';
import 'broker_repository_contoh.dart';

/// Contoh: kelompok, net harian, dan info data hilang deterministik. Semua
/// angka adalah karangan contoh (tag DATA CONTOH di UI).
class BrokerLanjutanRepositoryContoh implements BrokerLanjutanRepository {
  /// Membuat repositori contoh.
  const BrokerLanjutanRepositoryContoh();

  static const _broker = BrokerRepositoryContoh();

  /// Kelompok contoh: YP dan PD ritel; CC, NI, OD, KZ, AK, BK big; sisanya
  /// belum diklasifikasi.
  static const Map<String, KelompokBroker> peta = {
    'YP': KelompokBroker.ritel,
    'PD': KelompokBroker.ritel,
    'CC': KelompokBroker.big,
    'NI': KelompokBroker.big,
    'OD': KelompokBroker.big,
    'KZ': KelompokBroker.big,
    'AK': KelompokBroker.big,
    'BK': KelompokBroker.big,
  };

  @override
  Future<Map<String, KelompokBroker>> kelompok() async => peta;

  @override
  Future<List<NetHarianBroker>> netHarian(
    String ticker, {
    int hari = 30,
  }) async {
    final r = await _broker.ringkasan(ticker);
    if (r == null) return const [];
    final semua = [
      for (var i = 0; i < r.net10.length; i++)
        NetHarianBroker(
          tanggal: r.net10[i].tanggal,
          netSemuaLot: r.net10[i].netSemuaLot,
          netAsingLot: r.net10[i].netAsingLot,
          lengkap: r.net10[i].lengkap,
          // Contoh deterministik; bukan data pasar.
          netBigPct: ((i * 7) % 21 - 10).toDouble(),
          netRitelPct: -((i * 7) % 21 - 10) * 0.6,
          hurufBig: ((i * 7) % 21 - 10) >= 0 ? 'A' : 'D',
          hurufRitel: ((i * 7) % 21 - 10) >= 0 ? 'D' : 'A',
        ),
    ];
    return semua.length > hari ? semua.sublist(semua.length - hari) : semua;
  }

  @override
  Future<InfoDataBroker> infoData(String ticker, {int hari = 20}) async {
    final r = await _broker.ringkasan(ticker);
    if (r == null) return const InfoDataBroker();
    final tanggal = hariBursaTerakhir(tanggalAkhirContoh, hari);
    final ada = {for (final n in r.net10) n.tanggal: n};
    final strip = <HariCakupan>[
      for (final t in tanggal)
        (
          tanggal: t,
          ada: ada.containsKey(t),
          kualitas: ada[t] == null
              ? null
              : (ada[t]!.lengkap ? 'ok' : 'perlu_cek'),
        ),
    ];
    final bolong = [
      for (final h in strip)
        if (!h.ada) h.tanggal,
    ];
    return InfoDataBroker(
      hari: strip,
      streak: (
        bolongTerakhir: bolong.isEmpty ? null : bolong.last,
        hariBerturut: ada.length,
        jumlahPerluCek: strip.where((h) => h.kualitas == 'perlu_cek').length,
      ),
    );
  }
}
