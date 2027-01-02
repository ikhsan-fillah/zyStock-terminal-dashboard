/// Pengaturan lokasi `claude.exe` untuk analisa swing versi B (B5, cangkang).
///
/// USULAN (jawaban bawaan laporan B0 bagian 5 nomor 7, belum disetujui
/// Ikhsan): path disimpan di SharedPreferences komputer ini, sama seperti
/// zoom (`lib/ui/tema/zy_zoom.dart`), dan diisi lewat dialog kecil
/// (`bukaDialogPathClaude`). Yang tersimpan hanya path berkas, bukan rahasia.
/// Kosong berarti app mencari sendiri (`cariClaudeExe`).
library;

import 'dart:async';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Kunci SharedPreferences untuk path `claude.exe`.
const String kunciPathClaude = 'claude_exe_path';

/// Kunci SharedPreferences untuk saklar "Terima permintaan dari HP".
const String kunciTerimaHp = 'terima_permintaan_hp';

/// Membaca dan menulis path `claude.exe` di SharedPreferences. Instance
/// SharedPreferences null (gagal dibuka di `main`) berarti tidak ada yang
/// tersimpan: membaca null, menulis tidak berefek.
class PengaturanClaude {
  /// Membuat pengaturan di atas [_preferensi].
  const PengaturanClaude(this._preferensi);

  final SharedPreferences? _preferensi;

  /// Path tersimpan, atau null bila tidak diatur (cari otomatis).
  String? bacaPath() {
    try {
      return normalkanPathClaude(_preferensi?.getString(kunciPathClaude));
    } on Object {
      return null;
    }
  }

  /// Apakah laptop ini menerima permintaan analisa dari HP (antrean ke
  /// laptop, PUTUSAN Ikhsan 18 Des 2026). Bawaan false: tidak ada permintaan
  /// HP yang dikerjakan sebelum pengguna menyalakannya sendiri.
  bool bacaTerimaHp() {
    try {
      return _preferensi?.getBool(kunciTerimaHp) ?? false;
    } on Object {
      return false;
    }
  }

  /// Menyimpan pilihan menerima permintaan dari HP.
  Future<void> simpanTerimaHp({required bool terima}) async {
    await _preferensi?.setBool(kunciTerimaHp, terima);
  }

  /// Menyimpan [path]; null atau kosong menghapus pengaturan.
  Future<void> simpanPath(String? path) async {
    final preferensi = _preferensi;
    if (preferensi == null) return;
    final p = normalkanPathClaude(path);
    if (p == null) {
      await preferensi.remove(kunciPathClaude);
    } else {
      await preferensi.setString(kunciPathClaude, p);
    }
  }
}

/// Path tanpa spasi tepi dan tanda kutip pembungkus (hasil "Copy as path"
/// Windows); null bila kosong.
String? normalkanPathClaude(String? mentah) {
  var p = mentah?.trim();
  if (p == null) return null;
  if (p.length >= 2 && p.startsWith('"') && p.endsWith('"')) {
    p = p.substring(1, p.length - 1).trim();
  }
  return p.isEmpty ? null : p;
}

/// Hasil pemeriksaan path yang diketik pengguna.
enum HasilPeriksaPathClaude {
  /// Kolom kosong: app mencari sendiri.
  kosong,

  /// Bukan berkas `.exe` (berkas `.cmd` atau `.bat` melewati cmd.exe yang
  /// mengubah tanda kutip argumen JSON, jadi tidak dipakai).
  bukanExe,

  /// Berkas `.exe` tetapi namanya bukan `claude.exe` (K-S15: path manual harus
  /// menunjuk berkas bernama `claude.exe`).
  bukanClaudeExe,

  /// Berkas tidak ada.
  tidakAda,

  /// Berkas `.exe` ada.
  ada,
}

