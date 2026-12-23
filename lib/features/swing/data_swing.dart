import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/config/app_config.dart';
import '../../core/data_contoh/bar_contoh.dart';
import '../../core/swing/ringkasan_hasil.dart';
import '../../core/swing/rencana_level.dart';
import '../../data/models/swing_analisa.dart';
import '../../data/models/swing_status.dart';
import '../../data/repositories/providers.dart';
import '../../data/repositories/swing_repository_contoh.dart';

/// Selang baca ulang analisa swing di mode live. Analisa disimpan dari luar
/// aplikasi (Claude Code), jadi tanpa ini baris baru baru terlihat setelah
/// aplikasi dimulai ulang. Hanya membaca, jadi aman.
const Duration selangBacaUlangSwing = Duration(seconds: 30);

/// Selang yang dipakai pembaca swing; null berarti tidak dibaca ulang berkala.
/// App HP menimpanya dengan null (PUTUSAN 8 Des 2026): di sana data dibaca ulang saat
/// ditarik atau dibuka lagi, supaya baterai dan kuota tidak terkuras.
final selangSwingProvider = Provider<Duration?>((ref) => selangBacaUlangSwing);

void _jadwalkanBacaUlang(Ref ref) {
  final selang = ref.watch(selangSwingProvider);
  if (selang == null) return;
  if (ref.watch(appConfigProvider).mode == ModeData.sample) return;
  final pewaktu = Timer(selang, ref.invalidateSelf);
  ref.onDispose(pewaktu.cancel);
}

/// Semua analisa swing dari repositori (live: kosong sampai skemanya ada, Q6).
/// Di mode live dibaca ulang tiap [selangBacaUlangSwing]; data lama tetap
/// tampil selama pembacaan ulang berjalan. Galat tidak diulang otomatis:
/// ditampilkan di panel, dan pembacaan berikutnya mencoba lagi.
final swingDasarProvider = FutureProvider<List<SwingAnalisa>>((ref) {
  _jadwalkanBacaUlang(ref);
  return ref.watch(swingRepositoryProvider).semua();
}, retry: (_, _) => null);

/// Semua baris `swing_status` dari repositori. Mode live dibaca ulang tiap
/// [selangBacaUlangSwing], sama seperti [swingDasarProvider] (status hanya
/// berubah sekali sehari, jadi pembacaan berkala cukup; Realtime tidak dipakai
/// karena tabelnya belum didaftarkan di publikasi). Galat tidak diulang
/// otomatis dan tampil sebagai status galat, BUKAN sebagai "tidak ada status".
final swingStatusDasarProvider = FutureProvider<List<SwingStatus>>((ref) {
  _jadwalkanBacaUlang(ref);
  return ref.watch(swingRepositoryProvider).statusSemua();
}, retry: (_, _) => null);

/// Peta status per `swing_id`. Bila satu id punya lebih dari satu baris, yang
/// pertama menang (seharusnya tidak terjadi: satu baris per analisa).
Map<String, SwingStatus> petaStatusPerId(Iterable<SwingStatus> daftar) {
  final peta = <String, SwingStatus>{};
  for (final s in daftar) {
    peta.putIfAbsent(s.swingId, () => s);
  }
  return peta;
}

/// Status sentuhan yang terlihat untuk satu analisa. Empat keadaan yang
/// berbeda, supaya galat tidak tampil sebagai "belum dievaluasi" (aturan d).
sealed class LihatStatusSwing {
  const LihatStatusSwing();
}

/// Status masih dimuat (pembacaan pertama).
class StatusSwingMemuat extends LihatStatusSwing {
  /// Membuat keadaan memuat.
  const StatusSwingMemuat();
}

/// Status gagal dibaca.
class StatusSwingGalat extends LihatStatusSwing {
  /// Membuat keadaan galat.
  const StatusSwingGalat();
}

/// Status terbaca dan analisa ini punya baris.
class StatusSwingAda extends LihatStatusSwing {
  /// Membuat keadaan ada.
  const StatusSwingAda(this.status);

  /// Baris status.
  final SwingStatus status;
}

/// Status terbaca, tetapi analisa ini belum punya baris (id null atau tidak
/// ada di tabel): "Belum dievaluasi".
class StatusSwingBelum extends LihatStatusSwing {
  /// Membuat keadaan belum dievaluasi.
  const StatusSwingBelum();
}

