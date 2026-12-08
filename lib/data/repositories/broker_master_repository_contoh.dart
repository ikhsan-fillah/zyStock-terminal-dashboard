import 'broker_master_repository.dart';
import 'broker_repository_contoh.dart';

/// Nama contoh, jelas buatan: tidak meniru nama sekuritas sungguhan.
class BrokerMasterRepositoryContoh implements BrokerMasterRepository {
  /// Membuat repositori.
  const BrokerMasterRepositoryContoh();

  @override
  Future<Map<String, String>> namaSekuritas() async => {
    for (final k in kodeBrokerContoh) k: 'Sekuritas contoh $k',
  };
}
