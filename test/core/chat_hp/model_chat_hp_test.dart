// Model chat dari HP (kolom sql/026). Isi pertanyaan di sini karangan.
import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/chat_hp/model_chat_hp.dart';
import 'package:zystock/core/swing/analisa_b/penyebab_gagal.dart';

Map<String, dynamic> _pesan([Map<String, dynamic> ubah = const {}]) => {
  'id': 'p1',
  'chat_id': 'c1',
  'pertanyaan': 'bagaimana BBCA?',
  'status': 'antre',
  'tahap': null,
  'jawaban': null,
  'tanggal_acuan': null,
  'perlu_dicek': null,
  'penyebab': null,
  'alasan': null,
  'dibuat': '2026-12-25T12:00:00+00:00',
  'mulai': null,
  'kabar': null,
  'selesai': null,
  ...ubah,
};

void main() {
  test('kolom gambar dibaca dan disimpan lagi (CG4)', () {
    final p = PesanChatHp.dariJson({
      'id': 'p',
      'chat_id': 'c',
      'pertanyaan': 'x',
      'status': 'antre',
      'dibuat': '2026-12-27T01:00:00+00:00',
      'gambar': '00000000-0000-4000-8000-000000000001.png',
      'sertakan_data': false,
    })!;
    expect(p.gambar, '00000000-0000-4000-8000-000000000001.png');
    expect(p.sertakanData, isFalse);
    expect(p.keJson()['gambar'], p.gambar);
    expect(p.keJson()['sertakan_data'], isFalse);
  });

  test(
    'perlu_dicek null (tidak dicek) dibedakan dari kosong (ada di data)',
    () {
      expect(PesanChatHp.dariJson(_pesan())!.perluDicek, isNull);
      final kosong = PesanChatHp.dariJson(
        _pesan({'perlu_dicek': <dynamic>[]}),
      )!;
      expect(kosong.perluDicek, isEmpty);
      final ulang = PesanChatHp.dariJson(kosong.keJson())!;
      expect(ulang.perluDicek, isNotNull);
      expect(ulang.perluDicek, isEmpty);
      expect(
        PesanChatHp.dariJson(PesanChatHp.dariJson(_pesan())!.keJson())!
            .perluDicek,
        isNull,
      );
    },
  );

  test('status tak dikenal: baris dilewati, yang lain tetap terbaca', () {
    final chat = ChatHp.dariJson({
      'id': 'c1',
      'kode': 'BBCA',
      'dibuat': '2026-12-25T11:59:00+00:00',
      'chat_hp_pesan': [
        _pesan({'id': 'x', 'status': 'ditunda'}),
        _pesan(),
      ],
    })!;
    expect(chat.pesan.map((p) => p.id), ['p1']);
  });

  test('tahap dan penyebab tak dikenal menjadi null, bukan galat', () {
    final p = PesanChatHp.dariJson(
      _pesan({'status': 'gagal', 'tahap': 'entah', 'penyebab': 'entah'}),
    )!;
    expect(p.tahap, isNull);
    expect(p.penyebab, isNull);
    final q = PesanChatHp.dariJson(
      _pesan({'tahap': 'ambil_data', 'penyebab': 'langganan'}),
    )!;
    expect(q.tahap, TahapChatHp.ambilData);
    expect(q.penyebab, PenyebabGagal.langganan);
  });

  test('pesan diurutkan dari yang lama; kegiatan terakhir ikut pesan', () {
    final chat = ChatHp.dariJson({
      'id': 'c1',
      'kode': '*',
      'dibuat': '2026-12-20T00:00:00+00:00',
      'chat_hp_pesan': [
        _pesan({'id': 'b', 'dibuat': '2026-12-22T00:00:00+00:00'}),
        _pesan({'id': 'a', 'dibuat': '2026-12-21T00:00:00+00:00'}),
      ],
    })!;
    expect(chat.pesan.map((p) => p.id), ['a', 'b']);
    expect(chat.terakhir, DateTime.utc(2026, 12, 22));
    expect(ChatHp.dariJson(chat.keJson())!.pesan.length, 2);
  });

  test('aktif hanya antre dan berjalan', () {
    for (final s in StatusChatHp.values) {
      expect(
        s.aktif,
        s == StatusChatHp.antre || s == StatusChatHp.berjalan,
        reason: s.name,
      );
    }
  });

  test('jawaban terlalu panjang dipotong sesuai batas tabel', () {
    expect(potongJawaban('pendek'), 'pendek');
    final panjang = potongJawaban('a' * 25000);
    expect(panjang.length, lessThanOrEqualTo(20000));
    expect(panjang, endsWith('(jawaban dipotong)'));
  });
}
