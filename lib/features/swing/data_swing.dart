import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/config/app_config.dart';
import '../../core/data_contoh/bar_contoh.dart';
import '../../core/swing/ringkasan_hasil.dart';
import '../../core/swing/rencana_level.dart';
import '../../data/models/swing_analisa.dart';
import '../../data/repositories/providers.dart';
import '../../data/repositories/swing_repository_contoh.dart';

/// Selang baca ulang analisa swing di mode live. Analisa disimpan dari luar
/// aplikasi (Claude Code), jadi tanpa ini baris baru baru terlihat setelah
/// aplikasi dimulai ulang. Hanya membaca, jadi aman.
const Duration selangBacaUlangSwing = Duration(seconds: 30);

/// Semua analisa swing dari repositori (live: kosong sampai skemanya ada, Q6).
/// Di mode live dibaca ulang tiap [selangBacaUlangSwing]; data lama tetap
/// tampil selama pembacaan ulang berjalan. Galat tidak diulang otomatis:
/// ditampilkan di panel, dan pembacaan berikutnya mencoba lagi.
final swingDasarProvider = FutureProvider<List<SwingAnalisa>>(
  (ref) {
    if (ref.watch(appConfigProvider).mode != ModeData.sample) {
      final pewaktu = Timer(selangBacaUlangSwing, ref.invalidateSelf);
      ref.onDispose(pewaktu.cancel);
    }
    return ref.watch(swingRepositoryProvider).semua();
  },
  retry: (_, _) => null,
);

/// Analisa yang "masuk" lewat tombol "Simulasikan hasil masuk". Hanya dipakai
/// di mode sample; di live tidak pernah terisi.
class SimulasiSwingNotifier extends Notifier<List<SwingAnalisa>> {
  @override
  List<SwingAnalisa> build() => const [];

  /// Memasukkan analisa contoh untuk [kode] pada bar terakhir data contoh.
  void masukkan(String kode) {
    final bar = buatBarContoh(kode);
    if (bar.isEmpty) return;
    final baru = SwingRepositoryContoh.analisaContoh(kode, bar, bar.length - 1);
    state = [
      for (final a in state)
        if (a.kunci != baru.kunci) a,
      baru,
    ];
  }
}

/// Analisa simulasi (sample).
final simulasiSwingProvider =
    NotifierProvider<SimulasiSwingNotifier, List<SwingAnalisa>>(
  SimulasiSwingNotifier.new,
);

/// Mengurutkan [daftar]: terbaru dulu, lalu kode. Satu analisa per kunci
/// (kode dan tanggal); yang lebih dulu di [daftar] menang.
List<SwingAnalisa> urutkanSwing(Iterable<SwingAnalisa> daftar) {
  final lihat = <String>{};
  final hasil = [
    for (final a in daftar)
      if (lihat.add(a.kunci)) a,
  ]..sort((a, b) {
      final t = b.tanggal.compareTo(a.tanggal);
      return t != 0 ? t : a.ticker.compareTo(b.ticker);
    });
  return hasil;
}

/// Semua analisa (repositori digabung simulasi), terbaru dulu.
final swingSemuaProvider = Provider<AsyncValue<List<SwingAnalisa>>>((ref) {
  final simulasi = ref.watch(simulasiSwingProvider);
  return ref
      .watch(swingDasarProvider)
      .whenData((dasar) => urutkanSwing([...simulasi, ...dasar]));
});

/// Analisa terbaru satu saham, atau null bila belum ada.
final swingTerbaruProvider =
    Provider.family<AsyncValue<SwingAnalisa?>, String>((ref, kode) {
  return ref.watch(swingSemuaProvider).whenData((semua) {
    for (final a in semua) {
      if (a.ticker == kode) return a;
    }
    return null;
  });
});

/// Ringkasan hasil seluruh analisa untuk donat (hanya yang selesai dihitung).
final ringkasanHasilProvider = Provider<AsyncValue<RingkasanHasil>>(
  (ref) => ref
      .watch(swingSemuaProvider)
      .whenData((semua) => hitungRingkasanHasil(semua.map((a) => a.hasil))),
);

/// Level yang disesuaikan pengguna di aplikasi, per [SwingAnalisa.kunci].
/// HANYA di memori: tidak ditulis ke database dan hilang saat aplikasi
/// ditutup (Q6: penyimpanan perubahan belum diputuskan, permintaan-skema B1).
class LevelDisesuaikanNotifier extends Notifier<Map<String, RencanaLevel>> {
  @override
  Map<String, RencanaLevel> build() => const {};

  /// Menyimpan [level] untuk [analisa]. Bila sama dengan saran Claude,
  /// penyesuaian dihapus (tag DISESUAIKAN hilang).
  void atur(SwingAnalisa analisa, RencanaLevel level) {
    final baru = Map<String, RencanaLevel>.of(state);
    if (analisa.saran == level) {
      baru.remove(analisa.kunci);
    } else {
      baru[analisa.kunci] = level;
    }
    state = baru;
  }

  /// Mengembalikan [analisa] ke saran Claude.
  void setelUlang(SwingAnalisa analisa) {
    if (!state.containsKey(analisa.kunci)) return;
    state = Map.of(state)..remove(analisa.kunci);
  }
}

/// Level yang disesuaikan pengguna (di memori).
final levelDisesuaikanProvider =
    NotifierProvider<LevelDisesuaikanNotifier, Map<String, RencanaLevel>>(
  LevelDisesuaikanNotifier.new,
);

/// Level yang berlaku untuk [analisa] dari peta [disesuaikan]: hasil
/// penyesuaian bila ada, selain itu saran Claude (null bila levelnya tidak
/// lengkap).
RencanaLevel? levelEfektif(
  Map<String, RencanaLevel> disesuaikan,
  SwingAnalisa analisa,
) =>
    disesuaikan[analisa.kunci] ?? analisa.saran;
