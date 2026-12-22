import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:zystock/core/swing/analisa_b/konstanta_analisa_b.dart';
import 'package:zystock/core/swing/analisa_b/payload_simpan_analisa_b.dart';
import 'package:zystock/core/swing/istilah_swing.dart';
import 'package:zystock/data/repositories/analisa_b_repository.dart';
import 'package:zystock/data/repositories/analisa_b_repository_live.dart';

/// Server HTTP tiruan: query dan isi POST sungguhan yang disusun repositori
/// ditangkap, tanpa jaringan dan tanpa Supabase.
class _Server {
  _Server({this.balasGet = const [], this.balasPost});

  final List<Map<String, dynamic>> balasGet;
  final http.Response Function()? balasPost;
  final permintaan = <http.Request>[];

  late final SupabaseClient klien = SupabaseClient(
    'https://contoh.invalid',
    'bukan-kunci',
    httpClient: MockClient((r) async {
      permintaan.add(r);
      if (r.method == 'POST') {
        // Paket postgrest membaca `response.request`; tiruan harus mengisinya.
        final b = balasPost?.call() ?? http.Response('', 201);
        return http.Response(
          b.body,
          b.statusCode,
          headers: b.headers,
          request: r,
        );
      }
      return http.Response(
        jsonEncode(balasGet),
        200,
        headers: {'content-type': 'application/json; charset=utf-8'},
        request: r,
      );
    }),
  );

  Iterable<http.Request> get gets => permintaan.where((r) => r.method == 'GET');
  Iterable<http.Request> get posts =>
      permintaan.where((r) => r.method == 'POST');
}

http.Response _galat(int status, String kode) => http.Response(
  jsonEncode({
    'code': kode,
    'message': 'pesan tiruan',
    'details': null,
    'hint': null,
  }),
  status,
  headers: {'content-type': 'application/json; charset=utf-8'},
);

AnalisaBUntukSimpan _baru() => AnalisaBUntukSimpan(
  ticker: 'BBCA',
  tanggalAcuan: DateTime.utc(2026, 12, 14),
  bias: BiasSwing.naik,
  arah: ArahSwing.naik,
  zonaBawah: 8700,
  zonaAtas: 8800,
  sl: 8400,
  tp1: 9200,
  tp2: 9600,
  keyakinan: 4,
  argumen: const [
    ArgumenSwing(SumberArgumen.teknikal, 'Di atas MA20.'),
    ArgumenSwing(SumberArgumen.konteks, 'IHSG naik.'),
  ],
  syaratBatal: 'Batal bila tutup di bawah 8500.',
  levelBatal: 8500,
);

