// Repositori baca-saja public.kondisi_jenuh_harian (SQL 025, USULAN, BELUM
// DITERAPKAN). Query diuji lewat klien HTTP tiruan; angka di sini karangan.
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:zystock/core/pemindai/jenuh_bawah.dart';
import 'package:zystock/data/repositories/harga_repository_contoh.dart';
import 'package:zystock/data/repositories/harian_saham_repository_contoh.dart';
import 'package:zystock/data/repositories/kondisi_jenuh_repository_contoh.dart';
import 'package:zystock/data/repositories/kondisi_jenuh_repository_live.dart';

const _baris = <String, dynamic>{
  'kode': 'BBCA',
  'tanggal': '2026-12-23',
  'terhitung': true,
  'kondisi': 'berbalik',
  'mulai': '2026-12-21',
  'umur_bar': 2,
  'support': '5650',
  's_momentum': true,
  's_harga': true,
  's_volume': false,
  'nilai_rata20': 412000000000,
};

SupabaseClient _klien(Future<http.Response> Function(http.Request r) tangani) =>
    SupabaseClient(
      'https://contoh.invalid',
      'bukan-kunci',
      httpClient: MockClient(tangani),
    );

http.Response _jawab(Object isi, int kode, http.Request r) => http.Response(
  jsonEncode(isi),
  kode,
  request: r,
  headers: {'content-type': 'application/json'},
);

void main() {
  group('susun', () {
    test('memetakan kolom SQL 025', () {
      final j = KondisiJenuhRepositoryLive.susun([_baris]).single;
      expect(j.kode, 'BBCA');
      expect(j.tanggal, DateTime.utc(2026, 12, 23));
      expect(j.terhitung, isTrue);
      expect(j.kondisi, KondisiJenuh.berbalik);
      expect(j.mulai, DateTime.utc(2026, 12, 21));
      expect(j.umurBar, 2);
      expect(j.support, 5650);
      expect(j.syaratBerbalik!.terpenuhi, 2);
      expect(j.syaratBerbalik!.volume, isFalse);
      expect(j.nilaiRata20, 412000000000);
    });

    test('NULL tetap null; tanpa kondisi bukan "belum dihitung"', () {
      final j = KondisiJenuhRepositoryLive.susun([
        {
          ..._baris,
          'kondisi': null,
          'mulai': null,
          'umur_bar': null,
          'support': null,
          's_momentum': null,
          'nilai_rata20': null,
        },
      ]).single;
      expect(j.terhitung, isTrue);
      expect(j.kondisi, isNull);
      expect(j.umurBar, isNull);
      expect(j.support, isNull);
      expect(j.syaratBerbalik, isNull);
      expect(j.nilaiRata20, isNull);
    });

    test('terhitung false atau kosong = belum dihitung', () {
      for (final t in [false, null]) {
        final j = KondisiJenuhRepositoryLive.susun([
          {..._baris, 'terhitung': t},
        ]).single;
        expect(j.terhitung, isFalse, reason: '$t');
      }
    });

    test('kondisi asing tidak dibaca sebagai "tidak ada kondisi"', () {
      final j = KondisiJenuhRepositoryLive.susun([
        {..._baris, 'kondisi': 'beli'},
      ]).single;
      expect(j.kondisi, isNull);
      expect(j.terhitung, isFalse);
    });

    test('baris tanpa kode diabaikan', () {
      expect(
        KondisiJenuhRepositoryLive.susun([
          {..._baris, 'kode': null},
          {..._baris, 'kode': ''},
          _baris,
        ]),
        hasLength(1),
      );
    });
  });

  group('live', () {
    test('GET saja, kolom disebut satu per satu, tanpa select *', () async {
      final urutan = <Uri>[];
      final repo = KondisiJenuhRepositoryLive(
        _klien((r) async {
          expect(r.method, 'GET', reason: 'hanya membaca');
          urutan.add(r.url);
          final dari = int.parse(r.url.queryParameters['offset'] ?? '0');
          return _jawab(dari == 0 ? [_baris] : <Object>[], 200, r);
        }),
      );
      expect((await repo.semua()).single.kode, 'BBCA');
      expect(urutan.first.pathSegments.last, 'kondisi_jenuh_harian');
      expect(urutan.first.queryParameters['select']!.split(','), [
        'kode',
        'tanggal',
        'terhitung',
        'kondisi',
        'mulai',
        'umur_bar',
        'support',
        's_momentum',
        's_harga',
        's_volume',
        'nilai_rata20',
      ]);
    });

    test('JB17 tabel belum ada = daftar kosong', () async {
      final repo = KondisiJenuhRepositoryLive(
        _klien(
          (r) async => _jawab(
            {
              'code': 'PGRST205',
              'message':
                  "Could not find the table 'public.kondisi_jenuh_harian' in "
                  'the schema cache',
            },
            404,
            r,
          ),
        ),
      );
      expect(await repo.semua(), isEmpty);
    });

    test('galat lain dilempar, tidak disamarkan menjadi kosong', () async {
      final repo = KondisiJenuhRepositoryLive(
        _klien(
          (r) async => _jawab(
            {
              'code': '42501',
              'message': 'permission denied for table kondisi_jenuh_harian',
            },
            403,
            r,
          ),
        ),
      );
      await expectLater(repo.semua(), throwsA(isA<PostgrestException>()));
    });
  });

  group('contoh', () {
    test('dihitung dari bar contoh dengan hitungJenuhBawah (J1)', () async {
      final semua = await const KondisiJenuhRepositoryContoh().semua();
      final harian = await const HarianSahamRepositoryContoh().semua();
      expect([for (final j in semua) j.kode], [for (final b in harian) b.kode]);
      for (final j in semua) {
        final bar = await const HargaRepositoryContoh().bar(j.kode);
        final hasil = hitungJenuhBawah(bar);
        final t = hasil.terakhir;
        expect(j.terhitung, t != null, reason: j.kode);
        expect(j.kondisi, t?.kondisi, reason: j.kode);
        expect(j.support, t?.support, reason: j.kode);
        expect(j.umurBar, t?.umurBar, reason: j.kode);
        // JB17: tanggalnya sama dengan angka harian contoh.
        if (j.terhitung) {
          final b = harian.firstWhere((b) => b.kode == j.kode);
          expect(j.berlakuPada(b.tanggal), isTrue, reason: j.kode);
        }
      }
      expect(semua.where((j) => j.terhitung), isNotEmpty);
    });
  });
}
