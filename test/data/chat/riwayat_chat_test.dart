// Riwayat chat di folder sementara (CH13-CH15). Tidak menyentuh folder claude
// atau %LOCALAPPDATA% sungguhan.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/chat/model_chat.dart';
import 'package:zystock/data/chat/riwayat_chat.dart';
import 'package:zystock/data/chat/riwayat_chat_berkas.dart';
import 'package:zystock/data/chat/riwayat_chat_memori.dart';

final _s = Platform.pathSeparator;

const _c1 = 'aaaaaaaa-0000-4000-8000-000000000001';
const _c2 = 'aaaaaaaa-0000-4000-8000-000000000002';
const _c3 = 'aaaaaaaa-0000-4000-8000-000000000003';
const _s1 = 'bbbbbbbb-0000-4000-8000-000000000001';
const _s2 = 'bbbbbbbb-0000-4000-8000-000000000002';
const _s3 = 'bbbbbbbb-0000-4000-8000-000000000003';
const _sLain = 'cccccccc-0000-4000-8000-000000000009';

Chat _chat(
  String id, {
  String kode = 'BBCA',
  List<String> sesi = const [],
  String? gambar,
  int menit = 0,
}) {
  final waktu = DateTime.utc(2026, 12, 23, 10, menit);
  return Chat(
    id: id,
    kode: kode,
    dibuat: waktu,
    diubah: waktu,
    idSesi: sesi.isEmpty ? null : sesi.last,
    semuaSesi: sesi,
    pesan: [
      PesanChat(
        jenis: JenisPesanChat.pengguna,
        status: StatusPesanChat.selesai,
        teks: 'halo',
        waktu: waktu,
        gambar: gambar,
      ),
    ],
  );
}

