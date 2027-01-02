/// Urusan proses `claude` yang dipakai bersama analisa B dan chat: membunuh
/// pohon proses dan letak data app di laptop.
library;

import 'dart:async';
import 'dart:io';

/// Pembunuh pohon proses; bisa diganti untuk tes.
typedef PembunuhProses = Future<void> Function(Process proses);

/// Membunuh pohon proses. Windows: `taskkill /T /F /PID`; lalu `kill` sebagai
/// cadangan bila taskkill gagal atau tidak ada. `/T` perlu karena
/// `Process.kill` di Windows membiarkan proses cucu hidup.
Future<void> bunuhPohonProses(Process proses) async {
  if (Platform.isWindows) {
    try {
      await Process.run('taskkill', [
        '/T',
        '/F',
        '/PID',
        '${proses.pid}',
      ]).timeout(const Duration(seconds: 10));
    } on Object {
      // Cadangan di bawah.
    }
  }
  proses.kill(ProcessSignal.sigkill);
}

/// `%LOCALAPPDATA%` dari [env], atau folder sementara bila tidak ada.
Directory akarDataClaude(Map<String, String> env) {
  for (final e in env.entries) {
    if (e.key.toUpperCase() == 'LOCALAPPDATA' && e.value.isNotEmpty) {
      return Directory(e.value);
    }
  }
  return Directory.systemTemp;
}

/// Menggabung [dasar] dan [relatif] dengan pemisah jalur sistem.
String gabungJalur(String dasar, String relatif) {
  final sep = Platform.pathSeparator;
  final b = dasar.endsWith('\\') || dasar.endsWith('/')
      ? dasar.substring(0, dasar.length - 1)
      : dasar;
  return '$b$sep${relatif.replaceAll(RegExp(r'[\\/]'), sep)}';
}
