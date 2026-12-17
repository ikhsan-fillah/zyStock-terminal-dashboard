/// Provider penjalan `claude` (B3). Berkas terpisah dari
/// `lib/data/repositories/providers.dart`; B5 yang merakitnya ke tempat lain.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/config/app_config.dart';
import '../repositories/providers.dart' show appConfigProvider;
import 'penjalan_claude_contoh.dart';
import 'penjalan_claude_live.dart';
import 'pengaturan_claude.dart';
import '../../core/swing/analisa_b/penjalan_claude.dart';

/// Path `claude.exe` yang diisi pengguna (null = cari otomatis).
///
/// USULAN (jawaban bawaan laporan B0 nomor 7): B5 menyimpannya di
/// SharedPreferences lewat dialog kecil di panel Analisa; di sini hanya
/// penampung dalam memori.
class PathClaudeManual extends Notifier<String?> {
  @override
  String? build() => null;

  /// Mengisi path; kosong atau null berarti cari otomatis.
  void atur(String? path) {
    final p = path?.trim();
    state = (p == null || p.isEmpty) ? null : p;
  }
}

/// Penampung path `claude.exe` dari pengaturan.
final pathClaudeManualProvider = NotifierProvider<PathClaudeManual, String?>(
  PathClaudeManual.new,
);

/// Path `claude.exe` dari pengaturan app (null = tidak diatur, cari
/// otomatis). B5 cangkang: membaca [pengaturanClaudeProvider] (SharedPreferences,
/// diisi lewat `bukaDialogPathClaude`). Menang atas [pathClaudeManualProvider]
/// bila terisi.
final pathClaudeDiaturProvider = Provider<String?>(
  (ref) => ref.watch(pengaturanClaudeProvider),
);

/// Penjalan `claude`: tiruan di mode sample, nyata di mode live. Penjalan
/// ditutup (proses dibunuh) saat provider dibuang.
final penjalanClaudeProvider = Provider<PenjalanClaude>((ref) {
  final mode = ref.watch(appConfigProvider).mode;
  switch (mode) {
    case ModeData.sample:
      return PenjalanClaudeContoh();
    case ModeData.live:
    case null:
      final penjalan = PenjalanClaudeLive(
        pathPengaturan: () async =>
            ref.read(pathClaudeDiaturProvider) ??
            ref.read(pathClaudeManualProvider),
      );
      ref.onDispose(penjalan.hentikanSemua);
      return penjalan;
  }
});

/// Benar bila environment induk berisi variabel berawalan `ANTHROPIC_`
/// (peringatan G7). Hanya relevan di mode live.
final peringatanEnvTerlarangProvider = Provider<bool>((ref) {
  final penjalan = ref.watch(penjalanClaudeProvider);
  return penjalan is PenjalanClaudeLive && penjalan.adaVariabelTerlarangDiInduk;
});
