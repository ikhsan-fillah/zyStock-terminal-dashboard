import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/swing/analisa_b/penjalan_claude.dart';
import 'package:zystock/data/analisa_b/log_analisa_b.dart';

void main() {
  late Directory tmp;
  setUp(() async => tmp = await Directory.systemTemp.createTemp('zy_log_'));
  tearDown(() async => tmp.delete(recursive: true));

  test('bersihkanLama menghapus .log lebih tua dari 30 hari saja', () async {
    final sekarang = DateTime(2026, 12, 15, 12);
    final tua = File('${tmp.path}/tua.log')..writeAsStringSync('x');
    final baru = File('${tmp.path}/baru.log')..writeAsStringSync('x');
    final batas = File('${tmp.path}/batas.log')..writeAsStringSync('x');
    final lain = File('${tmp.path}/catatan.txt')..writeAsStringSync('x');
    await tua.setLastModified(sekarang.subtract(const Duration(days: 31)));
    await baru.setLastModified(sekarang.subtract(const Duration(days: 2)));
    await batas.setLastModified(
      sekarang.subtract(const Duration(days: 29, hours: 23)),
    );
    await lain.setLastModified(sekarang.subtract(const Duration(days: 90)));

    final p = PenulisLogAnalisaB(folder: tmp, sekarang: () => sekarang);
    expect(await p.bersihkanLama(), 1);
    expect(tua.existsSync(), isFalse);
    expect(baru.existsSync(), isTrue);
    expect(batas.existsSync(), isTrue);
    expect(lain.existsSync(), isTrue);
  });

  test('bersihkanLama pada folder yang belum ada: 0, tanpa galat', () async {
    final p = PenulisLogAnalisaB(folder: Directory('${tmp.path}/belum'));
    expect(await p.bersihkanLama(), 0);
  });

  test(
    'tulis: isi memuat kode keluar, durasi, stdout; skema diringkas',
    () async {
      final p = PenulisLogAnalisaB(folder: Directory('${tmp.path}/log'));
      final f = await p.tulis(
        mulai: DateTime(2026, 12, 15, 9, 5, 7, 42),
        pathClaude: r'C:\x\claude.exe',
        argumen: ['-p', '--json-schema', '{"panjang":1}', '--tools', ''],
        hasil: const HasilMentahClaude(
          akhir: AkhirJalanClaude.selesai,
          kodeKeluar: 0,
          stdout: 'KELUARAN',
          durasi: Duration(milliseconds: 1234),
        ),
      );
      expect(f, isNotNull);
      expect(f!.path, endsWith('20261215-090507-042-p1.log'));
      final isi = f.readAsStringSync();
      expect(
        isi,
        contains('argumen: -p --json-schema <skema 13 karakter> --tools ""'),
      );
      expect(isi, contains('kode_keluar: 0'));
      expect(isi, contains('durasi_ms: 1234'));
      expect(isi, contains('KELUARAN'));
      expect(isi, isNot(contains('panjang')));
    },
  );
}
