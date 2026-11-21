import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// CLAUDE.md aturan c: aplikasi tidak memanggil Yahoo, Google News, CNBC,
/// Gemini, atau Anthropic. Semua lewat Supabase. Uji ini memindai `lib/`
/// mencari alamat layanan itu dan pemanggil HTTP langsung.
final List<RegExp> _terlarang = [
  RegExp(r'news\.google\.', caseSensitive: false),
  RegExp(r'cnbcindonesia\.com|cnbc\.com', caseSensitive: false),
  RegExp(r'finance\.yahoo\.|query[12]\.finance', caseSensitive: false),
  RegExp(r'generativelanguage\.googleapis', caseSensitive: false),
  RegExp(r'api\.anthropic\.com', caseSensitive: false),
  RegExp(r"import\s+'dart:io'.*HttpClient|HttpClient\(\)"),
  RegExp(r"package:http/|package:dio/"),
  // WebView: tautan berita dibuka di browser sistem saja.
  RegExp(r'webview', caseSensitive: false),
];

/// Mengembalikan baris pelanggaran di [isi] (baris komentar diabaikan).
List<String> temukanPanggilanLuar(String berkas, String isi) {
  final hasil = <String>[];
  var no = 0;
  for (final baris in isi.split('\n')) {
    no++;
    // Hanya baris komentar penuh yang dilewati; memotong di "//" akan ikut
    // membuang "https://" di dalam string.
    if (baris.trimLeft().startsWith('//')) continue;
    final kode = baris;
    for (final p in _terlarang) {
      if (p.hasMatch(kode)) hasil.add('$berkas:$no: ${baris.trim()}');
    }
  }
  return hasil;
}

void main() {
  group('pemindai panggilan luar', () {
    test('menangkap alamat dan pemanggil terlarang', () {
      for (final s in [
        "final u = 'https://news.google.com/rss';",
        "final u = 'https://www.cnbcindonesia.com/rss';",
        "final u = 'https://query1.finance.yahoo.com/v8';",
        "final u = 'https://generativelanguage.googleapis.com/v1';",
        "final u = 'https://api.anthropic.com/v1/messages';",
        'final c = HttpClient();',
        "import 'package:http/http.dart';",
        "import 'package:webview_flutter/webview_flutter.dart';",
      ]) {
        expect(temukanPanggilanLuar('lib/a.dart', s), isNotEmpty, reason: s);
      }
    });

    test('komentar dan nama sumber biasa lolos', () {
      expect(
        temukanPanggilanLuar(
            'lib/a.dart', "// news.google.com tidak dipanggil\nconst s = 'Google News';"),
        isEmpty,
      );
    });
  });

  test('lib/ tidak memanggil layanan luar atau memakai WebView', () {
    final pelanggaran = <String>[];
    for (final f in Directory('lib').listSync(recursive: true)) {
      if (f is! File || !f.path.endsWith('.dart')) continue;
      final j = f.path.replaceAll(r'\', '/');
      pelanggaran.addAll(temukanPanggilanLuar(j, f.readAsStringSync()));
    }
    expect(pelanggaran, isEmpty, reason: pelanggaran.join('\n'));
  });
}
