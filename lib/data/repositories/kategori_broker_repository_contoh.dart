import '../../core/broker/kategori_broker.dart';
import 'kategori_broker_repository.dart';

/// Implementasi contoh: kosong. Pada mode sample kategori Pemindai sudah
/// datang dari [HarianSahamRepositoryContoh]; peta ini tidak menimpanya.
class KategoriBrokerRepositoryContoh implements KategoriBrokerRepository {
  /// Membuat repositori contoh.
  const KategoriBrokerRepositoryContoh();

  @override
  Future<Map<String, KategoriBroker>> semua() async => const {};
}
