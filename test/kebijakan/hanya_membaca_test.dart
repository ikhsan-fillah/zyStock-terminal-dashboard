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
/// Pengecualian (P7): berkas `lib/data/repositories/watchlist_*` boleh
/// `.insert(` dan `.update(`, tetapi HANYA pada tabel `watchlist` (literal
/// `'watchlist'` atau `WatchlistItem.tabel`). `.delete(`, `.upsert(`, dan
/// `.rpc(` tetap dilarang di sana: aplikasi hanya menambah dan menonaktifkan.
///
/// Pengecualian kedua (PUTUSAN Ikhsan 14 Des 2026; analisa otomatis
/// dari HP, 14 Des 2026): `permintaan_analisa_repository.dart` boleh `.insert(`
/// dan `.update(` pada tabel `permintaan_analisa`, dan hanya berkas itu yang
/// boleh memanggil Edge Function, khusus `analisa-swing`.
///
/// Pengecualian ketiga (PUTUSAN Ikhsan 15 Des 2026 13.39 WIB, CLAUDE.md aturan
/// b; analisa swing versi B dari desktop): HANYA berkas persis
/// `lib/data/repositories/analisa_b_repository_live.dart` boleh `.insert(` dan
/// HANYA pada tabel `swing_analisa`. `.update(`, `.delete(`, `.upsert(`,
/// `.rpc(`, dan tabel lain tetap dilarang di sana; berkas lain yang insert ke
/// `swing_analisa` tetap tertangkap.
///
/// Pengecualian keempat (PUTUSAN Ikhsan 18 Des 2026, CLAUDE.md aturan b;
/// antrean ke laptop): HANYA berkas persis
/// `lib/data/repositories/permintaan_laptop_repository.dart` boleh `.insert(`
/// dan `.update(` dan HANYA pada tabel `permintaan_laptop`. `.delete(`,
/// `.upsert(`, `.rpc(`, tabel lain, dan Edge Function tetap dilarang.
///
/// Pengecualian kelima (PUTUSAN Ikhsan 25 Des 2026, CLAUDE.md aturan b; chat
/// dari HP, CP2): HANYA berkas persis
/// `lib/data/repositories/chat_hp_repository.dart` boleh `.insert(`,
/// `.update(`, dan `.delete(` dan HANYA pada `chat_hp` dan `chat_hp_pesan`.
/// `.upsert(`, `.rpc(`, tabel lain, dan Edge Function tetap dilarang.
///
/// Pengecualian keenam (PUTUSAN Ikhsan 27 Des 2026, CG9): berkas yang sama
/// boleh memakai `.storage`, HANYA pada bucket `chat-hp-gambar`. Berkas lain
/// tidak boleh memakai `.storage` sama sekali.
final RegExp _fromKlien = RegExp(r'(?:\b[a-z_]\w*|\))\s*\.from\(');

/// Rantai tulis: `.from(<tabel>) ... .insert|update|upsert|delete(`.
final RegExp _rantaiTulis = RegExp(
  r'(?:\b[a-z_]\w*|\))\s*\.from\(\s*([^)]*?)\s*\)([^;]*?)\.(insert|update|upsert|delete)\(',
  dotAll: true,
);

final RegExp _panggilFungsi = RegExp(r'\.functions\s*\.invoke\(\s*([^,)]*)');

const Set<String> _tabelBolehDitulis = {"'watchlist'", 'WatchlistItem.tabel'};

