import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:zystock/core/config/app_config.dart';
import 'package:zystock/core/config/fitur.dart';
import 'package:zystock/core/idx/kode_saham.dart';
import 'package:zystock/data/repositories/berita_repository_live.dart';
import 'package:zystock/data/repositories/providers.dart';
import 'package:zystock/features/berita/data_berita.dart';
import 'package:zystock/features/berita/logika_berita.dart';

/// Isi tabel tiruan. Bentuk kolom mengikuti `sql/009` (repo ML); nilai `source`
/// dari kode news-ingest versi RSS (belum dicek di database, lihat PERLU DICEK
/// di `BeritaRepositoryLive`).
Map<String, dynamic> _item(int id, String terbit, String source) => {
  'id': id,
  'url': 'https://contoh.invalid/$id',
  'title': 'Judul $id',
  'source': source,
  'published_at': terbit,
  'snippet': null,
  'fetched_at': '2026-11-24T10:00:00Z',
  'sentiment_label': null,
  'sentiment_score': null,
  'summary_ai': null,
  'model': null,
  'prompt_version': null,
};

final _tabelItem = [
  // 2 dan 3 terbit pada detik yang sama: urutan harus jatuh ke id menurun.
  _item(1, '2026-11-24T08:00:00Z', 'Investor.id'),
  _item(2, '2026-11-24T10:00:00Z', 'CNBC Indonesia'),
  _item(3, '2026-11-24T10:00:00Z', 'Bloomberg Technoz'),
  _item(4, '2026-11-24T09:00:00Z', 'IDX Channel'),
  _item(5, '2026-11-23T09:00:00Z', 'Kontan'),
];

const _tabelTicker = [
  {'news_id': 1, 'ticker': 'IHSG'},
  {'news_id': 2, 'ticker': 'IHSG'},
  {'news_id': 2, 'ticker': 'BBCA'},
  {'news_id': 3, 'ticker': 'BBCA'},
  {'news_id': 4, 'ticker': 'TLKM'},
];

/// Klien Supabase tiruan: HTTP ditangani di memori, jadi query sungguhan yang
/// disusun repositori (tabel, filter, urutan, halaman) ikut diuji.
class _Server {
  final permintaan = <Uri>[];
  final metode = <String>[];

  List<String> get tabelDibaca => [
    for (final u in permintaan) u.pathSegments.last,
  ];

  late final SupabaseClient klien = SupabaseClient(
    'https://contoh.invalid',
    'bukan-kunci',
    httpClient: MockClient(_tangani),
  );

  Future<http.Response> _tangani(http.Request r) async {
    permintaan.add(r.url);
    metode.add(r.method);
    final tabel = r.url.pathSegments.last;
    var baris = [
      ...switch (tabel) {
        'news_item' => _tabelItem,
        'news_ticker' => _tabelTicker,
        _ => throw StateError('tabel tak terduga: $tabel'),
      },
    ];
    final q = r.url.queryParameters;
    for (final e in q.entries) {
      if (e.value.startsWith('eq.')) {
        baris = [
          for (final b in baris)
            if ('${b[e.key]}' == e.value.substring(3)) b,
        ];
      } else if (e.value.startsWith('in.(')) {
        final nilai = e.value.substring(4, e.value.length - 1).split(',');
        baris = [
          for (final b in baris)
            if (nilai.contains('${b[e.key]}')) b,
        ];
      }
    }
    final urut = (r.url.queryParametersAll['order'] ?? const [])
        .expand((o) => o.split(','))
        .toList();
    int banding(Object? a, Object? b) =>
        a is num && b is num ? a.compareTo(b) : '$a'.compareTo('$b');
    baris.sort((a, b) {
      for (final o in urut) {
        final p = o.split('.');
        final c = banding(a[p[0]], b[p[0]]);
        if (c != 0) return p[1] == 'desc' ? -c : c;
      }
      return 0;
    });
    final dari = int.tryParse(q['offset'] ?? '') ?? 0;
    final batas = int.tryParse(q['limit'] ?? '');
    var hasil = dari >= baris.length
        ? <Map<String, dynamic>>[]
        : baris.sublist(dari);
    if (batas != null && hasil.length > batas) hasil = hasil.sublist(0, batas);
    return http.Response(
      jsonEncode(hasil),
      200,
      request: r,
      headers: {'content-type': 'application/json; charset=utf-8'},
    );
  }
}

