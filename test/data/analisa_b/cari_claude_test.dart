import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/data/analisa_b/cari_claude.dart';

void main() {
  const manual = r'D:\alat\claude.exe';
  const bawaan = r'C:\Users\x\.local\bin\claude.exe';
  final env = {'USERPROFILE': r'C:\Users\x'};

  String norm(String? s) => (s ?? '').replaceAll('/', r'\');

  Future<String?> cari({
    String? manualPath,
    Map<String, String>? e,
    Set<String> ada = const {},
    List<String> where = const [],
    void Function()? saatWhere,
  }) => cariClaudeExe(
    pathPengaturan: manualPath,
    env: e ?? env,
    adaBerkas: (p) => ada.map(norm).contains(norm(p)),
    jalankanWhere: () async {
      saatWhere?.call();
      return where;
    },
  );

  test('path pengaturan menang bila ada', () async {
    final h = await cari(manualPath: manual, ada: {manual, bawaan});
    expect(h, manual);
  });

  test(
    'path pengaturan yang tidak ada: lanjut ke letak bawaan (USULAN)',
    () async {
      final h = await cari(manualPath: manual, ada: {bawaan});
      expect(norm(h), bawaan);
    },
  );

  test('letak bawaan sebelum where.exe, where tidak dipanggil', () async {
    var dipanggil = false;
    final h = await cari(ada: {bawaan}, saatWhere: () => dipanggil = true);
    expect(norm(h), bawaan);
    expect(dipanggil, isFalse);
  });

  test(
    'where.exe: ambil .exe pertama yang ada, abaikan .cmd dan skrip',
    () async {
      final h = await cari(
        ada: {r'C:\npm\claude.cmd', r'C:\lain\claude.exe'},
        where: [r'C:\npm\claude', r'C:\npm\claude.cmd', r'C:\lain\claude.exe'],
      );
      expect(h, r'C:\lain\claude.exe');
    },
  );

  test('USERPROFILE tidak peka huruf', () async {
    final h = await cari(e: {'userprofile': r'C:\Users\x'}, ada: {bawaan});
    expect(norm(h), bawaan);
  });

  test('tidak ketemu di mana pun: null', () async {
    expect(await cari(), isNull);
    expect(await cari(manualPath: '  '), isNull);
  });
}
