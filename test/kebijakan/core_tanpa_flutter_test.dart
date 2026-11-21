import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Kebijakan P3: lib/core/ murni Dart. Tidak ada impor Flutter UI maupun
/// paket jaringan/Supabase.
void main() {
  test('lib/core tidak mengimpor Flutter atau Supabase', () {
    final terlarang = RegExp(
        r'''import\s+['"](package:flutter/|package:flutter_riverpod/|package:supabase|package:go_router/)''');
    final pelanggaran = <String>[];
    for (final berkas in Directory('lib/core')
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.dart'))) {
      final baris = berkas.readAsLinesSync();
      for (var i = 0; i < baris.length; i++) {
        if (terlarang.hasMatch(baris[i])) {
          pelanggaran.add('${berkas.path}:${i + 1}: ${baris[i].trim()}');
        }
      }
    }
    expect(pelanggaran, isEmpty, reason: pelanggaran.join('\n'));
  });
}
