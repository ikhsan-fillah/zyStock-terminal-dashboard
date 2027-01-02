import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Kebijakan N1 (revisi 4l): kata "bagus" dan "waspada" hanya boleh ada di
/// komentar pengembang, tidak di string yang tampil di UI.
final RegExp _kata = RegExp(r'bagus|waspada', caseSensitive: false);

/// USULAN: dua kalimat sangkalan yang diminta persis oleh desain desktop
/// (DD45, DD91). Keduanya menyangkal penilaian, bukan menilai.
const List<String> _sangkalan = [
  'Tidak berarti bagus atau buruk.',
  'bagus atau mahal, dan tidak ada skor.',
];

/// Literal string satu baris (tanda kutip tunggal atau ganda).
final RegExp _literal = RegExp(r'''('([^'\\]|\\.)*'|"([^"\\]|\\.)*")''');

/// Nama baris tanpa komentar: baris yang diawali `//` dibuang, lalu hanya
/// literal string yang diperiksa.
List<String> _pelanggaran(String sumber, String nama) {
  final hasil = <String>[];
  final baris = sumber.split('\n');
  for (var i = 0; i < baris.length; i++) {
    final b = baris[i].trimLeft();
    if (b.startsWith('//')) continue;
    for (final m in _literal.allMatches(baris[i])) {
      final teks = m.group(0)!;
      if (_sangkalan.contains(teks.substring(1, teks.length - 1))) continue;
      if (_kata.hasMatch(teks)) {
        hasil.add('$nama:${i + 1}: ${b.trim()}');
      }
    }
  }
  return hasil;
}

void main() {
  test('string UI di lib/ tidak memuat kata "bagus" atau "waspada"', () {
    final pelanggaran = <String>[];
    for (final f
        in Directory('lib')
            .listSync(recursive: true)
            .whereType<File>()
            .where((f) => f.path.endsWith('.dart'))) {
      pelanggaran.addAll(_pelanggaran(f.readAsStringSync(), f.path));
    }
    expect(pelanggaran, isEmpty, reason: pelanggaran.join('\n'));
  });

  test('pemindai bekerja: literal terdeteksi, komentar tidak', () {
    expect(_pelanggaran("final s = 'BIG bagus';", 'x'), isNotEmpty);
    expect(_pelanggaran('final s = "Waspada";', 'x'), isNotEmpty);
    expect(_pelanggaran("// arti: bagus atau waspada", 'x'), isEmpty);
    expect(_pelanggaran("final s = 'BIG ▲';", 'x'), isEmpty);
  });
}
