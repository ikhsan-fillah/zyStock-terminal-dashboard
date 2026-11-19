/// Implementasi contoh (sample): data lokal tanpa jaringan.
library;

import '../../core/config/app_config.dart';
import 'repositori_sumber_data.dart';

/// Implementasi [RepositoriSumberData] untuk mode sample.
class RepositoriSumberDataContoh implements RepositoriSumberData {
  /// Membuat repositori contoh.
  const RepositoriSumberDataContoh();

  @override
  ModeData get mode => ModeData.sample;
}
