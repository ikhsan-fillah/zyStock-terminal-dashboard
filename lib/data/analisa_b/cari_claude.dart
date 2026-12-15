/// Pencarian `claude.exe` (B3, G7-G12; prompt B3 butir 2).
///
/// Urutan: path dari pengaturan yang diberikan, lalu
/// `%USERPROFILE%\.local\bin\claude.exe`, lalu `where.exe claude`.
///
/// USULAN: path pengaturan yang ada tetapi berkasnya tidak ditemukan TIDAK
/// membuat pencarian berhenti; pencarian lanjut ke dua sumber otomatis. Layar
/// pengaturan (B5) bisa membandingkan hasil ini dengan path yang diisi.
library;

import 'dart:convert';
import 'dart:io';

/// Letak bawaan `claude.exe` di bawah profil pengguna.
const String _relatifBawaan = r'.local\bin\claude.exe';

/// Mencari `claude.exe`. Mengembalikan path berkas yang ada, atau null bila
/// tidak ketemu (penyebab "tidakada").
///
/// [env] dan [adaBerkas] dan [jalankanWhere] bisa diganti untuk tes; bawaannya
/// environment proses, `File.existsSync`, dan `where.exe claude`.
Future<String?> cariClaudeExe({
  String? pathPengaturan,
  Map<String, String>? env,
  bool Function(String path)? adaBerkas,
  Future<List<String>> Function()? jalankanWhere,
}) async {
  final ada = adaBerkas ?? (p) => File(p).existsSync();
  final lingkungan = env ?? Platform.environment;

  final manual = pathPengaturan?.trim();
  if (manual != null && manual.isNotEmpty && ada(manual)) return manual;

  final profil = _ambilEnv(lingkungan, 'USERPROFILE');
  if (profil != null && profil.isNotEmpty) {
    final sep = Platform.pathSeparator;
    final dasar = profil.endsWith('\\') || profil.endsWith('/')
        ? profil.substring(0, profil.length - 1)
        : profil;
    final bawaan = '$dasar$sep${_relatifBawaan.replaceAll('\\', sep)}';
    if (ada(bawaan)) return bawaan;
  }

  final kandidat = await (jalankanWhere ?? _whereDefault)();
  // Hanya berkas .exe: berkas .cmd/.bat akan melewati cmd.exe yang mengubah
  // tanda kutip pada argumen JSON.
  for (final k in kandidat) {
    final p = k.trim();
    if (p.toLowerCase().endsWith('.exe') && ada(p)) return p;
  }
  return null;
}

/// Nilai variabel [nama] tanpa membedakan huruf besar kecil.
String? _ambilEnv(Map<String, String> env, String nama) {
  final u = nama.toUpperCase();
  for (final e in env.entries) {
    if (e.key.toUpperCase() == u) return e.value;
  }
  return null;
}

Future<List<String>> _whereDefault() async {
  try {
    final r = await Process.run(
      Platform.isWindows ? 'where.exe' : 'which',
      ['claude'],
      stdoutEncoding: utf8,
      stderrEncoding: utf8,
    ).timeout(const Duration(seconds: 10));
    if (r.exitCode != 0) return const [];
    return const LineSplitter().convert(r.stdout as String);
  } on Object {
    return const [];
  }
}
