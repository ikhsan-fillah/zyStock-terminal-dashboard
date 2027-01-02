import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/chat/model_chat.dart';
import 'package:zystock/core/chat/perubahan_data.dart';
import 'package:zystock/core/swing/analisa_b/penyebab_gagal.dart';

final _waktu = DateTime.utc(2026, 12, 23, 9, 30);

Chat _chat() => Chat(
  id: 'c-1',
  kode: 'BBCA',
  idSesi: 's-2',
  semuaSesi: const ['s-1', 's-2'],
  dibuat: _waktu,
  diubah: _waktu.add(const Duration(minutes: 5)),
  sidik: const SidikData(inti: 'a1', level: 'b2', tanggalAcuan: '2026-12-14'),
  dataTerkirim: const ['# Data saham BBCA'],
  pesan: [
    PesanChat(
      jenis: JenisPesanChat.pengguna,
      status: StatusPesanChat.selesai,
      teks: 'Tunggu di support 1?',
      waktu: _waktu,
    ),
    PesanChat(
      jenis: JenisPesanChat.claude,
      status: StatusPesanChat.dihentikan,
      teks: 'Menurut data −21',
      waktu: _waktu,
      tanggalAcuan: '2026-12-14',
      perluDicek: const ['5.111'],
    ),
    PesanChat(
      jenis: JenisPesanChat.gagal,
      status: StatusPesanChat.gagal,
      teks: '',
      waktu: _waktu,
      penyebab: PenyebabGagal.langganan,
    ),
  ],
);

void main() {
  test('toJson lalu fromJson sama, dengan versi 1 (CH13)', () {
    final json = jsonDecode(jsonEncode(_chat().toJson()));
    expect((json as Map)['versi'], 1);
    final baca = Chat.fromJson(json.cast<String, dynamic>());
    expect(jsonEncode(baca.toJson()), jsonEncode(_chat().toJson()));
    expect(baca.pesan[2].penyebab, PenyebabGagal.langganan);
    expect(baca.pesan[1].perluDicek, ['5.111']);
    expect(baca.sidik!.tanggalAcuan, '2026-12-14');
  });

  test('chat baru kosong bisa disimpan dan dibaca', () {
    final c = Chat.baru(id: 'c-2', kode: '^JKSE', waktu: _waktu);
    final baca = Chat.fromJson(c.toJson());
    expect(baca.idSesi, isNull);
    expect(baca.semuaSesi, isEmpty);
    expect(baca.pesan, isEmpty);
    expect(baca.sidik, isNull);
  });

  test('berkas rusak atau versi lain melempar FormatException', () {
    final dasar = _chat().toJson();
    for (final rusak in <Map<String, dynamic>>[
      {},
      {...dasar, 'versi': 2},
      {...dasar, 'kode': 5},
      {...dasar, 'pesan': 'bukan daftar'},
      {
        ...dasar,
        'pesan': [1],
      },
      {...dasar, 'dibuat': 'kapan-kapan'},
      {
        ...dasar,
        'pesan': [
          {'jenis': 'robot', 'status': 'selesai', 'teks': '', 'waktu': 'x'},
        ],
      },
    ]) {
      expect(() => Chat.fromJson(rusak), throwsFormatException);
    }
  });

  test('setiap sesi dicatat sebelum dipakai, tanpa ganda (CH14)', () {
    var c = Chat.baru(id: 'c', kode: 'BBCA', waktu: _waktu);
    c = c.catatSesi('s-1').catatSesi('s-1').catatSesi('s-2');
    expect(c.semuaSesi, ['s-1', 's-2']);
    expect(c.idSesi, isNull);
  });

  test('sesi sah dipakai lanjutan; dilupakan tetap tercatat (CH6, CH14)', () {
    var c = Chat.baru(
      id: 'c',
      kode: 'BBCA',
      waktu: _waktu,
    ).catatSesi('s-1').sahkanSesi('s-1');
    expect(c.idSesi, 's-1');
    c = c.lupakanSesi();
    expect(c.idSesi, isNull);
    expect(c.semuaSesi, ['s-1']);
  });

  test('sahkanSesi ikut mencatat sesi yang belum tercatat', () {
    final c = Chat.baru(id: 'c', kode: 'BBCA', waktu: _waktu).sahkanSesi('s-9');
    expect(c.semuaSesi, ['s-9']);
  });

  test('teks gagal khusus chat, tidak menyebut analisa', () {
    for (final p in [...PenyebabGagal.values, null]) {
      final t = rincianGagalChat(p);
      expect(t, isNotEmpty);
      expect(t.toLowerCase(), isNot(contains('analisa')), reason: '$p');
    }
    expect(rincianGagalChat(PenyebabGagal.login), contains('Claude Code'));
    expect(rincianGagalChat(PenyebabGagal.login), isNot(contains('app')));
    expect(rincianGagalChat(PenyebabGagal.waktu), contains('3 menit'));
  });
}
