/// Nama sekuritas per kode broker.
abstract interface class BrokerMasterRepository {
  /// Peta kode broker ke nama sekuritas. Kode tanpa nama tidak ada di peta.
  Future<Map<String, String>> namaSekuritas();
}
