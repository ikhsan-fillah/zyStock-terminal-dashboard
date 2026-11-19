import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Kebijakan P4: tidak ada kata sandi atau token di log. Cara paling aman:
/// tidak ada pencatatan sama sekali di lib/ (print, debugPrint, developer.log,
/// logging) sehingga kredensial tidak punya jalur ke log.
void main() {
  test('lib/ tidak memanggil print, debugPrint, log, atau paket logging', () {
    final terlarang = <String, RegExp>{
      'print(': RegExp(r'(?<![A-Za-z_.])print\('),
      'debugPrint(': RegExp(r'debugPrint\('),
      'developer.log': RegExp(r'dart:developer'),
      'paket logging': RegExp(r'package:logging/'),
      'stderr/stdout': RegExp(r'\b(stdout|stderr)\.(write|writeln)\('),
    };
    final pelanggaran = <String>[];
    for (final berkas in Directory('lib')
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.dart'))) {
      final baris = berkas.readAsLinesSync();
      for (var i = 0; i < baris.length; i++) {
        final kode = baris[i].replaceFirst(RegExp(r'//.*$'), '');
        terlarang.forEach((nama, re) {
          if (re.hasMatch(kode)) {
            pelanggaran.add('${berkas.path}:${i + 1} ($nama): ${baris[i].trim()}');
          }
        });
      }
    }
    expect(pelanggaran, isEmpty, reason: pelanggaran.join('\n'));
  });

  test('pesan galat login tidak memuat email atau kata sandi', () {
    // Kode login tidak pernah menyusun pesan dari masukan pengguna.
    final sumber = File('lib/features/shell/login_controller.dart')
        .readAsStringSync();
    expect(sumber.contains(r'$email'), isFalse);
    expect(sumber.contains(r'$kataSandi'), isFalse);
  });
}
