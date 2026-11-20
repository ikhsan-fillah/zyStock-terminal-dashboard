/// Implementasi contoh (sample): data lokal tanpa jaringan.
library;

import '../../core/config/app_config.dart';
import 'sumber_data_repository.dart';

/// Implementasi [SumberDataRepository] untuk mode sample.
class SumberDataRepositoryContoh implements SumberDataRepository {
  /// Membuat repositori contoh.
  const SumberDataRepositoryContoh();

  @override
  ModeData get mode => ModeData.sample;
}
