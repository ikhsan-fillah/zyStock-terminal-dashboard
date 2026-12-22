import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:zystock/data/models/freshness_row.dart';
import 'package:zystock/data/models/fundamental_models.dart';
import 'package:zystock/data/models/json_helper.dart';
import 'package:zystock/data/models/price_bar.dart';
import 'package:zystock/data/repositories/fundamental_repository_contoh.dart';
import 'package:zystock/data/repositories/fundamental_repository_live.dart';

const _kolomTerlarang = [
  'per_ttm',
  'pbv',
  'market_cap',
  'dividen_yield',
  'harga_source',
  'harga_captured_at',
];

/// Klien tiruan: menangkap permintaan dan menjawab dari memori.
class _Server {
  _Server(this.jawaban);

  final Map<String, List<Map<String, Object?>>> jawaban;
  final permintaan = <Uri>[];
  final metode = <String>[];

  late final SupabaseClient klien = SupabaseClient(
    'https://contoh.invalid',
    'bukan-kunci',
    httpClient: MockClient((r) async {
      permintaan.add(r.url);
      metode.add(r.method);
      return http.Response(
        jsonEncode(jawaban[r.url.pathSegments.last] ?? const []),
        200,
        headers: {'content-type': 'application/json'},
        request: r,
      );
    }),
  );

  Map<String, String> kueri(String tabel) => permintaan
      .firstWhere((u) => u.pathSegments.last == tabel)
      .queryParameters;
}

