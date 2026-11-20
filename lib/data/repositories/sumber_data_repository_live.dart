/// Implementasi live. Klien Supabase baru disambungkan di P4.
library;

import '../../core/config/app_config.dart';
import 'sumber_data_repository.dart';

/// Implementasi [SumberDataRepository] untuk mode live (Supabase).
class SumberDataRepositoryLive implements SumberDataRepository {
  /// Membuat repositori live.
  const SumberDataRepositoryLive();

  @override
  ModeData get mode => ModeData.live;
}
