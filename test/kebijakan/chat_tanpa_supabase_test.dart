import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Chat tidak membaca atau menulis Supabase sendiri (CLAUDE.md aturan c,
/// pengecualian chat 23 Des 2026): tidak ada kueri, rpc, Edge Function, atau
/// impor supabase di folder chat.
const _folder = ['lib/core/chat', 'lib/data/chat', 'lib/features/chat'];

final Map<String, RegExp> _terlarang = {
  '.from(': RegExp(r'\.from\s*\('),
  '.rpc(': RegExp(r'\.rpc\s*\('),
  'functions.invoke': RegExp(r'functions\s*\.invoke'),
  'impor supabase': RegExp(
    r'''(import|export)\s+['"][^'"]*supabase[^'"]*['"]''',
  ),
};

List<String> temukan(String berkas, String isi) {
  final kode = isi
      .split('\n')
      .map((b) => b.replaceFirst(RegExp(r'//.*$'), ''))
      .join('\n');
  return [
    for (final e in _terlarang.entries)
      if (e.value.hasMatch(kode)) '$berkas: ${e.key}',
  ];
}

void main() {
  test('pemindai menangkap contoh terlarang', () {
    for (final s in [
      "client.from('x').select();",
      "client\n    .rpc ('x');",
      "client.functions.invoke('x');",
      "import 'package:supabase_flutter/supabase_flutter.dart';",
      "import '../supabase/klien.dart';",
    ]) {
      expect(temukan('a.dart', s), isNotEmpty, reason: s);
    }
    expect(temukan('a.dart', '// client.from(x)\nfinal a = 1;'), isEmpty);
  });

  test('folder chat bersih', () {
    final temuan = <String>[];
    var jumlah = 0;
    for (final f in _folder) {
      final d = Directory(f);
      if (!d.existsSync()) continue;
      for (final b in d.listSync(recursive: true).whereType<File>()) {
        if (!b.path.endsWith('.dart')) continue;
        jumlah++;
        temuan.addAll(temukan(b.path, b.readAsStringSync()));
      }
    }
    expect(jumlah, greaterThanOrEqualTo(9));
    expect(temuan, isEmpty, reason: temuan.join('\n'));
  });
}
