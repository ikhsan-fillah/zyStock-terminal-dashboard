import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/data/seluler/cache_json.dart';

import 'tiruan_seluler.dart';

final DateTime _waktu = DateTime.utc(2026, 12, 9, 5);

Iterable<File> _semuaBerkas(CacheJson c) => c.akar.existsSync()
    ? c.akar.listSync(recursive: true).whereType<File>()
    : const [];

void main() {
  test('tulisAsync: berkas utuh terbaca, tanpa berkas sementara', () async {
    final c = cacheSementara(addTearDown);
    final ok = await c.tulisAsync(
      'u1',
      'bar|AAA',
      [1, 2, 3],
      diambilPada: _waktu,
      generasi: c.generasi,
    );
    expect(ok, isTrue);
    final e = c.baca('u1', 'bar|AAA')!;
    expect(e.data, [1, 2, 3]);
    expect(e.diambilPada, _waktu);
    expect(_semuaBerkas(c).where((f) => f.path.endsWith('.tmp')), isEmpty);
  });

  test(
    'dibatalkan di tengah (keluar akun): tidak ada berkas tersisa',
    () async {
      final c = cacheSementara(addTearDown);
      final hasil = c.tulisAsync(
        'u1',
        'bar|AAA',
        List.generate(20000, (i) => i),
        diambilPada: _waktu,
        generasi: c.generasi,
      );
      // Keluar akun sebelum penulisan selesai.
      c.hapusSemua();
      expect(await hasil, isFalse);
      await c.tungguTulis();
      expect(c.baca('u1', 'bar|AAA'), isNull);
      expect(_semuaBerkas(c), isEmpty);
    },
  );

  test('generasi lama ditolak sebelum menulis apa pun', () async {
    final c = cacheSementara(addTearDown);
    final lama = c.generasi;
    c.hapusSemua();
    final ok = await c.tulisAsync(
      'u1',
      'k',
      'x',
      diambilPada: _waktu,
      generasi: lama,
    );
    expect(ok, isFalse);
    expect(_semuaBerkas(c), isEmpty);
  });

  test('gagal di tengah: berkas lama tetap utuh, tanpa sisa', () async {
    final c = cacheSementara(addTearDown);
    await c.tulisAsync(
      'u1',
      'bar|AAA',
      'lama',
      diambilPada: _waktu,
      generasi: c.generasi,
    );
    // Berkas sementara tidak bisa dibuat: tempatnya sudah berupa folder.
    final tujuan = c.akar.listSync(recursive: true).whereType<File>().single;
    Directory('${tujuan.path}.tmp').createSync();

    final ok = await c.tulisAsync(
      'u1',
      'bar|AAA',
      'baru',
      diambilPada: _waktu,
      generasi: c.generasi,
    );
    expect(ok, isFalse);
    expect(c.baca('u1', 'bar|AAA')!.data, 'lama', reason: 'tidak setengah');
  });

  test(
    'penulisan ke kunci yang sama berurutan: yang terakhir menang',
    () async {
      final c = cacheSementara(addTearDown);
      final a = c.tulisAsync(
        'u1',
        'k',
        List.generate(5000, (i) => 'a$i'),
        diambilPada: _waktu,
        generasi: c.generasi,
      );
      final b = c.tulisAsync(
        'u1',
        'k',
        'terakhir',
        diambilPada: _waktu,
        generasi: c.generasi,
      );
      expect(await Future.wait([a, b]), [true, true]);
      expect(c.baca('u1', 'k')!.data, 'terakhir');
      expect(_semuaBerkas(c).where((f) => f.path.endsWith('.tmp')), isEmpty);
    },
  );

  test('data yang tidak bisa dijadikan JSON: gagal, tidak melempar', () async {
    final c = cacheSementara(addTearDown);
    final ok = await c.tulisAsync(
      'u1',
      'k',
      Object(),
      diambilPada: _waktu,
      generasi: c.generasi,
    );
    expect(ok, isFalse);
  });
}
