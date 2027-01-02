/// Provider repositori analisa B (desktop). Berkas terpisah dari
/// `providers.dart` supaya tidak bentrok dengan tahap lain; B5 yang merakit
/// (USULAN, jawaban bawaan pertanyaan 3 laporan-b0).
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/config/app_config.dart';
import '../supabase/supabase_client_provider.dart';
import 'analisa_b_repository.dart';
import 'analisa_b_repository_contoh.dart';
import 'analisa_b_repository_live.dart';
import 'providers.dart' show appConfigProvider;

/// Repositori analisa B sesuai mode. Mode sample memakai versi di memori
/// (tanpa jaringan); selain itu live lewat sesi login.
final analisaBRepositoryProvider = Provider<AnalisaBRepository>((ref) {
  final mode = ref.watch(appConfigProvider).mode;
  return mode == ModeData.sample
      ? AnalisaBRepositoryContoh()
      : AnalisaBRepositoryLive(ref.watch(supabaseClientProvider));
});
