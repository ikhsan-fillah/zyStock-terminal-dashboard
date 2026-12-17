/// Data broker lanjutan (N5, N6): kelompok broker, net per hari, dan info data
/// hilang. Hanya dibaca.
library;

import '../../core/broker/info_data_hilang.dart';
import '../../core/broker/top5_kelompok.dart';
import '../models/broker_models.dart';

/// Info data hilang satu saham: strip cakupan dan streak.
class InfoDataBroker {
  /// Membuat info.
  const InfoDataBroker({this.hari = const [], this.streak});

  /// Cakupan per tanggal (urut naik).
  final List<HariCakupan> hari;

  /// Ringkasan streak, null bila view tidak punya barisnya.
  final InfoStreak? streak;
}

/// Antarmuka data broker lanjutan.
abstract interface class BrokerLanjutanRepository {
  /// Peta kode broker ke kelompok (`broker_group`: `big_player` dan `ritel`).
  /// Kode yang tidak ada di peta dianggap [KelompokBroker.belum] oleh
  /// pemanggil. Kosong bila tabel kosong.
  Future<Map<String, KelompokBroker>> kelompok();

  /// Net per hari bursa untuk [ticker], paling banyak [hari] hari terbaru,
  /// urut naik. Hari tanpa batch tidak muncul (ditulis bolong, bukan 0).
  /// `netSemuaLot` dari batch investor `all`; `netAsingLot` dari batch investor
  /// `foreign` pada hari yang sama (PUTUSAN Ikhsan 22 Nov 2026, Q5: net asing = net filter Foreign), null bila
  /// batch itu tidak ada. Batch `perlu_cek` bertanda `lengkap` false.
  Future<List<NetHarianBroker>> netHarian(String ticker, {int hari = 30});

  /// Info data hilang [ticker] untuk [hari] hari terakhir (investor `all`):
  /// `v_broker_coverage` dan `v_broker_streak`.
  Future<InfoDataBroker> infoData(String ticker, {int hari = 20});
}
