import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// P15: tidak ada rahasia di kode. Memindai lib/, tool/, scripts/, windows/,
/// pubspec.yaml, env/app.example.json, dan test/fixtures/. Sengaja TIDAK
/// memindai docs/, CLAUDE.md, README.md, dan berkas uji kebijakan: dokumen itu
/// sah menyebut kata terlarang sebagai larangan.
final Map<String, RegExp> _rahasia = {
  'service_role': RegExp('service_role', caseSensitive: false),
  'kunci Anthropic (sk-ant-)': RegExp('sk-ant-'),
  'kunci Google (AIza)': RegExp(r'AIza[0-9A-Za-z_\-]{10,}'),
  'GEMINI_API_KEY': RegExp('GEMINI_API_KEY'),
  'ANTHROPIC_API_KEY': RegExp('ANTHROPIC_API_KEY'),
  // JWT diawali "eyJ" (kita memakai sb_publishable_, bukan JWT anon).
  'JWT (eyJ)': RegExp(r'eyJ[0-9A-Za-z_\-]{10,}'),
  'kata sandi terpampang': RegExp(
    '(password|passwd|kata_?sandi|secret)\\s*[:=]\\s*["\'][^"\'\\s]{4,}["\']',
    caseSensitive: false,
  ),
};

/// Alamat layanan data yang tidak boleh dipanggil dari kode Dart (lib/ saja).
final List<RegExp> _domain = [
  RegExp(r'query[12]\.finance\.yahoo\.com'),
  RegExp(r'news\.google\.com/rss'),
  RegExp(r'cnbcindonesia\.com/rss'),
  RegExp(r'generativelanguage\.googleapis\.com'),
  RegExp(r'api\.anthropic\.com'),
];

const _ekstensiTeks = {
  '.dart', '.py', '.json', '.yaml', '.yml', '.txt', '.cmake', '.cpp', '.h',
  '.c', '.rc', '.manifest', '.ps1', '.sh', '.gradle', '.plist',
};

/// Temuan di [isi] untuk [berkas]; kosong bila bersih.
List<String> pindaiRahasia(String berkas, String isi) {
  final hasil = <String>[];
  var no = 0;
  for (final baris in isi.split('\n')) {
    no++;
    _rahasia.forEach((nama, re) {
      if (re.hasMatch(baris)) hasil.add('$berkas:$no [$nama]');
    });
  }
  return hasil;
}

Iterable<File> _berkasTeks(String jalur) {
  final tipe = FileSystemEntity.typeSync(jalur);
  if (tipe == FileSystemEntityType.file) return [File(jalur)];
  if (tipe != FileSystemEntityType.directory) return const [];
  return Directory(jalur).listSync(recursive: true).whereType<File>().where(
        (f) => _ekstensiTeks.any(f.path.toLowerCase().endsWith),
      );
}

String _j(File f) => f.path.replaceAll(r'\', '/');

void main() {
  group('pemindai rahasia', () {
    test('menangkap pola terlarang', () {
      for (final s in [
        'const k = "service_role";',
        'sk-ant-api03-abcdef',
        'AIzaSyA1234567890abcdefgh',
        'GEMINI_API_KEY=abc',
        'ANTHROPIC_API_KEY=abc',
        'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9',
        'password: "rahasia123"',
      ]) {
        expect(pindaiRahasia('x', s), isNotEmpty, reason: s);
      }
    });

    test('kunci publishable dan teks biasa lolos', () {
      expect(pindaiRahasia('x', 'sb_publishable_abc123'), isEmpty);
      expect(pindaiRahasia('x', 'final password = controller.text;'), isEmpty);
    });
  });

  test('tidak ada rahasia di lib, tool, scripts, windows, pubspec, env, fixtures',
      () {
    final temuan = <String>[];
    for (final jalur in [
      'lib',
      'tool',
      'scripts',
      'windows',
      'pubspec.yaml',
      'env/app.example.json',
      'test/fixtures',
    ]) {
      for (final f in _berkasTeks(jalur)) {
        temuan.addAll(pindaiRahasia(_j(f), f.readAsStringSync()));
      }
    }
    expect(temuan, isEmpty, reason: temuan.join('\n'));
  });

  test('env/app.json tidak dilacak git', () {
    final r = Process.runSync('git', ['ls-files', 'env/app.json']);
    expect((r.stdout as String).trim(), isEmpty);
  });

  test('lib/ tidak memuat domain pemanggilan data langsung', () {
    final temuan = <String>[];
    for (final f in _berkasTeks('lib').where((f) => f.path.endsWith('.dart'))) {
      var no = 0;
      for (final baris in f.readAsLinesSync()) {
        no++;
        if (baris.trimLeft().startsWith('//')) continue;
        for (final re in _domain) {
          if (re.hasMatch(baris)) temuan.add('${_j(f)}:$no');
        }
      }
    }
    expect(temuan, isEmpty, reason: temuan.join('\n'));
  });

  test('lib/ tanpa "0,50 = netral" dan tanpa rekam jejak hardcode "8 dari 15"',
      () {
    final temuan = <String>[];
    final netral = RegExp(r'0[,.]5(0)?\s*=\s*netral', caseSensitive: false);
    final rekam = RegExp(r'\b8 dari 15\b');
    for (final f in _berkasTeks('lib').where((f) => f.path.endsWith('.dart'))) {
      final j = _j(f);
      var no = 0;
      for (final baris in f.readAsLinesSync()) {
        no++;
        if (j.contains('lib/features/') && netral.hasMatch(baris)) {
          temuan.add('$j:$no ("0,50 = netral")');
        }
        if (rekam.hasMatch(baris)) temuan.add('$j:$no ("8 dari 15")');
      }
    }
    expect(temuan, isEmpty, reason: temuan.join('\n'));
  });
}