List<String> temukanPelanggaran(String jalur, String sumber) {
  final hasil = <String>[];
  final j = jalur.replaceAll('\\', '/');
  final boleh = RegExp(r'lib/data/repositories/watchlist_[^/]*$').hasMatch(j);
  final dalamRepositori = j.contains('lib/data/repositories/');
  final antrean = j.endsWith(
    'lib/data/repositories/permintaan_analisa_repository.dart',
  );
  // Pengecualian sempit analisa B: jalur berkas persis (bukan awalan).
  final analisaB = j.endsWith(
    'lib/data/repositories/analisa_b_repository_live.dart',
  );
  // Pengecualian sempit antrean ke laptop: jalur berkas persis.
  final laptop = j.endsWith(
    'lib/data/repositories/permintaan_laptop_repository.dart',
  );

  // Pengecualian sempit chat dari HP: jalur berkas persis.
  final chatHp = j.endsWith('lib/data/repositories/chat_hp_repository.dart');

  // Buang komentar baris agar contoh di dokumentasi tidak terhitung.
  final kode = sumber
      .split('\n')
      .map((b) => b.replaceFirst(RegExp(r'//.*$'), ''))
      .join('\n');

  if (!dalamRepositori && _fromKlien.hasMatch(kode)) {
    hasil.add('$j: .from(...) hanya boleh di lib/data/repositories/');
  }
  if (RegExp(r'\.rpc\(').hasMatch(kode)) {
    hasil.add('$j: .rpc( dilarang');
  }
  if (RegExp(r'\.upsert\(').hasMatch(kode)) {
    hasil.add('$j: .upsert( dilarang');
  }
  for (final m in _rantaiTulis.allMatches(kode)) {
    final tabel = m.group(1)!.trim();
    final metode = m.group(3)!;
    if (antrean &&
        tabel == "'permintaan_analisa'" &&
        (metode == 'insert' || metode == 'update')) {
      continue;
    }
    if (analisaB && tabel == "'swing_analisa'" && metode == 'insert') {
      continue;
    }
    if (laptop &&
        tabel == "'permintaan_laptop'" &&
        (metode == 'insert' || metode == 'update')) {
      continue;
    }
    if (chatHp &&
        (tabel == "'chat_hp'" || tabel == "'chat_hp_pesan'") &&
        metode != 'upsert') {
      continue;
    }
    if (!boleh) {
      hasil.add('$j: rantai .from(...) memanggil insert/update/upsert/delete');
    } else if (metode == 'delete') {
      hasil.add('$j: .delete( dilarang (hanya nonaktifkan, bukan hapus)');
    } else if (metode != 'upsert' && !_tabelBolehDitulis.contains(tabel)) {
      hasil.add('$j: .$metode( hanya boleh pada tabel watchlist, bukan $tabel');
    }
  }
  // Edge Function bisa menulis, jadi pemanggilannya dibatasi seperti rantai
  // tulis.
  for (final m in _panggilFungsi.allMatches(kode)) {
    if (!antrean || m.group(1) != "'analisa-swing'") {
      hasil.add('$j: functions.invoke(${m.group(1)}) dilarang');
    }
  }
  // CG9: Storage hanya di repositori chat HP, hanya bucket gambar.
  final storage = RegExp(r'\.storage\b').allMatches(kode).length;
  if (storage > 0) {
    final bucket = RegExp(r'\.storage\s*\.from\(\s*([^)]*?)\s*\)')
        .allMatches(kode)
        .map((m) => m.group(1))
        .toList();
    if (!chatHp) {
      hasil.add('$j: .storage hanya boleh di chat_hp_repository.dart');
    } else if (bucket.length != storage ||
        bucket.any(
          (b) => b != 'bucketGambarChatHp' && b != "'chat-hp-gambar'",
        )) {
      hasil.add('$j: .storage hanya boleh pada bucket chat-hp-gambar');
    }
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
        expect(
          temukanPelanggaran('lib/data/repositories/a.dart', s),
          isNotEmpty,
        );
      });
    }

    test('.rpc: ditolak', () {
      expect(
        temukanPelanggaran('lib/data/repositories/a.dart', "c.rpc('f');"),
        isNotEmpty,
      );
    });

    test('.upsert di luar rantai from: tetap ditolak', () {
      expect(
        temukanPelanggaran('lib/data/repositories/a.dart', 'q.upsert(x);'),
        isNotEmpty,
      );
    });

    test('from(tabel) di luar repositori: ditolak', () {
      expect(
        temukanPelanggaran(
          'lib/features/x.dart',
          "c.from('watchlist').select('a');",
        ),
        isNotEmpty,
      );
    });

    test(
      'from dengan konstanta (bukan literal) pada rantai tulis: ditolak',
      () {
        const s = 'await _klien.from(WatchlistItem.tabel).insert({});';
        expect(
          temukanPelanggaran('lib/data/repositories/a.dart', s),
          isNotEmpty,
        );
      },
    );

    test('from dengan konstanta di luar repositori: ditolak', () {
      expect(
        temukanPelanggaran(
          'lib/features/x.dart',
          'c.from(Model.tabel).select(a);',
        ),
        isNotEmpty,
      );
    });

    test(
      'List.insert, Map.update, penyimpanan.delete bukan Supabase: lolos',
      () {
        const s = '''
daftar.insert(0, 1);
peta.update('a', (v) => v + 1);
await penyimpanan.delete(key: 'k');
final x = List.from(y);
''';
        expect(temukanPelanggaran('lib/data/supabase/a.dart', s), isEmpty);
      },
    );

    test('komentar tidak dihitung', () {
      expect(
        temukanPelanggaran(
          'lib/data/repositories/a.dart',
          "// contoh: c.from('x').insert({})\nfinal a = 1;",
        ),
        isEmpty,
      );
    });

    test('watchlist_* boleh menulis (P7)', () {
      const s = "await c.from('watchlist').insert({'ticker': 'BBCA'});";
      expect(
        temukanPelanggaran('lib/data/repositories/watchlist_live.dart', s),
        isEmpty,
      );
    });

    test('watchlist_* boleh insert dan update lewat WatchlistItem.tabel', () {
      const s = '''
await _klien
    .from(WatchlistItem.tabel)
    .update({'is_active': false})
    .eq('ticker', kode)
    .select('ticker');
''';
      expect(
        temukanPelanggaran('lib/data/repositories/watchlist_live.dart', s),
        isEmpty,
      );
    });

    test('watchlist_*: menulis ke tabel LAIN ditolak', () {
      const s = "await c.from('ml_prediction').insert({'a': 1});";
      expect(
        temukanPelanggaran('lib/data/repositories/watchlist_live.dart', s),
        isNotEmpty,
      );
    });

    test('watchlist_*: tabel lain lewat konstanta ditolak', () {
      const s = 'await c.from(PriceBar.tabel).update({});';
      expect(
        temukanPelanggaran('lib/data/repositories/watchlist_live.dart', s),
        isNotEmpty,
      );
    });

    test('watchlist_*: delete, upsert, dan rpc tetap ditolak', () {
      for (final s in [
        "await c.from('watchlist').delete().eq('a', 1);",
        "await c.from('watchlist').upsert({'a': 1});",
        "await c.rpc('f');",
      ]) {
        expect(
          temukanPelanggaran('lib/data/repositories/watchlist_live.dart', s),
          isNotEmpty,
          reason: s,
        );
      }
    });

    test(
      'watchlist_*: select lalu insert di pernyataan terpisah, keduanya sah',
      () {
        const s = '''
final ada = await c.from(WatchlistItem.tabel).select('ticker').limit(1);
final baru = await c.from('watchlist').insert({'ticker': k}).select('ticker');
''';
        expect(
          temukanPelanggaran('lib/data/repositories/watchlist_live.dart', s),
          isEmpty,
        );
      },
    );

    test(
      'berkas lain di repositori tidak boleh menulis walau namanya mirip',
      () {
        const s = "await c.from('watchlist').insert({'ticker': 'BBCA'});";
        expect(
          temukanPelanggaran('lib/data/repositories/data_watchlist.dart', s),
          isNotEmpty,
        );
      },
    );
  });

  group('pengecualian antrean analisa', () {
    const berkas = 'lib/data/repositories/permintaan_analisa_repository.dart';

    test('insert, update, dan analisa-swing di berkas antrean: lolos', () {
      const s = '''
await c.from('permintaan_analisa').insert({'ticker': k});
await c.from('permintaan_analisa').update({'status': 'batal'}).eq('id', id);
await c.functions.invoke('analisa-swing', body: {'id': id});
''';
      expect(temukanPelanggaran(berkas, s), isEmpty);
    });

    test('tabel lain, delete, upsert, rpc, dan fungsi lain: ditolak', () {
      for (final s in [
        "await c.from('swing_analisa').insert({'a': 1});",
        "await c.from('watchlist').insert({'a': 1});",
        "await c.from('permintaan_analisa').delete().eq('a', 1);",
        "await c.from('permintaan_analisa').upsert({'a': 1});",
        "await c.rpc('f');",
        "await c.functions.invoke('fungsi-lain');",
      ]) {
        expect(temukanPelanggaran(berkas, s), isNotEmpty, reason: s);
      }
    });

    test('berkas lain tidak ikut mendapat pengecualian', () {
      for (final s in [
        "await c.from('permintaan_analisa').insert({'ticker': k});",
        "await c.functions.invoke('analisa-swing', body: {'id': id});",
      ]) {
        expect(
          temukanPelanggaran('lib/data/repositories/a.dart', s),
          isNotEmpty,
          reason: s,
        );
      }
    });
  });

  group('pengecualian antrean ke laptop (permintaan_laptop)', () {
    const berkas = 'lib/data/repositories/permintaan_laptop_repository.dart';

    test('insert dan update permintaan_laptop di berkasnya: lolos', () {
      for (final s in [
        "await c.from('permintaan_laptop').insert({'jenis': 'naik'});",
        "await c.from('permintaan_laptop').update({'status': 'batal'}).eq('id', i);",
        "final b = await c.from('permintaan_laptop').select('id');",
      ]) {
        expect(temukanPelanggaran(berkas, s), isEmpty, reason: s);
      }
    });

    test(
      'delete, upsert, rpc, tabel lain, dan fungsi edge di berkas itu: ditolak',
      () {
        for (final s in [
          "await c.from('permintaan_laptop').delete().eq('id', i);",
          "await c.from('permintaan_laptop').upsert({'a': 1});",
          "await c.rpc('f');",
          "await c.from('swing_analisa').insert({'a': 1});",
          "await c.from('permintaan_analisa').insert({'a': 1});",
          "await c.from('watchlist').update({'a': 1});",
          "await c.functions.invoke('analisa-swing');",
        ]) {
          expect(temukanPelanggaran(berkas, s), isNotEmpty, reason: s);
        }
      },
    );

    test('berkas lain yang menulis permintaan_laptop tetap tertangkap', () {
      const s = "await c.from('permintaan_laptop').insert({'jenis': 'naik'});";
      for (final jalur in [
        'lib/data/repositories/a.dart',
        'lib/data/repositories/permintaan_laptop_repository.dart.bak',
        'lib/data/repositories/x/permintaan_laptop_repository_lain.dart',
        'lib/features/seluler/permintaan_laptop_repository.dart',
      ]) {
        expect(temukanPelanggaran(jalur, s), isNotEmpty, reason: jalur);
      }
    });
  });

  group('pengecualian chat dari HP (chat_hp, chat_hp_pesan)', () {
    const berkas = 'lib/data/repositories/chat_hp_repository.dart';

    test('insert, update, delete pada dua tabel chat di berkasnya: lolos', () {
      for (final s in [
        "await c.from('chat_hp').insert({'kode': 'BBCA'});",
        "await c.from('chat_hp').delete().eq('id', i);",
        "await c.from('chat_hp_pesan').insert({'pertanyaan': 'x'});",
        "await c.from('chat_hp_pesan').update({'status': 'batal'}).eq('id', i);",
        "await c.from('chat_hp_pesan').delete().eq('id', i);",
      ]) {
        expect(temukanPelanggaran(berkas, s), isEmpty, reason: s);
      }
    });

    test('upsert, rpc, tabel lain, dan fungsi edge di berkas itu: ditolak', () {
      for (final s in [
        "await c.from('chat_hp').upsert({'a': 1});",
        "await c.rpc('sapu_chat_hp');",
        "await c.from('watchlist').insert({'ticker': 'BBCA'});",
        "await c.from('swing_analisa').delete().eq('id', i);",
        "await c.functions.invoke('analisa-swing');",
      ]) {
        expect(temukanPelanggaran(berkas, s), isNotEmpty, reason: s);
      }
    });

    test('berkas lain yang menulis tabel chat tetap tertangkap', () {
      const s = "await c.from('chat_hp').delete().eq('id', i);";
      for (final j in [
        'lib/data/repositories/chat_hp_repository_lain.dart',
        'lib/features/chat_hp/chat_hp_repository.dart',
        'lib/data/repositories/chat_hp_repository_contoh.dart',
      ]) {
        expect(temukanPelanggaran(j, s), isNotEmpty, reason: j);
      }
    });
  });

  group('Storage (CG9)', () {
    const berkas = 'lib/data/repositories/chat_hp_repository.dart';

    test('bucket gambar di repositori chat: lolos', () {
      for (final s in [
        'await c.storage.from(bucketGambarChatHp).uploadBinary(n, b);',
        "await c.storage\n    .from('chat-hp-gambar')\n    .remove([n]);",
      ]) {
        expect(temukanPelanggaran(berkas, s), isEmpty, reason: s);
      }
    });

    test('bucket lain, atau .storage tanpa from: ditolak', () {
      for (final s in [
        "await c.storage.from('lain').download(n);",
        "await c.storage.createBucket('x');",
        'final s = c.storage;',
      ]) {
        expect(temukanPelanggaran(berkas, s), isNotEmpty, reason: s);
      }
    });

    test('berkas lain memakai .storage: ditolak', () {
      expect(
        temukanPelanggaran(
          'lib/data/repositories/lain.dart',
          'await c.storage.from(bucketGambarChatHp).download(n);',
        ),
        isNotEmpty,
      );
    });
  });

  group('pengecualian analisa B (insert swing_analisa)', () {
    const berkas = 'lib/data/repositories/analisa_b_repository_live.dart';
    const insert = "await c.from('swing_analisa').insert({'ticker': k});";

    test('insert ke swing_analisa di berkas live B: lolos', () {
      expect(temukanPelanggaran(berkas, insert), isEmpty);
      const bertingkat = '''
await _klien
    .from('swing_analisa')
    .insert(payload)
    .timeout(_batasWaktu);
''';
      expect(temukanPelanggaran(berkas, bertingkat), isEmpty);
    });

    test('select di berkas live B: lolos', () {
      const s =
          "final b = await c.from('swing_analisa').select('id').limit(1);";
      expect(temukanPelanggaran(berkas, s), isEmpty);
    });

    test(
      'update, delete, upsert, rpc, dan tabel lain di berkas B: ditolak',
      () {
        for (final s in [
          "await c.from('swing_analisa').update({'a': 1}).eq('id', i);",
          "await c.from('swing_analisa').delete().eq('id', i);",
          "await c.from('swing_analisa').upsert({'a': 1});",
          "await c.rpc('f');",
          "await c.from('watchlist').insert({'a': 1});",
          "await c.from('permintaan_analisa').insert({'a': 1});",
          "await c.from('swing_status').insert({'a': 1});",
          'await c.from(SwingStatus.tabel).insert({});',
        ]) {
          expect(temukanPelanggaran(berkas, s), isNotEmpty, reason: s);
        }
      },
    );

    test('berkas lain yang insert ke swing_analisa tetap tertangkap', () {
      for (final jalur in [
        'lib/data/repositories/a.dart',
        'lib/data/repositories/analisa_b_repository_contoh.dart',
        'lib/data/repositories/swing_repository_live.dart',
        'lib/data/repositories/watchlist_swing.dart',
        'lib/data/repositories/analisa_b_repository_live.dart.bak',
        'lib/data/repositories/x/analisa_b_repository_live_lain.dart',
        'lib/features/analisa_b/analisa_b_repository_live.dart',
      ]) {
        expect(temukanPelanggaran(jalur, insert), isNotEmpty, reason: jalur);
      }
    });

    test('pengecualian tidak berlaku untuk antrean maupun fungsi edge', () {
      expect(
        temukanPelanggaran(
          berkas,
          "await c.functions.invoke('analisa-swing', body: {'id': id});",
        ),
        isNotEmpty,
      );
    });
  });

  test('seluruh lib/ lolos kebijakan hanya-membaca', () {
    final pelanggaran = <String>[];
    for (final berkas
        in Directory('lib')
            .listSync(recursive: true)
            .whereType<File>()
            .where((f) => f.path.endsWith('.dart'))) {
      pelanggaran.addAll(
        temukanPelanggaran(berkas.path, berkas.readAsStringSync()),
      );
    }
    expect(pelanggaran, isEmpty, reason: pelanggaran.join('\n'));
  });
}
