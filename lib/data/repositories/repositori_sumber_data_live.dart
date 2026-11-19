/// Implementasi live. Klien Supabase baru disambungkan di P4.
library;

import '../../core/config/app_config.dart';
import 'repositori_sumber_data.dart';

/// Implementasi [RepositoriSumberData] untuk mode live (Supabase).
class RepositoriSumberDataLive implements RepositoriSumberData {
  /// Membuat repositori live.
  const RepositoriSumberDataLive();

  @override
  ModeData get mode => ModeData.live;
}