void main() {
  group('parser', () {
    test('angka sebagai angka atau teks; null tetap null, "0" tetap 0', () {
      final s = FundamentalSnapshot.fromJson({
        'ticker': 'BBCA',
        'periode_kode': '2026-Q3',
        'eps_ttm': '481.49',
        'nilai_buku_per_saham': 2299.08,
        'dividen_ttm': '0',
        'saham_beredar': 123280000000,
        'roe_ttm': null,
        'free_float': '',
      });
      expect(s.epsTtm, 481.49);
      expect(s.nilaiBukuPerSaham, 2299.08);
      expect(s.dividenTtm, 0);
      expect(s.sahamBeredar, 123280000000);
      expect(s.roeTtm, isNull);
      expect(s.freeFloat, isNull);
      expect(s.der, isNull);

      final k = Kepemilikan.fromJson({
        'ticker': 'BBCA',
        'periode_bulan': '2026-10-01',
        'jumlah_pemegang': '123456',
        'jumlah_pemegang_perubahan': -12,
      });
      expect(k.jumlahPemegang, 123456);
      expect(k.jumlahPemegangPerubahan, -12);
      expect(k.persenPublik, isNull);
    });

    test('nilai rusak tidak diam-diam menjadi null', () {
      expect(
        () => KuartalLaba.fromJson({
          'periode_kode': '2026-Q3',
          'laba_bersih': 'abc',
        }),
        throwsA(isA<ParsingGalat>()),
      );
    });

    test('kolom Yahoo tidak diminta', () {
      for (final k in _kolomTerlarang) {
        expect(
          FundamentalSnapshot.kolomSelect.split(', '),
          isNot(contains(k)),
        );
      }
    });
  });

  group('susun', () {
    test('snapshot tanpa source dianggap belum ada', () {
      final d = FundamentalRepositoryLive.susun(
        snapshot: [
          {'ticker': 'BBCA', 'periode_kode': '2026-Q3', 'eps_ttm': 1},
        ],
      );
      expect(d.snapshot, isNull);
    });

    test('kuartal urut naik, pemegang urut persen menurun', () {
      final d = FundamentalRepositoryLive.susun(
        kuartal: [
          {'periode_kode': '2026-Q3'},
          {'periode_kode': '2025-Q4'},
        ],
        pemegang: [
          {'nama_pemegang': 'B', 'persen': 0.1},
          {'nama_pemegang': 'C', 'persen': null},
          {'nama_pemegang': 'A', 'persen': '0.5'},
        ],
      );
      expect(d.kuartal.map((q) => q.periodeKode), ['2025-Q4', '2026-Q3']);
      expect(d.pemegang.map((p) => p.nama), ['A', 'B', 'C']);
    });
  });

  group('live (klien tiruan)', () {
    test('kueri: kolom eksplisit, saringan source, urutan, batas', () async {
      final server = _Server({
        'fundamental_kepemilikan': [
          {'ticker': 'BBCA', 'periode_bulan': '2026-10-01'},
        ],
      });
      await FundamentalRepositoryLive(server.klien).baca('BBCA');

      expect(server.metode.toSet(), {'GET'});
      expect(server.permintaan.map((u) => u.pathSegments.last), [
        'fundamental_snapshot',
        'fundamental_kuartal',
        'fundamental_kepemilikan',
        'fundamental_pemegang',
      ]);
      for (final u in server.permintaan) {
        final select = u.queryParameters['select']!;
        expect(select, isNot('*'));
        for (final k in _kolomTerlarang) {
          expect(select.split(','), isNot(contains(k)));
        }
        expect(u.queryParameters['ticker'], 'eq.BBCA');
      }

      final snap = server.kueri('fundamental_snapshot');
      expect(snap['source'], 'not.is.null');
      expect(snap['order'], startsWith('periode_kode.desc'));
      expect(snap['limit'], '12');
      final q = server.kueri('fundamental_kuartal');
      expect(q['order'], startsWith('periode_kode.desc'));
      expect(q['limit'], '8');
      final k = server.kueri('fundamental_kepemilikan');
      expect(k['order'], startsWith('periode_bulan.desc'));
      expect(k['limit'], '1');
      expect(
        server.kueri('fundamental_pemegang')['periode_bulan'],
        'eq.2026-10-01',
      );
    });

    test('tabel kosong: semua kosong dan pemegang tidak diminta', () async {
      final server = _Server(const {});
      final d = await FundamentalRepositoryLive(server.klien).baca('BBRI');
      expect(d.snapshot, isNull);
      expect(d.kuartal, isEmpty);
      expect(d.kepemilikan, isNull);
      expect(d.pemegang, isEmpty);
      expect(server.permintaan, hasLength(3));
    });
  });

  group('contoh', () {
    const repo = FundamentalRepositoryContoh();

    test('BBCA, CUAN, MMIX berisi; BBRI kosong', () async {
      for (final k in ['BBCA', 'CUAN', 'MMIX']) {
        final d = await repo.baca(k);
        expect(d.snapshot, isNotNull, reason: k);
        expect(d.kuartal, hasLength(8), reason: k);
        expect(d.pemegang, isNotEmpty, reason: k);
        final jumlah = d.pemegang.fold<double>(0, (a, p) => a + p.persen!);
        expect(jumlah, lessThan(1), reason: k);
      }
      final kosong = await repo.baca('BBRI');
      expect(kosong.snapshot, isNull);
      expect(kosong.kuartal, isEmpty);
    });

    test('deterministik dan memuat kasus tepi', () async {
      final a = await repo.baca('MMIX');
      final b = await repo.baca('MMIX');
      expect(a.snapshot!.epsTtm, b.snapshot!.epsTtm);
      expect(a.snapshot!.epsTtm, isNegative);
      expect(a.snapshot!.dividenTtm, isNull);
      expect(a.kuartal.any((q) => q.labaBersih! < 0), isTrue);
      expect((await repo.baca('CUAN')).snapshot!.dividenTtm, 0);
      expect((await repo.baca('BBCA')).pemegang, hasLength(9));
    });
  });

  group('harga acuan', () {
    PriceBar bar(double? close) => PriceBar(
      ticker: 'BBCA',
      tradeDate: DateTime.utc(2026, 11, 17),
      close: close,
      source: 'yahoo',
    );
    FreshnessRow segar(String status) => FreshnessRow(
      ticker: 'BBCA',
      isMacro: false,
      lastDate: DateTime.utc(2026, 11, 17),
      refDate: DateTime.utc(2026, 11, 17),
      lagDays: 0,
      nBars: 1,
      status: status,
    );

    test('penutupan terbaru; basi hanya bila status basi', () {
      expect(HargaAcuan.dari([bar(100)], segar('segar'))!.basi, isFalse);
      expect(HargaAcuan.dari([bar(100)], segar('basi'))!.basi, isTrue);
      expect(HargaAcuan.dari([bar(100)], null)!.close, 100);
    });

    test('tanpa bar atau tanpa penutupan: null', () {
      expect(HargaAcuan.dari(const [], null), isNull);
      expect(HargaAcuan.dari([bar(null)], null), isNull);
    });
  });
}
