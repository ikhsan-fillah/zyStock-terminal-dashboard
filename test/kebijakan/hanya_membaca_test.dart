import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Kebijakan P4 (CLAUDE.md aturan b): aplikasi hanya membaca Supabase. Satu-
/// satunya penulisan yang diizinkan adalah tabel `watchlist`, dan kodenya
/// hanya boleh ada di `lib/data/repositories/watchlist_*` (dibuat di P7).
///
/// Pemindai bekerja pada rantai pemanggilan Supabase, bukan pada nama metode
/// saja, supaya `List.insert`, `Map.update`, atau `FlutterSecureStorage.delete`
/// tidak ikut terhitung. Aturan:
///  1. `.from(...)` pada klien (receiver berawalan huruf kecil atau `)`, bukan
///     `List.from`/`Map.from`) hanya boleh di `lib/data/repositories/`;
///  2. `.rpc(` dilarang (rpc bisa menulis);
///  3. rantai `.from('tabel') ... .insert(|.update(|.upsert(|.delete(` dilarang;
///  4. `.upsert(` dilarang di mana pun.
/// Berkas `lib/data/repositories/watchlist_*` dikecualikan dari aturan 2 sampai 4.
final RegExp _fromKlien = RegExp(r'(?:\b[a-z_]\w*|\))\s*\.from\(');

List<String> temukanPelanggaran(String jalur, String sumber) {
  final hasil = <String>[];
  final j = jalur.replaceAll('\\', '/');
  final boleh = RegExp(r'lib/data/repositories/watchlist_[^/]*$').hasMatch(j);
  final dalamRepositori = j.contains('lib/data/repositories/');

  // Buang komentar baris agar contoh di dokumentasi tidak terhitung.
  final kode = sumber
      .split('\n')
      .map((b) => b.replaceFirst(RegExp(r'//.*$'), ''))
      .join('\n');

  if (!dalamRepositori && _fromKlien.hasMatch(kode)) {
    hasil.add('$j: .from(...) hanya boleh di lib/data/repositories/');
  }
  if (boleh) return hasil;
  if (RegExp(r'\.rpc\(').hasMatch(kode)) {
    hasil.add('$j: .rpc( dilarang');
  }
  if (RegExp(r'''(?:\b[a-z_]\w*|\))\s*\.from\([^;]*?\.(insert|update|upsert|delete)\(''',
          dotAll: true)
      .hasMatch(kode)) {
    hasil.add('$j: rantai .from(...) memanggil insert/update/upsert/delete');
  }
  if (RegExp(r'\.upsert\(').hasMatch(kode)) {
    hasil.add('$j: .upsert( dilarang');
  }
  return hasil;
}

void main() {
  group('pemindai (diuji dengan contoh)', () {
    test('select biasa di repositori: lolos', () {
      const s = '''
final b = await _klien.from('price_history').select('trade_date').eq('ticker', 'x');
''';
      expect(temukanPelanggaran('lib/data/repositories/a.dart', s), isEmpty);
    });

    test('rantai bertingkat dengan insert: ditolak', () {
      const s = '''
await klien
    .from('watchlist')
    .insert({'ticker': 'BBCA'});
''';
      expect(temukanPelanggaran('lib/data/repositories/a.dart', s), isNotEmpty);
    });

    for (final metode in ['insert', 'update', 'upsert', 'delete']) {
      test('.$metode pada rantai from: ditolak', () {
        final s = "await c.from('x').eq('a', 1).$metode({});";
        expect(temukanPelanggaran('lib/data/repositories/a.dart', s), isNotEmpty);
      });
    }

    test('.rpc: ditolak', () {
      expect(
          temukanPelanggaran('lib/data/repositories/a.dart', "c.rpc('f');"),
          isNotEmpty);
    });

    test('.upsert di luar rantai from: tetap ditolak', () {
      expect(
          temukanPelanggaran('lib/data/repositories/a.dart', 'q.upsert(x);'),
          isNotEmpty);
    });

    test('from(tabel) di luar repositori: ditolak', () {
      expect(
          temukanPelanggaran('lib/features/x.dart', "c.from('watchlist').select('a');"),
          isNotEmpty);
    });

    test('from dengan konstanta (bukan literal) pada rantai tulis: ditolak', () {
      const s = 'await _klien.from(WatchlistItem.tabel).insert({});';
      expect(temukanPelanggaran('lib/data/repositories/a.dart', s), isNotEmpty);
    });

    test('from dengan konstanta di luar repositori: ditolak', () {
      expect(
          temukanPelanggaran('lib/features/x.dart', 'c.from(Model.tabel).select(a);'),
          isNotEmpty);
    });

    test('List.insert, Map.update, penyimpanan.delete bukan Supabase: lolos', () {
      const s = '''
daftar.insert(0, 1);
peta.update('a', (v) => v + 1);
await penyimpanan.delete(key: 'k');
final x = List.from(y);
''';
      expect(temukanPelanggaran('lib/data/supabase/a.dart', s), isEmpty);
    });

    test('komentar tidak dihitung', () {
      expect(
          temukanPelanggaran('lib/data/repositories/a.dart',
              "// contoh: c.from('x').insert({})\nfinal a = 1;"),
          isEmpty);
    });

    test('watchlist_* boleh menulis (P7)', () {
      const s = "await c.from('watchlist').insert({'ticker': 'BBCA'});";
      expect(
          temukanPelanggaran('lib/data/repositories/watchlist_live.dart', s),
          isEmpty);
    });

    test('berkas lain di repositori tidak boleh menulis walau namanya mirip', () {
      const s = "await c.from('watchlist').insert({'ticker': 'BBCA'});";
      expect(
          temukanPelanggaran('lib/data/repositories/data_watchlist.dart', s),
          isNotEmpty);
    });
  });

  test('seluruh lib/ lolos kebijakan hanya-membaca', () {
    final pelanggaran = <String>[];
    for (final berkas in Directory('lib')
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.dart'))) {
      pelanggaran
          .addAll(temukanPelanggaran(berkas.path, berkas.readAsStringSync()));
    }
    expect(pelanggaran, isEmpty, reason: pelanggaran.join('\n'));
  });
}
