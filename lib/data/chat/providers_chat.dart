/// Provider chat: penjalan, riwayat, dan prompt sistem.
library;

import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/chat/konstanta_chat.dart';
import '../../core/chat/penjalan_chat.dart';
import '../../core/config/app_config.dart';
import '../analisa_b/providers_penjalan_claude.dart';
import '../repositories/providers.dart' show appConfigProvider;
import 'penjalan_chat_contoh.dart';
import 'penjalan_chat_live.dart';
import 'riwayat_chat.dart';
import 'riwayat_chat_berkas.dart';
import 'riwayat_chat_memori.dart';

/// Penjalan chat: tiruan di mode sample, nyata di mode live. Proses dibunuh
/// saat provider dibuang.
final penjalanChatProvider = Provider<PenjalanChat>((ref) {
  final PenjalanChat penjalan = switch (ref.watch(appConfigProvider).mode) {
    ModeData.sample => PenjalanChatContoh(),
    ModeData.live || null => PenjalanChatLive(
      // Path claude.exe yang sama dengan analisa B.
      pathPengaturan: () async =>
          ref.read(pathClaudeDiaturProvider) ??
          ref.read(pathClaudeManualProvider),
    ),
  };
  ref.onDispose(penjalan.hentikanSemua);
  return penjalan;
});

/// Riwayat chat: berkas di laptop, atau memori di mode sample.
final riwayatChatProvider = Provider<RiwayatChat>(
  (ref) => switch (ref.watch(appConfigProvider).mode) {
    ModeData.sample => RiwayatChatMemori(),
    ModeData.live || null => RiwayatChatBerkas(),
  },
);

/// Membaca teks aset; tes menimpanya.
final penyediaAsetChatProvider = Provider<Future<String> Function(String)>(
  (ref) => rootBundle.loadString,
);

/// Prompt sistem chat.
final teksSistemChatProvider = FutureProvider<String>(
  (ref) => ref.watch(penyediaAsetChatProvider)(pathAsetSistemChat),
  // Tanpa pengulangan: kiriman chat tidak boleh tertahan puluhan detik.
  retry: (_, _) => null,
);

/// CP10: prompt sistem untuk pertanyaan dari HP.
final teksSistemChatHpProvider = FutureProvider<String>((ref) async {
  final baca = ref.watch(penyediaAsetChatProvider);
  final dasar = await baca(pathAsetSistemChat);
  final tambahan = await baca(pathAsetTambahanHp);
  return '${dasar.trim()}\n\n${tambahan.trim()}';
}, retry: (_, _) => null);
