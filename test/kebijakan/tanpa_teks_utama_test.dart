import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// N11: tab pertama bernama Orbit. Kata "Utama" tidak boleh lagi muncul di
/// teks antarmuka (literal string di `lib/`). Nama kelas, berkas, dan komentar
/// boleh: layar Utama lama masih dipakai sementara sebagai isi tab Orbit (K6).
void main() {
  test('tidak ada literal string berisi kata "Utama" di lib/', () {
    final kata = RegExp(r'''(['"])(?:(?!\1).)*\bUtama\b(?:(?!\1).)*\1''');
    final temuan = <String>[];
    for (final f in Directory('lib').listSync(recursive: true)) {
      if (f is! File || !f.path.endsWith('.dart')) continue;
      final baris = f.readAsLinesSync();
      for (var i = 0; i < baris.length; i++) {
        final b = baris[i].trimLeft();
        if (b.startsWith('//')) continue;
        if (kata.hasMatch(baris[i])) temuan.add('${f.path}:${i + 1}: $b');
      }
    }
    expect(temuan, isEmpty, reason: temuan.join('\n'));
  });
}