void main() {
  group('BeritaRepositoryLive dengan klien tiruan (news_item, news_ticker)', () {
    test(
      'tanpa filter: terbaru dulu, id menurun sebagai pemutus seri',
      () async {
        final s = _Server();
        final hasil = await BeritaRepositoryLive(s.klien).berita();
        expect([for (final b in hasil) b.id], ['3', '2', '4', '1', '5']);
        expect(s.tabelDibaca.toSet(), {'news_item', 'news_ticker'});
        final minta = s.permintaan.firstWhere(
          (u) => u.pathSegments.last == 'news_item',
        );
        // Paket menambahkan ".nullslast"; yang diuji: arah menurun dan
        // published_at lebih dulu dari id.
        expect(
          minta.queryParametersAll['order']!.join(','),
          matches(RegExp(r'^published_at\.desc(\.\w+)?,id\.desc(\.\w+)?$')),
        );
      },
    );

    test(
      'kode saham dari news_ticker; IHSG dibedakan; satu berita banyak ticker',
      () async {
        final s = _Server();
        final hasil = {
          for (final b in await BeritaRepositoryLive(s.klien).berita()) b.id: b,
        };
        expect(hasil['1']!.kodeSaham, kodeIhsgYahoo, reason: 'hanya IHSG');
        expect(hasil['1']!.kodeTag, [kodeIhsgYahoo]);
        expect(hasil['2']!.kodeSaham, 'BBCA', reason: 'saham didahulukan');
        expect(hasil['2']!.kodeTag, ['BBCA', kodeIhsgYahoo]);
        expect(hasil['3']!.kodeSaham, 'BBCA');
        expect(hasil['4']!.kodeSaham, 'TLKM');
        expect(hasil['5']!.kodeSaham, isNull, reason: 'tanpa tag');
        expect(hasil['5']!.kodeTag, isEmpty);
        expect(kodeTampil(hasil['1']!), 'IHSG');
        expect(kodeTampil(hasil['5']!), '-');
      },
    );

    test(
      'source dibawa apa adanya, termasuk nama di luar lima penerbit',
      () async {
        final hasil = await BeritaRepositoryLive(_Server().klien).berita();
        final nama = {for (final b in hasil) b.id: b.source};
        expect(nama, {
          '1': 'Investor.id',
          '2': 'CNBC Indonesia',
          '3': 'Bloomberg Technoz',
          '4': 'IDX Channel',
          '5': 'Kontan',
        });
        expect(SumberBerita.dariNama(nama['5']), isNull);
        expect(SumberBerita.dariNama(nama['3']), SumberBerita.technoz);
      },
    );

    test('filter per saham memakai news_ticker, hasil terurut, tanpa membaca semua berita', () async {
      final s = _Server();
      final hasil = await BeritaRepositoryLive(s.klien)
          .berita(kodeSaham: 'BBCA');
      expect([for (final b in hasil) b.id], ['3', '2']);
      final tiker = s.permintaan.where(
        (u) => u.pathSegments.last == 'news_ticker',
      );
      expect(tiker.first.queryParameters['ticker'], 'eq.BBCA');
      final item = s.permintaan.where(
        (u) => u.pathSegments.last == 'news_item',
      );
      expect(
        item.every((u) => u.queryParameters['id']?.startsWith('in.(') ?? false),
        isTrue,
      );
      // Berita bertag BBCA dan IHSG tetap membawa kedua tag.
      expect(hasil.last.kodeTag, ['BBCA', kodeIhsgYahoo]);
    });

    test('filter IHSG (^JKSE) dibaca sebagai ticker IHSG', () async {
      final s = _Server();
      final hasil = await BeritaRepositoryLive(s.klien)
          .berita(kodeSaham: kodeIhsgYahoo);
      expect([for (final b in hasil) b.id], ['2', '1']);
      final tiker = s.permintaan.firstWhere(
        (u) => u.pathSegments.last == 'news_ticker',
      );
      expect(tiker.queryParameters['ticker'], 'eq.IHSG');
    });

    test('kode tanpa berita: kosong, bukan galat', () async {
      final hasil = await BeritaRepositoryLive(_Server().klien)
          .berita(kodeSaham: 'ZZZZ');
      expect(hasil, isEmpty);
    });

    test('batas membatasi jumlah berita', () async {
      final hasil = await BeritaRepositoryLive(_Server().klien)
          .berita(batas: 2);
      expect([for (final b in hasil) b.id], ['3', '2']);
    });

    test('hanya membaca: semua permintaan GET', () async {
      final s = _Server();
      await BeritaRepositoryLive(s.klien).berita();
      await BeritaRepositoryLive(s.klien).berita(kodeSaham: 'TLKM');
      expect(s.metode, isNotEmpty);
      expect(s.metode.toSet(), {'GET'});
    });
  });

  group('flag beritaDinyalakan di mode live', () {
    const live = AppConfig(
      supabaseUrl: 'https://contoh.invalid',
      supabasePublishableKey: 'bukan-kunci',
      modeMentah: 'live',
    );

    ProviderContainer wadah(_Server s, {required bool dinyalakan}) {
      final c = ProviderContainer(
        overrides: [
          appConfigProvider.overrideWithValue(live),
          beritaRepositoryProvider.overrideWithValue(
            BeritaRepositoryLive(s.klien),
          ),
          beritaDinyalakanProvider.overrideWithValue(dinyalakan),
        ],
      );
      addTearDown(c.dispose);
      return c;
    }

    test('nilai bawaan di kode: menyala (diizinkan Ikhsan 24 Nov 2026)', () {
      expect(beritaDinyalakan, isTrue);
    });

    test(
      'flag false: news_item dan news_ticker sama sekali tidak dibaca',
      () async {
        final s = _Server();
        final c = wadah(s, dinyalakan: false);
        expect(await c.read(beritaSemuaProvider.future), isEmpty);
        expect(s.permintaan, isEmpty);
      },
    );

    test(
      'flag true: berita dibaca dari news_item, terurut, dengan tag',
      () async {
        final s = _Server();
        final c = wadah(s, dinyalakan: true);
        final hasil = await c.read(beritaSemuaProvider.future);
        expect([for (final b in hasil) b.id], ['3', '2', '4', '1', '5']);
        expect(s.tabelDibaca, contains('news_item'));
        expect(s.tabelDibaca, contains('news_ticker'));
        expect(s.tabelDibaca, isNot(contains('market_news')));
      },
    );
  });
}
