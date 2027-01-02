/// Deteksi `claude.exe` dan versinya untuk status "Claude Code" di bar status
/// (B5, cangkang).
///
/// Port [DeteksiClaude] supaya tes memakai tiruan: tes TIDAK PERNAH menjalankan
/// `claude` sungguhan. `claude --version` tidak memakai kuota langganan. Hasil
/// di-cache oleh [infoClaudeProvider] (sekali per path pengaturan); gagal
/// membaca versi dianggap tidak ada (USULAN).
library;

import 'dart:convert';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/config/app_config.dart';
import '../../core/swing/analisa_b/lingkungan_claude.dart';
import '../repositories/providers.dart' show appConfigProvider;
import 'cari_claude.dart';
import 'providers_penjalan_claude.dart';

/// Hasil deteksi.
class InfoClaude {
  /// Membuat hasil deteksi.
  const InfoClaude({this.path, this.versi});

  /// Tidak ditemukan.
  static const InfoClaude tidakAda = InfoClaude();

  /// Path `claude.exe` yang ditemukan; null bila tidak ketemu.
  final String? path;

  /// Versi dari `claude --version` (mis. "2.1.3"); null bila tidak terbaca.
  final String? versi;

  /// Benar bila berkasnya ketemu DAN versinya terbaca. Selain itu dianggap
  /// tidak ada (status "kosong").
  bool get ada => path != null && versi != null;

  @override
  bool operator ==(Object other) =>
      other is InfoClaude && other.path == path && other.versi == versi;

  @override
  int get hashCode => Object.hash(path, versi);
}

/// Port deteksi.
abstract class DeteksiClaude {
  /// Mencari `claude.exe` (path pengaturan dulu) lalu membaca versinya.
  /// Tidak melempar.
  Future<InfoClaude> deteksi({String? pathPengaturan});
}

/// Mengambil versi dari keluaran `claude --version`, mis. "2.1.3 (Claude
/// Code)" menjadi "2.1.3". Null bila tidak ada angka versi.
String? uraiVersiClaude(String keluaran) {
  final cocok = RegExp(r'\d+(?:\.\d+)+(?:[-+][0-9A-Za-z.]+)?')
      .firstMatch(keluaran);
  return cocok?.group(0);
}

/// Menjalankan `path --version`; bisa diganti untuk tes. Mengembalikan
/// (kodeKeluar, stdout).
typedef JalankanVersiClaude = Future<({int kode, String stdout})> Function(
  String path,
  Map<String, String> lingkungan,
);

/// Deteksi nyata. Environment anak disaring seperti saat analisa (G7).
class DeteksiClaudeLive implements DeteksiClaude {
  /// Membuat deteksi. [cari] dan [jalankanVersi] bisa diganti untuk tes.
  DeteksiClaudeLive({
    Map<String, String>? lingkunganInduk,
    Future<String?> Function(String? pathPengaturan)? cari,
    JalankanVersiClaude? jalankanVersi,
    this.batasWaktu = const Duration(seconds: 10),
  }) : _lingkungan = lingkunganInduk ?? Platform.environment,
       _pencari = cari,
       _jalankanVersi = jalankanVersi ?? _versiNyata;

  final Map<String, String> _lingkungan;
  final Future<String?> Function(String? pathPengaturan)? _pencari;
  final JalankanVersiClaude _jalankanVersi;

  /// Batas waktu `claude --version`.
  final Duration batasWaktu;

  @override
  Future<InfoClaude> deteksi({String? pathPengaturan}) async {
    try {
      final path = await (_pencari != null
          ? _pencari(pathPengaturan)
          : cariClaudeExe(pathPengaturan: pathPengaturan, env: _lingkungan));
      if (path == null) return InfoClaude.tidakAda;
      try {
        final hasil = await _jalankanVersi(
          path,
          saringLingkunganClaude(_lingkungan),
        ).timeout(batasWaktu);
        if (hasil.kode != 0) return InfoClaude(path: path);
        return InfoClaude(path: path, versi: uraiVersiClaude(hasil.stdout));
      } on Object {
        return InfoClaude(path: path);
      }
    } on Object {
      return InfoClaude.tidakAda;
    }
  }
}

Future<({int kode, String stdout})> _versiNyata(
  String path,
  Map<String, String> lingkungan,
) async {
  final r = await Process.run(
    path,
    const ['--version'],
    environment: lingkungan,
    includeParentEnvironment: false,
    runInShell: false,
    stdoutEncoding: utf8,
    stderrEncoding: utf8,
  );
  return (kode: r.exitCode, stdout: r.stdout as String);
}

/// Tiruan untuk mode sample dan tes: hasil tetap, tanpa proses apa pun.
class DeteksiClaudeContoh implements DeteksiClaude {
  /// Membuat tiruan dengan [hasil].
  const DeteksiClaudeContoh([
    this.hasil = const InfoClaude(path: r'(contoh)\claude.exe', versi: '0.0.0'),
  ]);

  /// Hasil tetap.
  final InfoClaude hasil;

  @override
  Future<InfoClaude> deteksi({String? pathPengaturan}) async => hasil;
}

/// Deteksi nyata yang dipasang `main` desktop. Bawaannya null (tidak
/// dipasang), supaya tes yang menampilkan bar status dalam mode live tidak
/// pernah menjalankan `claude` sungguhan (pola `simpanZoomProvider`).
final deteksiClaudeNyataProvider = Provider<DeteksiClaude?>((_) => null);

/// Deteksi sesuai mode: tiruan di mode sample; di mode live deteksi nyata
/// dari [deteksiClaudeNyataProvider], atau "tidak ada" bila belum dipasang.
final deteksiClaudeProvider = Provider<DeteksiClaude>((ref) {
  final mode = ref.watch(appConfigProvider).mode;
  if (mode == ModeData.sample) return const DeteksiClaudeContoh();
  return ref.watch(deteksiClaudeNyataProvider) ??
      const DeteksiClaudeContoh(InfoClaude.tidakAda);
});

/// Info `claude` untuk bar status. Dihitung sekali per path pengaturan
/// (path berubah: dideteksi ulang). Galat tak terduga dianggap tidak ada.
final infoClaudeProvider = FutureProvider<InfoClaude>((ref) async {
  final path = ref.watch(pathClaudeDiaturProvider);
  return ref.watch(deteksiClaudeProvider).deteksi(pathPengaturan: path);
});