/// Status sentuhan untuk analisa ber-[id] (`SwingAnalisa.id`, boleh null).
/// Nilai lama tetap dipakai selama pembacaan ulang berjalan. Kunci family
/// adalah id (bukan objek analisa), supaya tidak membuat instance baru tiap
/// pembacaan ulang.
final statusAnalisaSwingProvider = Provider.family<LihatStatusSwing, String?>((
  ref,
  id,
) {
  final dasar = ref.watch(swingStatusDasarProvider);
  if (dasar.hasError) return const StatusSwingGalat();
  final daftar = dasar.value;
  if (daftar == null) return const StatusSwingMemuat();
  if (id == null) return const StatusSwingBelum();
  for (final s in daftar) {
    if (s.swingId == id) return StatusSwingAda(s);
  }
  return const StatusSwingBelum();
});

/// Menyusun antrean "perlu keputusan": analisa yang statusnya
/// [SwingStatus.perluKeputusan] (menuntut keputusan dan belum ditutup server
/// sesudah TP2 atau SL) dan tidak ada analisa lain yang
/// `menggantikanId`-nya menunjuk `id`-nya. Analisa tanpa `id` atau tanpa baris
/// status tidak masuk (tidak diketahui, bukan keputusan). Urutan mengikuti
/// [semua].
List<SwingAnalisa> susunAntrean(
  Iterable<SwingAnalisa> semua,
  Map<String, SwingStatus> statusPerId,
) {
  final daftar = semua.toList();
  final digantikan = <String>{for (final a in daftar) ?a.menggantikanId};
  return [
    for (final a in daftar)
      if (a.id != null &&
          !digantikan.contains(a.id) &&
          (statusPerId[a.id]?.perluKeputusan ?? false))
        a,
  ];
}

/// Antrean "perlu keputusan" (lihat [susunAntrean]). Selama status memuat atau
/// galat antrean kosong; galatnya ditampilkan di tempat lain, bukan di sini.
final antreanSwingProvider = Provider<List<SwingAnalisa>>((ref) {
  final semua = ref.watch(swingSemuaProvider).value;
  final status = ref.watch(swingStatusDasarProvider).value;
  if (semua == null || status == null) return const [];
  return susunAntrean(semua, petaStatusPerId(status));
});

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
/// ([SwingAnalisa.kunci]: kode, tanggal, dan `rule_version`); yang lebih dulu
/// di [daftar] menang. Untuk kode dan tanggal yang sama, analisa yang sudah
/// digantikan (id-nya ditunjuk `menggantikanId` analisa lain) ditaruh sesudah
/// penggantinya, supaya yang tampil sebagai terbaru tidak bergantung pada
/// urutan baris dari database.
List<SwingAnalisa> urutkanSwing(Iterable<SwingAnalisa> daftar) {
  final lihat = <String>{};
  final hasil = [
    for (final a in daftar)
      if (lihat.add(a.kunci)) a,
  ];
  final digantikan = <String>{for (final a in hasil) ?a.menggantikanId};
  int peringkat(SwingAnalisa a) => digantikan.contains(a.id) ? 1 : 0;
  return hasil..sort((a, b) {
    final t = b.tanggal.compareTo(a.tanggal);
    if (t != 0) return t;
    final k = a.ticker.compareTo(b.ticker);
    return k != 0 ? k : peringkat(a).compareTo(peringkat(b));
  });
}

/// Semua analisa (repositori digabung simulasi), terbaru dulu.
final swingSemuaProvider = Provider<AsyncValue<List<SwingAnalisa>>>((ref) {
  final simulasi = ref.watch(simulasiSwingProvider);
  return ref
      .watch(swingDasarProvider)
      .whenData((dasar) => urutkanSwing([...simulasi, ...dasar]));
});

/// Analisa terbaru satu saham, atau null bila belum ada.
final swingTerbaruProvider = Provider.family<AsyncValue<SwingAnalisa?>, String>(
  (ref, kode) {
    return ref.watch(swingSemuaProvider).whenData((semua) {
      for (final a in semua) {
        if (a.ticker == kode) return a;
      }
      return null;
    });
  },
);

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
) => disesuaikan[analisa.kunci] ?? analisa.saran;
