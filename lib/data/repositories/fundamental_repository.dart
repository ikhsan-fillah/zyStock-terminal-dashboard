import '../models/fundamental_models.dart';

/// Repositori data fundamental. Hanya membaca.
abstract interface class FundamentalRepository {
  /// Data [ticker]. Saham tanpa baris: [DataFundamental.kosong].
  Future<DataFundamental> baca(String ticker);
}