void main() {
  // 15 Des 2026 10.00 WIB.
  DateTime sekarang() => DateTime.utc(2026, 12, 15, 3);

  group('AnalisaBRepositoryLive: pembacaan', () {
    test('adaAnalisaB menyusun filter ticker, tanggal, rule_version', () async {
      final s = _Server(
        balasGet: [
          {'id': 'x'},
        ],
      );
      final r = AnalisaBRepositoryLive(s.klien, sekarang: sekarang);
      expect(await r.adaAnalisaB('BBCA', DateTime.utc(2026, 12, 14)), isTrue);
      final q = s.gets.single.url.queryParameters;
      expect(q['select'], 'id');
      expect(q['ticker'], 'eq.BBCA');
      expect(q['tanggal'], 'eq.2026-12-14');
      expect(
        q['rule_version'],
        'in.("swing-claude-cli-v1","swing-claude-cli-v2","swing-claude-cli-v3")',
      );
      expect(s.gets.single.url.pathSegments.last, 'swing_analisa');
    });

    test('adaAnalisaB: kosong berarti belum ada', () async {
      final s = _Server();
      final r = AnalisaBRepositoryLive(s.klien, sekarang: sekarang);
      expect(await r.adaAnalisaB('BBCA', DateTime.utc(2026, 12, 14)), isFalse);
    });

    test('jumlahAnalisaBHariIni memakai batas hari WIB dalam UTC', () async {
      final s = _Server(
        balasGet: [
          {'id': '1'},
          {'id': '2'},
        ],
      );
      final r = AnalisaBRepositoryLive(s.klien, sekarang: sekarang);
      expect(await r.jumlahAnalisaBHariIni(), 2);
      final u = s.gets.single.url;
      expect(
        u.queryParameters['rule_version'],
        'in.("swing-claude-cli-v1","swing-claude-cli-v2","swing-claude-cli-v3")',
      );
      final created = u.queryParametersAll['created_at']!;
      expect(created, hasLength(2));
      expect(created, contains('gte.2026-12-14T17:00:00.000Z'));
      expect(created, contains('lt.2026-12-15T17:00:00.000Z'));
    });

    test(
      'analisaTerakhir: urut tanggal lalu created_at, versi apa pun',
      () async {
        final s = _Server(
          balasGet: [
            {'id': 'abc'},
          ],
        );
        final r = AnalisaBRepositoryLive(s.klien, sekarang: sekarang);
        expect(await r.analisaTerakhir('BBCA'), 'abc');
        final u = s.gets.single.url;
        expect(u.queryParameters['ticker'], 'eq.BBCA');
        expect(u.queryParameters.containsKey('rule_version'), isFalse);
        expect(
          u.queryParameters['order'],
          'tanggal.desc.nullslast,created_at.desc.nullslast',
        );
        expect(u.queryParameters['limit'], '1');
      },
    );

    test('analisaTerakhir: tanpa riwayat null', () async {
      final r = AnalisaBRepositoryLive(_Server().klien, sekarang: sekarang);
      expect(await r.analisaTerakhir('BBCA'), isNull);
    });

    test('semua pembacaan memakai kolom eksplisit, bukan *', () async {
      final s = _Server();
      final r = AnalisaBRepositoryLive(s.klien, sekarang: sekarang);
      await r.adaAnalisaB('BBCA', DateTime.utc(2026, 12, 14));
      await r.jumlahAnalisaBHariIni();
      await r.analisaTerakhir('BBCA');
      for (final g in s.gets) {
        expect(g.url.queryParameters['select'], isNot('*'));
        expect(g.url.queryParameters['select'], isNotEmpty);
      }
    });
  });

  group('AnalisaBRepositoryLive: simpanAnalisaB (G15)', () {
    test(
      'POST hanya berisi 15 kolom berhak dan menggantikan_id terisi',
      () async {
        final s = _Server(
          balasGet: [
            {'id': 'lama-1'},
          ],
        );
        final r = AnalisaBRepositoryLive(s.klien, sekarang: sekarang);
        final hasil = await r.simpanAnalisaB(_baru());
        expect(hasil.menggantikanId, 'lama-1');
        final post = s.posts.single;
        expect(post.url.pathSegments.last, 'swing_analisa');
        final badan = jsonDecode(post.body);
        // Satu objek, bukan daftar: tidak ada upsert massal.
        expect(badan, isA<Map<String, dynamic>>());
        final m = badan as Map<String, dynamic>;
        expect(m.keys.toSet(), kolomInsertAnalisaB.toSet());
        for (final k in kolomTerlarangInsertAnalisaB) {
          expect(m.containsKey(k), isFalse, reason: k);
        }
        expect(m['rule_version'], ruleVersionAnalisaB);
        expect(m['tanggal'], '2026-12-14');
        expect(m['menggantikan_id'], 'lama-1');
        expect(m['bias'], 'naik');
        // Insert polos: tanpa on_conflict (upsert) dan tanpa minta baris balik.
        expect(post.url.queryParameters.containsKey('on_conflict'), isFalse);
        expect(post.headers['Prefer'] ?? '', isNot(contains('resolution')));
      },
    );

    test('tanpa riwayat: menggantikan_id null', () async {
      final s = _Server();
      final r = AnalisaBRepositoryLive(s.klien, sekarang: sekarang);
      final hasil = await r.simpanAnalisaB(_baru());
      expect(hasil.menggantikanId, isNull);
      final m = jsonDecode(s.posts.single.body) as Map<String, dynamic>;
      expect(m['menggantikan_id'], isNull);
    });

    test('tidak ada permintaan selain GET dan satu POST', () async {
      final s = _Server();
      await AnalisaBRepositoryLive(
        s.klien,
        sekarang: sekarang,
      ).simpanAnalisaB(_baru());
      expect(s.permintaan.map((r) => r.method).toSet(), {'GET', 'POST'});
      expect(s.posts, hasLength(1));
    });

    test('batal diperiksa sesudah GET: tanpa POST (G12)', () async {
      final s = _Server();
      final r = AnalisaBRepositoryLive(s.klien, sekarang: sekarang);
      var getSaatDiperiksa = 0;
      await expectLater(
        r.simpanAnalisaB(
          _baru(),
          dibatalkan: () {
            getSaatDiperiksa = s.gets.length;
            return true;
          },
        ),
        throwsA(isA<SimpanAnalisaBDibatalkan>()),
      );
      expect(getSaatDiperiksa, 1);
      expect(s.posts, isEmpty);
    });

    test('409 kode 23505 menjadi SudahAdaAnalisaB', () async {
      final s = _Server(balasPost: () => _galat(409, '23505'));
      final r = AnalisaBRepositoryLive(s.klien, sekarang: sekarang);
      await expectLater(
        r.simpanAnalisaB(_baru()),
        throwsA(isA<SudahAdaAnalisaB>()),
      );
    });

    test('403 kode 42501 menjadi IzinBelumTerpasangAnalisaB', () async {
      final s = _Server(balasPost: () => _galat(403, '42501'));
      final r = AnalisaBRepositoryLive(s.klien, sekarang: sekarang);
      await expectLater(
        r.simpanAnalisaB(_baru()),
        throwsA(isA<IzinBelumTerpasangAnalisaB>()),
      );
    });

    test('kode lain menjadi GalatUmumAnalisaB dengan penyebab asli', () async {
      final s = _Server(balasPost: () => _galat(400, '23514'));
      final r = AnalisaBRepositoryLive(s.klien, sekarang: sekarang);
      await expectLater(
        r.simpanAnalisaB(_baru()),
        throwsA(
          isA<GalatUmumAnalisaB>()
              .having((g) => g.penyebab, 'penyebab', isA<PostgrestException>())
              .having((g) => g.pesan, 'pesan', contains('23514')),
        ),
      );
    });
  });

  group('petaGalatSimpan', () {
    GalatSimpanAnalisaB peta(Object e) =>
        AnalisaBRepositoryLive.petaGalatSimpan(e);

    test('23505, 42501, dan kode lain', () {
      expect(
        peta(const PostgrestException(message: 'm', code: '23505')),
        isA<SudahAdaAnalisaB>(),
      );
      expect(
        peta(const PostgrestException(message: 'm', code: '42501')),
        isA<IzinBelumTerpasangAnalisaB>(),
      );
      expect(
        peta(const PostgrestException(message: 'm', code: '23514')),
        isA<GalatUmumAnalisaB>(),
      );
      expect(
        peta(const PostgrestException(message: 'm')),
        isA<GalatUmumAnalisaB>(),
      );
    });

    test('penyebab asli disimpan', () {
      const asli = PostgrestException(message: 'm', code: '23505');
      expect(peta(asli).penyebab, same(asli));
    });

    test('jaringan, waktu habis, sesi, dan galat tak dikenal: galat umum', () {
      for (final e in <Object>[
        const SocketException('x'),
        TimeoutException('x'),
        const AuthException('x'),
        StateError('x'),
      ]) {
        final g = peta(e);
        expect(g, isA<GalatUmumAnalisaB>(), reason: '${e.runtimeType}');
        expect(g.penyebab, same(e));
        expect(g.pesan, isNotEmpty);
      }
    });

    test('galat yang sudah bertipe tidak dibungkus ulang', () {
      const g = SudahAdaAnalisaB();
      expect(peta(g), same(g));
    });

    test('pencocokan tuntas atas tipe sealed', () {
      String teks(GalatSimpanAnalisaB g) => switch (g) {
        SudahAdaAnalisaB() => 'ada',
        IzinBelumTerpasangAnalisaB() => 'izin',
        GalatUmumAnalisaB() => 'umum',
      };
      expect(teks(const SudahAdaAnalisaB()), 'ada');
    });
  });
}