/// Memeriksa [path] memakai [adaBerkas] (untuk tes bisa diganti).
HasilPeriksaPathClaude periksaPathClaude(
  String? path,
  bool Function(String) adaBerkas,
) {
  final p = normalkanPathClaude(path);
  if (p == null) return HasilPeriksaPathClaude.kosong;
  if (!p.toLowerCase().endsWith('.exe')) return HasilPeriksaPathClaude.bukanExe;
  // Nama berkas = bagian setelah pemisah terakhir (Windows atau garis miring).
  final nama = p.split(RegExp(r'[\\/]')).last.toLowerCase();
  if (nama != 'claude.exe') return HasilPeriksaPathClaude.bukanClaudeExe;
  return adaBerkas(p)
      ? HasilPeriksaPathClaude.ada
      : HasilPeriksaPathClaude.tidakAda;
}

/// Pemeriksa keberadaan berkas; tes menimpanya dengan tiruan.
final adaBerkasClaudeProvider = Provider<bool Function(String)>(
  (_) => (path) {
    try {
      return File(path).existsSync();
    } on Object {
      return false;
    }
  },
);

/// Sumber SharedPreferences. Bawaan: tidak menyimpan; `main` memasang yang
/// asli (pola `simpanZoomProvider`).
final pengaturanClaudeSumberProvider = Provider<PengaturanClaude>(
  (_) => const PengaturanClaude(null),
);

/// Path `claude.exe` yang diatur pengguna (null = cari otomatis). Perubahan
/// langsung berlaku dan disimpan.
final pengaturanClaudeProvider =
    NotifierProvider<PengaturanClaudeNotifier, String?>(
      PengaturanClaudeNotifier.new,
    );

/// Notifier path `claude.exe`.
class PengaturanClaudeNotifier extends Notifier<String?> {
  @override
  String? build() => ref.read(pengaturanClaudeSumberProvider).bacaPath();

  /// Mengatur path; null atau kosong berarti cari otomatis (hapus).
  void atur(String? path) {
    final p = normalkanPathClaude(path);
    if (p == state) return;
    state = p;
    // Gagal menyimpan tidak membatalkan pengaturan sesi ini.
    unawaited(
      ref
          .read(pengaturanClaudeSumberProvider)
          .simpanPath(p)
          .catchError((Object _) {}),
    );
  }

  /// Menghapus pengaturan (kembali ke cari otomatis).
  void hapus() => atur(null);
}

/// Saklar "Terima permintaan dari HP" (PUTUSAN Ikhsan 18 Des 2026: usulan
/// saklar disetujui). Mati bawaannya, jadi permintaan dari HP tidak pernah
/// menjalankan `claude.exe` di laptop ini sebelum pengguna menyalakannya di
/// dialog Claude Code. Disimpan di komputer ini.
final terimaDariHpProvider = NotifierProvider<TerimaDariHpNotifier, bool>(
  TerimaDariHpNotifier.new,
);

/// Notifier saklar terima permintaan dari HP.
class TerimaDariHpNotifier extends Notifier<bool> {
  @override
  bool build() => ref.read(pengaturanClaudeSumberProvider).bacaTerimaHp();

  /// Menyalakan atau mematikan; langsung berlaku dan disimpan.
  void atur({required bool terima}) {
    if (terima == state) return;
    state = terima;
    // Gagal menyimpan tidak membatalkan pilihan sesi ini.
    unawaited(
      ref
          .read(pengaturanClaudeSumberProvider)
          .simpanTerimaHp(terima: terima)
          .catchError((Object _) {}),
    );
  }
}

/// Id permintaan HP yang sedang dikerjakan pekerja di laptop ini; null bila
/// tidak ada. Dipakai penanda di bar status supaya pemakaian Claude atas
/// permintaan HP selalu terlihat.
final permintaanHpAktifProvider =
    NotifierProvider<PermintaanHpAktifNotifier, String?>(
      PermintaanHpAktifNotifier.new,
    );

/// Notifier id permintaan HP yang sedang berjalan.
class PermintaanHpAktifNotifier extends Notifier<String?> {
  @override
  String? build() => null;

  /// Mencatat permintaan yang sedang dikerjakan (null = selesai).
  // ignore: use_setters_to_change_properties
  void atur(String? id) => state = id;
}
