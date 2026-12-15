/// Log per jalan `claude` (G17).
///
/// Satu berkas per percobaan: argumen (isi skema diringkas), durasi, kode
/// keluar, stderr, dan stdout mentah. Tanpa token sesi: prompt dan environment
/// TIDAK ditulis. Berkas lebih tua dari `hariSimpanLogAnalisaB` hari (USULAN
/// 30 hari) dihapus otomatis. Kegagalan menulis log tidak boleh menggagalkan
/// analisa, jadi semua galat I/O di sini ditelan.
library;

import 'dart:io';

import '../../core/swing/analisa_b/konstanta_analisa_b.dart';
import '../../core/swing/analisa_b/penjalan_claude.dart';

/// Folder log di bawah %LOCALAPPDATA%. Sengaja BUKAN di dalam
/// `folderKerjaAnalisaB` karena folder itu dikosongkan tiap jalan.
const String folderLogAnalisaB = r'zystock\analisa-b-log';

/// Menulis dan membersihkan log analisa B.
class PenulisLogAnalisaB {
  /// Membuat penulis log pada [folder].
  PenulisLogAnalisaB({
    required this.folder,
    DateTime Function()? sekarang,
    this.hariSimpan = hariSimpanLogAnalisaB,
  }) : _sekarang = sekarang ?? DateTime.now;

  /// Folder log.
  final Directory folder;

  /// Umur maksimum berkas log, dalam hari.
  final int hariSimpan;

  final DateTime Function() _sekarang;

  /// Menghapus berkas `.log` yang terakhir diubah lebih dari [hariSimpan] hari
  /// lalu. Mengembalikan jumlah berkas yang dihapus.
  Future<int> bersihkanLama() async {
    var hapus = 0;
    try {
      if (!await folder.exists()) return 0;
      final batas = _sekarang().subtract(Duration(days: hariSimpan));
      await for (final e in folder.list()) {
        if (e is! File || !e.path.toLowerCase().endsWith('.log')) continue;
        try {
          if ((await e.lastModified()).isBefore(batas)) {
            await e.delete();
            hapus++;
          }
        } on FileSystemException {
          // Berkas terkunci atau sudah hilang: lewati.
        }
      }
    } on FileSystemException {
      // Log hanya untuk debugging; jangan ganggu analisa.
    }
    return hapus;
  }

  /// Menulis satu berkas log. Mengembalikan berkasnya, atau null bila gagal.
  Future<File?> tulis({
    required DateTime mulai,
    required String? pathClaude,
    required List<String> argumen,
    required HasilMentahClaude hasil,
  }) async {
    try {
      await folder.create(recursive: true);
      final nama = '${_stempel(mulai)}-p${hasil.percobaan}.log';
      final berkas = File('${folder.path}${Platform.pathSeparator}$nama');
      final b = StringBuffer()
        ..writeln('mulai: ${mulai.toIso8601String()}')
        ..writeln('claude: ${pathClaude ?? '-'}')
        ..writeln('argumen: ${ringkasArgumen(argumen).join(' ')}')
        ..writeln('akhir: ${hasil.akhir.name}')
        ..writeln('kode_keluar: ${hasil.kodeKeluar ?? '-'}')
        ..writeln('durasi_ms: ${hasil.durasi.inMilliseconds}')
        ..writeln('percobaan: ${hasil.percobaan}')
        ..writeln('galat: ${hasil.galat ?? '-'}')
        ..writeln('--- stderr ---')
        ..writeln(hasil.stderr)
        ..writeln('--- stdout mentah ---')
        ..writeln(hasil.stdout);
      await berkas.writeAsString(b.toString());
      return berkas;
    } on FileSystemException {
      return null;
    }
  }
}

/// Argumen untuk log: isi skema JSON (nilai setelah `--json-schema`) diganti
/// ringkasan panjangnya. Argumen kosong ditulis `""`.
List<String> ringkasArgumen(List<String> argumen) {
  final hasil = <String>[];
  for (var i = 0; i < argumen.length; i++) {
    if (i > 0 && argumen[i - 1] == '--json-schema') {
      hasil.add('<skema ${argumen[i].length} karakter>');
    } else if (argumen[i].isEmpty) {
      hasil.add('""');
    } else {
      hasil.add(argumen[i]);
    }
  }
  return hasil;
}

String _stempel(DateTime t) {
  String d(int n, [int l = 2]) => n.toString().padLeft(l, '0');
  return '${d(t.year, 4)}${d(t.month)}${d(t.day)}-'
      '${d(t.hour)}${d(t.minute)}${d(t.second)}-${d(t.millisecond, 3)}';
}
