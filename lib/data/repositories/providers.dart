/// Composition root repositori: satu-satunya tempat yang memilih implementasi
/// live atau contoh berdasarkan [AppConfig].
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/config/app_config.dart';
import 'repositori_sumber_data.dart';
import 'repositori_sumber_data_contoh.dart';
import 'repositori_sumber_data_live.dart';

/// Konfigurasi aplikasi. Uji menimpanya dengan `overrideWithValue`.
final appConfigProvider = Provider<AppConfig>(
  (ref) => AppConfig.dariLingkungan(),
);

/// Repositori sumber data sesuai mode. Mode tak dikenal jatuh ke live karena
/// layar galat env sudah mencegah aplikasi sampai ke sini.
final repositoriSumberDataProvider = Provider<RepositoriSumberData>((ref) {
  final mode = ref.watch(appConfigProvider).mode;
  return switch (mode) {
    ModeData.sample => const RepositoriSumberDataContoh(),
    ModeData.live || null => const RepositoriSumberDataLive(),
  };
});
