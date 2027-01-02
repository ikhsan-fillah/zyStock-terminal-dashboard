// Repositori chat dari HP (SQL 026). Diuji lewat klien HTTP tiruan; isi karangan.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:zystock/core/chat_hp/model_chat_hp.dart';
import 'package:zystock/data/repositories/chat_hp_repository.dart';
import 'package:zystock/data/repositories/chat_hp_repository_contoh.dart';

ChatHpRepositoryLive _repo(
  Future<http.Response> Function(http.Request r) tangani,
) => ChatHpRepositoryLive(
  SupabaseClient(
    'https://contoh.invalid',
    'bukan-kunci',
    httpClient: MockClient(tangani),
  ),
);

http.Response _jawab(Object isi, int kode, http.Request r) => http.Response(
  jsonEncode(isi),
  kode,
  request: r,
  headers: {'content-type': 'application/json'},
);

Matcher _galat(JenisGalatChatHp jenis) =>
    throwsA(isA<GalatChatHp>().having((e) => e.jenis, 'jenis', jenis));

void main() {
  group('galat server', () {
    for (final (kode, http_, hint, jenis) in [
      ('42P01', 404, null, JenisGalatChatHp.belumAktif),
      ('PGRST205', 404, null, JenisGalatChatHp.belumAktif),
      ('42501', 403, null, JenisGalatChatHp.sesiHabis),
      ('PGRST301', 401, null, JenisGalatChatHp.sesiHabis),
      ('23505', 409, null, JenisGalatChatHp.masihAktif),
      ('P0001', 400, 'batas_harian', JenisGalatChatHp.batasHarian),
      ('P0001', 400, 'peralihan_status', JenisGalatChatHp.ditolak),
      ('23514', 400, null, JenisGalatChatHp.ditolak),
    ]) {
      test('$kode ${hint ?? ''} -> ${jenis.name}', () async {
        final repo = _repo(
          (r) async => _jawab(
            {'code': kode, 'message': 'x', 'details': null, 'hint': hint},
            http_,
            r,
          ),
        );
        await expectLater(repo.kirim('c1', 'tanya'), _galat(jenis));
      });
    }

    test('jaringan mati', () async {
      final repo = _repo((r) async => throw const SocketException('putus'));
      await expectLater(repo.daftar(), _galat(JenisGalatChatHp.jaringan));
      await expectLater(
        repo.kirim('c1', 'tanya'),
        _galat(JenisGalatChatHp.jaringan),
      );
    });

    test('isi pertanyaan tidak ikut di teks galat (CP28)', () async {
      final repo = _repo(
        (r) async => _jawab({'code': '23514', 'message': 'rahasia'}, 400, r),
      );
      try {
        await repo.kirim('c1', 'rahasia');
        fail('harus melempar');
      } on GalatChatHp catch (e) {
        expect('$e', isNot(contains('rahasia')));
      }
    });

    test('tersedia: salah hanya bila tabel belum ada', () async {
      final belum = _repo(
        (r) async => _jawab({'code': 'PGRST205', 'message': 'x'}, 404, r),
      );
      expect(await belum.tersedia(), isFalse);
      final putus = _repo((r) async => throw const SocketException('putus'));
      expect(await putus.tersedia(), isTrue);
    });
  });

  group('bentuk permintaan', () {
    test('insert hanya mengirim kolom yang diizinkan SQL 026', () async {
      final badan = <String, Object?>{};
      final repo = _repo((r) async {
        badan[r.url.pathSegments.last] = jsonDecode(r.body);
        return _jawab({'id': 'baru'}, 201, r);
      });
      expect(await repo.buatChat('BBCA'), 'baru');
      expect(await repo.kirim('c1', '  tanya  '), 'baru');
      expect(badan['chat_hp'], {'kode': 'BBCA'});
      expect(badan['chat_hp_pesan'], {'chat_id': 'c1', 'pertanyaan': 'tanya'});
    });

    test(
      'ambil, perbarui, dan tutup bersyarat status; 0 baris = false',
      () async {
        final permintaan = <http.Request>[];
        var baris = <dynamic>[
          {'id': 'p1'},
        ];
        final repo = _repo((r) async {
          permintaan.add(r);
          return _jawab(baris, 200, r);
        });
        expect(await repo.ambil('p1'), isTrue);
        expect(permintaan.last.url.query, contains('status=eq.antre'));
        expect(jsonDecode(permintaan.last.body), {
          'status': 'berjalan',
          'tahap': 'ambil_data',
        });

        baris = [];
        expect(await repo.perbarui('p1', tahap: TahapChatHp.berpikir), isFalse);
        expect(permintaan.last.url.query, contains('status=eq.berjalan'));
        expect(jsonDecode(permintaan.last.body), {'tahap': 'berpikir'});

        await repo.tutup(
          'p1',
          StatusChatHp.selesai,
          jawaban: 'isi',
          perluDicek: const [],
        );
        expect(permintaan.last.url.query, contains('status=eq.berjalan'));
        expect(jsonDecode(permintaan.last.body), {
          'status': 'selesai',
          'jawaban': 'isi',
          'perlu_dicek': <dynamic>[],
        });
      },
    );

    test(
      'batal hanya yang belum berakhir; hentikan hanya yang berjalan',
      () async {
        final permintaan = <http.Request>[];
        final repo = _repo((r) async {
          permintaan.add(r);
          return _jawab(<dynamic>[], 200, r);
        });
        expect(await repo.batalkan('p1'), isFalse);
        expect(
          Uri.decodeQueryComponent(permintaan.last.url.query),
          contains('status=in.("antre","berjalan")'),
        );
        expect(await repo.hentikan('p1'), isFalse);
        expect(permintaan.last.url.query, contains('status=eq.berjalan'));
      },
    );
  });

  group('contoh (tanpa jaringan)', () {
    test(
      'satu pertanyaan aktif per chat; hapus chat menghapus isinya',
      () async {
        final repo = ChatHpRepositoryContoh();
        final chat = await repo.buatChat('BBCA');
        final p = await repo.kirim(chat, 'satu');
        await expectLater(
          repo.kirim(chat, 'dua'),
          _galat(JenisGalatChatHp.masihAktif),
        );
        expect(await repo.ambil(p), isTrue);
        expect(await repo.ambil(p), isFalse);
        expect(
          await repo.tutup(p, StatusChatHp.selesai, jawaban: 'ya'),
          isTrue,
        );
        expect(await repo.batalkan(p), isFalse);
        await repo.kirim(chat, 'dua');
        expect((await repo.daftar()).single.pesan.length, 2);
        await repo.hapusChat(chat);
        expect(await repo.daftar(), isEmpty);
      },
    );

    test('hapus satu pertanyaan hanya yang tidak terjawab', () async {
      final repo = ChatHpRepositoryContoh();
      final chat = await repo.buatChat('*');
      final p = await repo.kirim(chat, 'satu');
      await repo.hapusPesan(p);
      expect((await repo.satu(chat))!.pesan, hasLength(1));
      await repo.batalkan(p);
      await repo.hapusPesan(p);
      expect((await repo.satu(chat))!.pesan, isEmpty);
    });
  });
}
