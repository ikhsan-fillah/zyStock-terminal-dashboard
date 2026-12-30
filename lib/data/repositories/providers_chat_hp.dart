/// Provider chat dari HP (PUTUSAN Ikhsan 25 Des 2026), dipakai bersama: HP
/// bertanya, desktop menjawab.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/config/app_config.dart';
import '../supabase/supabase_client_provider.dart';
import 'chat_hp_repository.dart';
import 'chat_hp_repository_contoh.dart';
import 'providers.dart' show appConfigProvider;

/// Null = fitur tidak dipasang. Dipasang di `main.dart` lewat
/// [chatHpUntukMode] dan di HP lewat `overridePenyimpanan`.
final chatHpRepositoryProvider = Provider<ChatHpRepository?>((ref) => null);

/// CP3: mode contoh memakai repositori di memori (tanpa jaringan).
ChatHpRepository? chatHpUntukMode(Ref ref) {
  final mode = ref.watch(appConfigProvider).mode;
  if (mode == ModeData.sample) return ChatHpRepositoryContoh();
  if (mode != ModeData.live) return null;
  try {
    return ChatHpRepositoryLive(ref.watch(supabaseClientProvider));
  } on Object {
    // Klien tidak terpasang (env tidak lengkap): tanpa chat.
    return null;
  }
}

/// CP3: salah bila fitur tidak dipasang atau tabelnya belum ada; tombol
/// "Tanya" disembunyikan dan pekerja desktop diam.
final chatHpTersediaProvider = FutureProvider<bool>(
  (ref) async => await ref.watch(chatHpRepositoryProvider)?.tersedia() ?? false,
);
