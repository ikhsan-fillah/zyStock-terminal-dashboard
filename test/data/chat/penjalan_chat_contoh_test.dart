import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/chat/pembaca_stream.dart';
import 'package:zystock/core/chat/penjalan_chat.dart';
import 'package:zystock/data/chat/penjalan_chat_contoh.dart';

const _p = PermintaanChat(
  teks: 'x',
  teksSistem: 's',
  idSesi: 'abc',
  lanjutkan: false,
);

PenjalanChatContoh _buat() =>
    PenjalanChatContoh(jeda: const Duration(milliseconds: 1));

void main() {
  test('jawaban contoh bertahap, tanpa angka karangan', () async {
    final k = await _buat().jalankan(_p).toList();
    expect((k.first as ChatMulai).idSesi, 'abc');
    final potongan = k.whereType<ChatPotongan>().map((e) => e.teks).toList();
    expect(potongan.length, greaterThan(3));
    final akhir = k.last as ChatSelesai;
    expect(akhir.teks, potongan.join());
    expect(akhir.teks, contains('contoh'));
    expect(akhir.teks, isNot(matches(RegExp(r'\d'))));
  });

  test('berhenti: tidak ada selesai maupun gagal', () async {
    final token = TokenBatalClaude();
    final k = <KejadianChat>[];
    await for (final e in _buat().jalankan(_p, batal: token)) {
      k.add(e);
      if (e is ChatPotongan) token.batal();
    }
    expect(k.whereType<ChatPotongan>(), hasLength(1));
    expect(k.last, isA<ChatPotongan>());
  });

  test('satu jawaban dalam satu waktu; hentikanSemua membebaskan', () async {
    final penjalan = PenjalanChatContoh(jeda: const Duration(milliseconds: 20));
    final pertama = penjalan.jalankan(_p).toList();
    await Future<void>.delayed(const Duration(milliseconds: 5));
    final kedua = await penjalan.jalankan(_p).toList();
    expect((kedua.single as ChatGagal).rincian, contains('masih berjalan'));
    await penjalan.hentikanSemua();
    expect((await pertama).whereType<ChatSelesai>(), isEmpty);
    expect((await penjalan.jalankan(_p).toList()).last, isA<ChatSelesai>());
  });
}
