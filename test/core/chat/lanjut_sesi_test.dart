import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/chat/lanjut_sesi.dart';
import 'package:zystock/core/chat/model_chat.dart';
import 'package:zystock/core/chat/pembaca_stream.dart';
import 'package:zystock/core/swing/analisa_b/penyebab_gagal.dart';

final _waktu = DateTime.utc(2026, 12, 23);

PesanChat _p(
  JenisPesanChat jenis,
  String teks, [
  StatusPesanChat status = StatusPesanChat.selesai,
]) => PesanChat(jenis: jenis, status: status, teks: teks, waktu: _waktu);

PesanChat _tanya(String t) => _p(JenisPesanChat.pengguna, t);
PesanChat _jawab(String t, [StatusPesanChat s = StatusPesanChat.selesai]) =>
    _p(JenisPesanChat.claude, t, s);

Chat _chat({String? idSesi, List<PesanChat> pesan = const []}) => Chat(
  id: 'c',
  kode: 'BBCA',
  idSesi: idSesi,
  semuaSesi: [?idSesi],
  dibuat: _waktu,
  diubah: _waktu,
  pesan: pesan,
);

const _hilang = ChatGagal(rincian: 'x', sesiTidakAda: true);

void main() {
  test('chat baru: sesi baru tanpa riwayat', () {
    final k = tentukanSesi(_chat(), idBaru: 'u-1');
    expect(k, isA<SesiBaru>());
    expect(k.idSesi, 'u-1');
    expect(k.lanjutkan, isFalse);
    expect(k.riwayat, isNull);
  });

  test('sesi sah: dilanjutkan dengan id yang sama', () {
    final k = tentukanSesi(_chat(idSesi: 's-1'), idBaru: 'u-1');
    expect(k, isA<SesiLanjut>());
    expect(k.idSesi, 's-1');
    expect(k.lanjutkan, isTrue);
    expect(k.riwayat, isNull);
  });

  test('jawaban pertama gagal atau dihentikan: uuid baru, tanpa riwayat', () {
    final k = tentukanSesi(
      _chat(
        pesan: [
          _tanya('satu'),
          _jawab('setengah', StatusPesanChat.dihentikan),
          _tanya('dua'),
          _p(JenisPesanChat.gagal, '', StatusPesanChat.gagal),
        ],
      ),
      idBaru: 'u-2',
    );
    expect(k, isA<SesiBaru>());
    expect(k.idSesi, 'u-2');
    expect(k.riwayat, isNull);
  });

  test('tanpa sesi tetapi sudah ada jawaban: riwayat ikut dikirim', () {
    final k = tentukanSesi(
      _chat(pesan: [_tanya('satu'), _jawab('jawab satu')]),
      idBaru: 'u-3',
    );
    expect(k, isA<SesiBaru>());
    expect(k.riwayat, contains('PERCAKAPAN SEBELUMNYA'));
    expect(k.riwayat, contains('Claude: jawab satu'));
  });

  test('resume gagal karena sesi tidak ada: pulih dengan uuid baru', () {
    final chat = _chat(
      idSesi: 's-1',
      pesan: [_tanya('satu'), _jawab('jawab satu'), _tanya('dua')],
    );
    final k = pulihkanSesi(
      sebelumnya: const SesiLanjut('s-1'),
      gagal: _hilang,
      chat: chat,
      idBaru: 'u-4',
    )!;
    expect(k.idSesi, 'u-4');
    expect(k.lanjutkan, isFalse);
    expect(
      k.riwayat,
      'PERCAKAPAN SEBELUMNYA\nPengguna: satu\nClaude: jawab satu',
    );
  });

  test('pulih hanya satu kali', () {
    final chat = _chat(idSesi: 's-1');
    expect(
      pulihkanSesi(
        sebelumnya: const SesiPulih('u-4'),
        gagal: _hilang,
        chat: chat,
        idBaru: 'u-5',
      ),
      isNull,
    );
    expect(
      pulihkanSesi(
        sebelumnya: const SesiBaru('u-1'),
        gagal: _hilang,
        chat: chat,
        idBaru: 'u-5',
      ),
      isNull,
    );
  });

  test('gagal karena kuota, login, atau waktu tidak membuat sesi baru', () {
    for (final p in [
      PenyebabGagal.langganan,
      PenyebabGagal.login,
      PenyebabGagal.waktu,
      null,
    ]) {
      expect(
        pulihkanSesi(
          sebelumnya: const SesiLanjut('s-1'),
          gagal: ChatGagal(penyebab: p, rincian: 'x'),
          chat: _chat(idSesi: 's-1'),
          idBaru: 'u',
        ),
        isNull,
        reason: '$p',
      );
    }
  });

  test('riwayat paling banyak 10 pesan terakhir', () {
    final teks = riwayatPercakapan([
      for (var i = 1; i <= 8; i++) ...[_tanya('t$i'), _jawab('j$i')],
    ])!;
    final baris = teks.split('\n').skip(1).toList();
    expect(baris, hasLength(10));
    expect(baris.first, 'Pengguna: t4');
    expect(baris.last, 'Claude: j8');
  });

  test('riwayat melewati pertanyaan tanpa jawaban, pemisah, dan gagal', () {
    final teks = riwayatPercakapan([
      _tanya('satu'),
      _jawab('setengah', StatusPesanChat.dihentikan),
      _p(JenisPesanChat.pemisah, '2026-12-15'),
      _tanya('gagal ini'),
      _p(JenisPesanChat.gagal, '', StatusPesanChat.gagal),
      _tanya('belum dijawab'),
    ]);
    expect(
      teks,
      'PERCAKAPAN SEBELUMNYA\nPengguna: satu\n'
      'Claude: setengah (dihentikan)',
    );
  });

  test('tidak ada yang bisa diringkas: null', () {
    expect(riwayatPercakapan(const []), isNull);
    expect(riwayatPercakapan([_tanya('belum dijawab')]), isNull);
  });
}
