// Jurnal swing membaca SEMUA analisa dan status, tidak berhenti diam-diam di
// 200 baris (analisa B boleh bertambah sampai 10 per hari). Query sungguhan
// diuji lewat klien HTTP tiruan; angka di sini karangan.
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:zystock/data/repositories/swing_repository_live.dart';

/// Paling banyak baris per permintaan, seperti `max-rows` PostgREST.
const int _maksServer = 100;

String _tanggal(int i) => DateTime.utc(
  2026,
  1,
  1,
).add(Duration(days: i)).toIso8601String().substring(0, 10);

class _Server {
  _Server(int jumlah)
    : _analisa = [
        for (var i = 0; i < jumlah; i++)
          {
            'id': 'id-${i.toString().padLeft(5, '0')}',
            'ticker': 'AAAA',
            'tanggal': _tanggal(i),
            'rule_version': 'swing-claude-uji',
          },
      ],
      _status = [
        for (var i = 0; i < jumlah; i++)
          {
            'swing_id': 'id-${i.toString().padLeft(5, '0')}',
            'ticker': 'AAAA',
            'tanggal_acuan': _tanggal(i),
            'status': 'menunggu_entry',
            'mendekati_level': false,
            'dievaluasi_pada': '2026-12-01T13:00:00Z',
          },
      ],
      _keputusan = [
        for (var i = 0; i < jumlah; i++)
          {
            'swing_id': 'id-${i.toString().padLeft(5, '0')}',
            'keputusan': 'target_tercapai',
            'level': 'tp2',
            'tanggal': '2026-12-01',
            'selesai_tanggal': '2026-12-01',
          },
      ];

  final List<Map<String, dynamic>> _analisa;
  final List<Map<String, dynamic>> _status;
  final List<Map<String, dynamic>> _keputusan;
  bool adaTabelKeputusan = true;
  final urutan = <String>[];

  late final SupabaseClient klien = SupabaseClient(
    'https://contoh.invalid',
    'bukan-kunci',
    httpClient: MockClient(_tangani),
  );

  Future<http.Response> _tangani(http.Request r) async {
    expect(r.method, 'GET', reason: 'hanya membaca');
    final q = r.url.queryParameters;
    if (!adaTabelKeputusan && r.url.pathSegments.last == 'swing_keputusan') {
      return http.Response(
        jsonEncode({'code': 'PGRST205', 'message': 'tabel tidak ditemukan'}),
        404,
        request: r,
      );
    }
    final baris = [
      ...switch (r.url.pathSegments.last) {
        'swing_analisa' => _analisa,
        'swing_status' => _status,
        'swing_keputusan' => _keputusan,
        final t => throw StateError('tabel tak terduga: $t'),
      },
    ];
    final urut = (r.url.queryParametersAll['order'] ?? const [])
        .expand((o) => o.split(','))
        .toList();
    urutan.add(urut.join(','));
    baris.sort((a, b) {
      for (final o in urut) {
        final p = o.split('.');
        final c = '${a[p[0]]}'.compareTo('${b[p[0]]}');
        if (c != 0) return p[1] == 'desc' ? -c : c;
      }
      return 0;
    });
    final dari = int.tryParse(q['offset'] ?? '') ?? 0;
    final diminta = int.tryParse(q['limit'] ?? '') ?? _maksServer;
    final batas = diminta < _maksServer ? diminta : _maksServer;
    final hasil = baris.skip(dari).take(batas).toList();
    return http.Response(
      jsonEncode(hasil),
      200,
      request: r,
      headers: {'content-type': 'application/json; charset=utf-8'},
    );
  }
}

void main() {
  test('semua(): lebih dari 200 analisa terbaca seluruhnya, terbaru dulu', () {
    final s = _Server(450);
    return SwingRepositoryLive(s.klien).semua().then((hasil) {
      expect(hasil, hasLength(450));
      expect(hasil.first.id, 'id-00449');
      expect(hasil.last.id, 'id-00000');
      expect(s.urutan.first, endsWith('id.asc.nullslast'));
    });
  });

  test('semua(batas:) tetap menghormati batas yang diminta', () async {
    final s = _Server(450);
    final hasil = await SwingRepositoryLive(s.klien).semua(batas: 150);
    expect(hasil, hasLength(150));
    expect(hasil.first.id, 'id-00449');
  });

  test('statusSemua(): seluruh baris status terbaca', () async {
    final s = _Server(450);
    final hasil = await SwingRepositoryLive(s.klien).statusSemua();
    expect(hasil, hasLength(450));
    expect(s.urutan.first, contains('swing_id.asc'));
    // Semua halaman keputusan ikut terbaca dan tertempel.
    expect(hasil.where((h) => h.selesai), hasLength(450));
  });

  test('statusSemua(): tabel keputusan tidak ada = tanpa label', () async {
    final s = _Server(3)..adaTabelKeputusan = false;
    final hasil = await SwingRepositoryLive(s.klien).statusSemua();
    expect(hasil, hasLength(3));
    expect(hasil.where((h) => h.keputusan != null), isEmpty);
  });
}