void main() {
  late Directory tmp;
  late Map<String, String> env;

  setUp(() async {
    tmp = await Directory.systemTemp.createTemp('zy_riwayat_');
    env = {'USERPROFILE': '${tmp.path}${_s}profil'};
  });
  tearDown(() => tmp.delete(recursive: true));

  RiwayatChatBerkas buat({Future<void> Function(File)? hapusBerkas}) =>
      RiwayatChatBerkas(
        akarData: Directory('${tmp.path}${_s}data'),
        lingkungan: env,
        hapusBerkas: hapusBerkas,
      );

  File riwayat(String nama) =>
      File('${tmp.path}${_s}data${_s}zystock${_s}chat${_s}riwayat$_s$nama');
  File gambar(String nama) =>
      File('${tmp.path}${_s}data${_s}zystock${_s}chat${_s}gambar$_s$nama');
  File sesi(String id, {String proyek = 'D--x-chat-kerja', String? config}) =>
      File(
        '${config ?? '${tmp.path}${_s}profil$_s.claude'}${_s}projects'
        '$_s$proyek$_s$id.jsonl',
      );

  Future<File> isi(File f, [String teks = 'x']) async {
    await f.create(recursive: true);
    await f.writeAsString(teks);
    return f;
  }

  test(
    'CH12: gambar disimpan di folder gambar, dibaca, dan ikut terhapus',
    () async {
      final r = buat();
      await r.simpan(_chat(_c1, gambar: 'satu.png'));
      await r.simpanGambar('satu.png', [1, 2, 3]);
      expect(await gambar('satu.png').readAsBytes(), [1, 2, 3]);
      expect(await r.bacaGambar('satu.png'), [1, 2, 3]);
      await r.hapus(_c1);
      expect(await gambar('satu.png').exists(), isFalse);
      expect(await r.bacaGambar('satu.png'), isNull);
    },
  );

  test('nama gambar yang keluar folder ditolak', () async {
    final r = buat();
    for (final nama in ['..\\a.png', 'x/a.png', 'a.exe', '']) {
      expect(
        () => r.simpanGambar(nama, [1]),
        throwsArgumentError,
        reason: nama,
      );
      expect(await r.bacaGambar(nama), isNull, reason: nama);
    }
  });

  test('riwayat memori menyimpan dan menghapus gambar', () async {
    final r = RiwayatChatMemori();
    await r.simpan(_chat(_c1, gambar: 'satu.png'));
    await r.simpanGambar('satu.png', [9]);
    expect(await r.bacaGambar('satu.png'), [9]);
    await r.hapus(_c1);
    expect(await r.bacaGambar('satu.png'), isNull);
  });

  test('simpan, baca, dan daftar per saham, terbaru dulu (CH13)', () async {
    final r = buat();
    await r.simpan(_chat(_c1, menit: 1));
    await r.simpan(_chat(_c2, menit: 2));
    await r.simpan(_chat(_c3, kode: 'CBRE', menit: 3));
    expect((await r.daftar('BBCA')).map((c) => c.id), [_c2, _c1]);
    expect((await r.daftar('CBRE')).single.id, _c3);
    expect((await r.baca(_c1))!.pesan.single.teks, 'halo');
    expect(await r.baca(_sLain), isNull);
    final nama = riwayat(
      'x',
    ).parent.listSync().map((e) => e.uri.pathSegments.last).toList()..sort();
    expect(nama, ['$_c1.json', '$_c2.json', '$_c3.json']);
  });

  test('simpan ulang menimpa; simpan beruntun tidak bertabrakan', () async {
    final r = buat();
    await Future.wait([
      for (var i = 0; i < 10; i++) r.simpan(_chat(_c1, menit: i)),
    ]);
    expect((await r.daftar('BBCA')).single.diubah.minute, 9);
  });

  test('belum ada folder: daftar kosong dan ukuran 0', () async {
    expect(await buat().daftar('BBCA'), isEmpty);
    expect(await buat().ukuran('BBCA'), 0);
  });

  test('berkas rusak dilewati, tidak dihapus', () async {
    final r = buat();
    await r.simpan(_chat(_c1));
    final rusak = [
      await isi(riwayat('$_c2.json'), '{bukan json'),
      await isi(riwayat('$_c3.json'), '[1]'),
      await isi(riwayat('$_s1.json'), '{"versi":99}'),
      // Nama berkas tidak sama dengan id di dalamnya.
      await isi(riwayat('$_s2.json'), riwayat('$_c1.json').readAsStringSync()),
    ];
    final biner = riwayat('$_s3.json');
    await biner.writeAsBytes([0xff, 0xfe, 0x00]);
    expect((await r.daftar('BBCA')).map((c) => c.id), [_c1]);
    expect(await r.baca(_c2), isNull);
    for (final f in [...rusak, biner]) {
      expect(f.existsSync(), isTrue, reason: f.path);
    }
  });

  test('id chat yang bukan UUID ditolak saat simpan dan hapus', () async {
    final r = buat();
    expect(() => r.simpan(_chat(r'..\..\x')), throwsArgumentError);
    expect(() => r.hapus(r'..\..\x'), throwsArgumentError);
  });

  test('hapus: riwayat, gambar, dan semua sesi chat itu saja (CH14)', () async {
    final r = buat();
    await r.simpan(_chat(_c1, sesi: [_s1, _s2], gambar: 'g1.png'));
    await r.simpan(_chat(_c2, sesi: [_s3], gambar: 'g2.png'));
    await isi(gambar('g1.png'));
    await isi(gambar('g2.png'));
    final milik1 = [
      await isi(sesi(_s1)),
      await isi(sesi(_s2, proyek: 'proyek-lain')),
    ];
    final tetap = [
      await isi(sesi(_s3)),
      await isi(sesi(_sLain)),
      await isi(sesi(_sLain, proyek: 'D--kode')),
      await isi(File('${sesi(_s1).path}.bak')),
    ];

    final hasil = await r.hapus(_c1);

    expect(hasil.bersih, isTrue);
    expect(riwayat('$_c1.json').existsSync(), isFalse);
    expect(gambar('g1.png').existsSync(), isFalse);
    for (final f in milik1) {
      expect(f.existsSync(), isFalse, reason: f.path);
      expect(f.parent.existsSync(), isTrue, reason: 'folder tidak dihapus');
    }
    for (final f in [...tetap, gambar('g2.png'), riwayat('$_c2.json')]) {
      expect(f.existsSync(), isTrue, reason: f.path);
    }
  });

  test('sisa berkas sementara dari simpan yang gagal ikut terhapus', () async {
    final r = buat();
    await r.simpan(_chat(_c1));
    final sisa = await isi(riwayat('$_c1.json.tmp'), 'percakapan');
    expect((await r.hapus(_c1)).bersih, isTrue);
    expect(sisa.existsSync(), isFalse);
  });

  test(
    'id sesi dan nama gambar yang tidak sah tidak menghapus apa pun',
    () async {
      final r = buat();
      await r.simpan(
        _chat(
          _c1,
          sesi: ['bukan-uuid', r'..\..\..\penting', '*'],
          gambar: r'..\..\..\..\penting.png',
        ),
      );
      final korban = [
        await isi(sesi('bukan-uuid')),
        await isi(File('${tmp.path}${_s}profil${_s}penting.jsonl')),
        await isi(File('${tmp.path}${_s}penting.png')),
      ];
      final hasil = await r.hapus(_c1);
      expect(hasil.bersih, isTrue);
      expect(riwayat('$_c1.json').existsSync(), isFalse);
      for (final f in korban) {
        expect(f.existsSync(), isTrue, reason: f.path);
      }
    },
  );

  test('CLAUDE_CONFIG_DIR dipakai bila ada', () async {
    final config = '${tmp.path}${_s}konfig';
    env = {...env, 'CLAUDE_CONFIG_DIR': config};
    final r = buat();
    await r.simpan(_chat(_c1, sesi: [_s1]));
    final dipakai = await isi(sesi(_s1, config: config));
    final bawaan = await isi(sesi(_s1));
    await r.hapus(_c1);
    expect(dipakai.existsSync(), isFalse);
    expect(bawaan.existsSync(), isTrue);
  });

  test('gagal sebagian: disebut, riwayat disimpan untuk dicoba lagi', () async {
    var tolak = true;
    final r = buat(
      hapusBerkas: (f) async {
        if (tolak && f.path.endsWith('.jsonl')) {
          throw FileSystemException('dipakai', f.path);
        }
        await f.delete();
      },
    );
    await r.simpan(_chat(_c1, sesi: [_s1], gambar: 'g1.png'));
    await isi(sesi(_s1));
    await isi(gambar('g1.png'));

    final hasil = await r.hapus(_c1);
    expect(hasil.tersisa, ['sesi $_s1', 'riwayat']);
    expect(riwayat('$_c1.json').existsSync(), isTrue);
    expect(gambar('g1.png').existsSync(), isFalse);

    tolak = false;
    expect((await r.hapus(_c1)).bersih, isTrue);
    expect(sesi(_s1).existsSync(), isFalse);
  });

  test('hapus semua hanya untuk saham itu (CH14, U4)', () async {
    final r = buat();
    await r.simpan(_chat(_c1, sesi: [_s1]));
    await r.simpan(_chat(_c2, sesi: [_s2]));
    await r.simpan(_chat(_c3, kode: 'CBRE', sesi: [_s3]));
    for (final id in [_s1, _s2, _s3]) {
      await isi(sesi(id));
    }
    expect((await r.hapusSemua('BBCA')).bersih, isTrue);
    expect(await r.daftar('BBCA'), isEmpty);
    expect((await r.daftar('CBRE')).single.id, _c3);
    expect(sesi(_s1).existsSync(), isFalse);
    expect(sesi(_s3).existsSync(), isTrue);
  });

  test('ukuran dari berkas sungguhan (CH15)', () async {
    final r = buat();
    await r.simpan(_chat(_c1, sesi: [_s1, _s2], gambar: 'g1.png'));
    await r.simpan(_chat(_c2, kode: 'CBRE', sesi: [_s3]));
    final dasar = riwayat('$_c1.json').lengthSync();
    await isi(gambar('g1.png'), 'x' * 10);
    await isi(sesi(_s1), 'x' * 100);
    // _s2 sudah dibersihkan claude sendiri: dihitung 0, bukan gagal.
    await isi(sesi(_s3), 'x' * 1000);
    expect(await r.ukuran('BBCA'), dasar + 110);
  });

  test('ukuran yang tidak bisa dihitung: null', () async {
    final r = buat();
    await r.simpan(_chat(_c1, sesi: [_s1]));
    // "projects" berupa berkas, bukan folder: tidak bisa ditelusuri.
    await isi(File('${tmp.path}${_s}profil$_s.claude${_s}projects'));
    expect(await r.ukuran('BBCA'), isNull);
  });

  test('memori: simpan, daftar, hapus; ukuran tidak ada', () async {
    final RiwayatChat r = RiwayatChatMemori();
    await r.simpan(_chat(_c1, menit: 1));
    await r.simpan(_chat(_c2, menit: 2));
    await r.simpan(_chat(_c3, kode: 'CBRE'));
    expect((await r.daftar('BBCA')).map((c) => c.id), [_c2, _c1]);
    expect((await r.hapus(_c2)).bersih, isTrue);
    expect(await r.baca(_c2), isNull);
    expect((await r.hapusSemua('BBCA')).bersih, isTrue);
    expect(await r.daftar('BBCA'), isEmpty);
    expect((await r.daftar('CBRE')), hasLength(1));
    expect(await r.ukuran('CBRE'), isNull);
  });
}
