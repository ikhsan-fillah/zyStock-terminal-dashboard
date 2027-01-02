// Aturan murni layar chat HP (CP14, CP18, CP19, CP21, CP22). Semua isi karangan.
import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/chat/teks_tampilan_chat.dart';
import 'package:zystock/core/chat_hp/model_chat_hp.dart';
import 'package:zystock/core/chat_hp/tampilan_chat_hp.dart';
import 'package:zystock/core/idx/kode_saham.dart';
import 'package:zystock/core/swing/analisa_b/penyebab_gagal.dart';

final _dibuat = DateTime.utc(2026, 12, 27, 13);

PesanChatHp _pesan(
  StatusChatHp status, {
  String id = 'p',
  TahapChatHp? tahap,
  String? jawaban,
  PenyebabGagal? penyebab,
  DateTime? selesai,
}) => PesanChatHp(
  id: id,
  chatId: 'c',
  pertanyaan: 'tanya',
  status: status,
  dibuat: _dibuat,
  tahap: tahap,
  jawaban: jawaban,
  penyebab: penyebab,
  selesai: selesai,
);

ChatHp _chat(String id, List<PesanChatHp> pesan) =>
    ChatHp(id: id, kode: 'BBCA', dibuat: _dibuat, pesan: pesan);

void main() {
  group('keadaan satu pertanyaan (CP14)', () {
    KeadaanTanyaHp pada(PesanChatHp p, int detik) =>
        keadaanTanyaHp(p, _dibuat.add(Duration(seconds: detik)));

    test('antre lebih dari 1 menit: laptop belum menjawab', () {
      final p = _pesan(StatusChatHp.antre);
      expect(pada(p, 60), KeadaanTanyaHp.terkirim);
      expect(pada(p, 61), KeadaanTanyaHp.belumDijawab);
    });

    test('berjalan menurut tahap; huruf yang sudah ada = menulis', () {
      expect(pada(_pesan(StatusChatHp.berjalan), 0), KeadaanTanyaHp.ambilData);
      expect(
        pada(_pesan(StatusChatHp.berjalan, tahap: TahapChatHp.berpikir), 0),
        KeadaanTanyaHp.berpikir,
      );
      expect(
        pada(
          _pesan(
            StatusChatHp.berjalan,
            tahap: TahapChatHp.berpikir,
            jawaban: 'H',
          ),
          0,
        ),
        KeadaanTanyaHp.menulis,
      );
    });

    test('status akhir', () {
      expect(pada(_pesan(StatusChatHp.selesai), 0), KeadaanTanyaHp.selesai);
      expect(
        pada(_pesan(StatusChatHp.dihentikan), 0),
        KeadaanTanyaHp.dihentikan,
      );
      expect(
        pada(_pesan(StatusChatHp.gagal, penyebab: PenyebabGagal.langganan), 0),
        KeadaanTanyaHp.langgananPenuh,
      );
      expect(pada(_pesan(StatusChatHp.gagal), 0), KeadaanTanyaHp.gagal);
      expect(
        pada(_pesan(StatusChatHp.kedaluwarsa), 0),
        KeadaanTanyaHp.kedaluwarsa,
      );
      expect(pada(_pesan(StatusChatHp.batal), 0), KeadaanTanyaHp.dibatalkan);
    });

    test('teks tahap; chat umum memakai "pasar"', () {
      expect(
        teksTahapHp(KeadaanTanyaHp.terkirim, 'BBCA'),
        'Pertanyaan terkirim, menunggu laptop',
      );
      expect(
        teksTahapHp(KeadaanTanyaHp.ambilData, 'BBCA'),
        'Laptop mengambil data BBCA',
      );
      expect(
        teksTahapHp(KeadaanTanyaHp.ambilData, kodeChatUmum),
        'Laptop mengambil data pasar',
      );
      expect(
        teksTahapHp(KeadaanTanyaHp.ambilData, kodeIhsgYahoo),
        'Laptop mengambil data IHSG',
      );
      expect(
        teksTahapHp(KeadaanTanyaHp.berpikir, 'BBCA'),
        'Claude sedang berpikir',
      );
      expect(
        teksTahapHp(KeadaanTanyaHp.menulis, 'BBCA'),
        'Claude sedang menulis',
      );
    });
  });

  group('susunan jawaban (CP18)', () {
    test('paragraf pertama pendek jadi kalimat utama', () {
      final s = susunJawabanHp('${'a' * 160}\n\nisi');
      expect(s.first, isA<KalimatUtamaHp>());
      expect(s[1], isA<ParagrafJawabanHp>());
      expect(susunJawabanHp('a' * 161).single, isA<ParagrafJawabanHp>());
    });

    test('butir berawal angka tebal jadi baris; yang lain biasa', () {
      final s = susunJawabanHp(
        'Utama.\n\n- **5.935** MA20, harga di atasnya\n'
        '- **−11,18** Histogram MACD\n- butir biasa\n- **tanpa angka** isi',
      );
      final baris = (s[1] as BarisNilaiHp).baris;
      expect(baris, hasLength(2));
      expect(baris[0].nilai, '5.935');
      expect(baris[0].nama, 'MA20');
      expect(baris[0].sisa, ', harga di atasnya');
      expect(baris[1].nama, 'Histogram MACD');
      expect(baris[1].sisa, '');
      expect(s.sublist(2), everyElement(isA<ButirJawabanHp>()));
      expect(s, hasLength(4));
    });

    test('teks aneh tidak melempar', () {
      for (final teks in [
        '',
        '**',
        '- ',
        '- **',
        '**5**',
        '\n\n\n',
        '- **1**',
      ]) {
        expect(() => susunJawabanHp(teks), returnsNormally, reason: teks);
        expect(
          () => susunJawabanHp(teks, masihBerjalan: true),
          returnsNormally,
          reason: teks,
        );
      }
    });

    test('keterangan (CP19)', () {
      expect(
        keteranganJawabanHp('2026-12-23', const []),
        'Penutupan 23 Des 2026, angka ada di data',
      );
      expect(keteranganJawabanHp('2026-12-23', null), 'Penutupan 23 Des 2026');
      expect(
        keteranganJawabanHp('2026-12-23', const ['1']),
        'Penutupan 23 Des 2026',
      );
      expect(keteranganJawabanHp(null, null), 'Penutupan -');
    });
  });

  group('konteks (CP21)', () {
    test('keping berputar: saham terpilih, IHSG, Umum', () {
      expect(kodeBerikutnyaHp('BBCA', 'BBCA'), kodeIhsgYahoo);
      expect(kodeBerikutnyaHp(kodeIhsgYahoo, 'BBCA'), kodeChatUmum);
      expect(kodeBerikutnyaHp(kodeChatUmum, 'BBCA'), 'BBCA');
      expect(kodeBerikutnyaHp(kodeIhsgYahoo, kodeIhsgYahoo), kodeChatUmum);
      expect(kodeBerikutnyaHp(kodeChatUmum, kodeIhsgYahoo), kodeIhsgYahoo);
      expect(kodeBerikutnyaHp('TLKM', 'BBCA'), 'BBCA');
    });
  });

  group('tombol Tanya (DK3, CP22)', () {
    test('tanya, proses, siap', () {
      expect(keadaanTombolTanya(const [], null), KeadaanTombolTanya.tanya);
      final aktif = _chat('a', [_pesan(StatusChatHp.antre)]);
      final sudah = _chat('b', [
        _pesan(StatusChatHp.selesai, id: 'x', selesai: _dibuat),
      ]);
      expect(
        keadaanTombolTanya([sudah, aktif], null),
        KeadaanTombolTanya.proses,
      );
      expect(keadaanTombolTanya([sudah], null), KeadaanTombolTanya.siap);
      expect(keadaanTombolTanya([sudah], 'x'), KeadaanTombolTanya.tanya);
    });

    test('jawaban terbaru dipilih menurut waktu selesai', () {
      final lama = _chat('a', [
        _pesan(StatusChatHp.selesai, id: 'lama', selesai: _dibuat),
      ]);
      final baru = _chat('b', [
        _pesan(
          StatusChatHp.selesai,
          id: 'baru',
          selesai: _dibuat.add(const Duration(minutes: 1)),
        ),
        _pesan(StatusChatHp.gagal, id: 'g'),
      ]);
      expect(jawabanTerbaruHp([lama, baru])!.pesan.id, 'baru');
      expect(jawabanTerbaruHp([lama, baru])!.chat.id, 'b');
      expect(jawabanTerbaruHp(const []), isNull);
    });
  });

  group('riwayat (CP23)', () {
    PesanChatHp p(String teks, StatusChatHp status, {String? jawaban}) =>
        PesanChatHp(
          id: teks,
          chatId: 'c',
          pertanyaan: teks,
          status: status,
          // Jam lokal, supaya teks tanggalnya tidak bergantung zona.
          dibuat: DateTime(2026, 12, 23, 20, 41),
          jawaban: jawaban,
        );

    test('judul pertanyaan terakhir; jawaban dihitung sebagai pesan', () {
      final baris = susunRiwayatHp([
        _chat('a', [
          p('pertama', StatusChatHp.selesai, jawaban: 'j'),
          p('  kedua \n baris ', StatusChatHp.selesai, jawaban: 'j'),
          p('dibatalkan', StatusChatHp.batal),
        ]),
      ]).single;
      expect(baris.chatId, 'a');
      expect(baris.kode, 'BBCA');
      expect(baris.judul, 'kedua baris');
      expect(baris.rincian, '23 Des 20.41, 4 pesan');
      expect(baris.aktif, isFalse);
    });

    test('yang belum berakhir: "Menunggu laptop"', () {
      for (final status in [StatusChatHp.antre, StatusChatHp.berjalan]) {
        final baris = susunRiwayatHp([
          _chat('a', [p('tanya', status)]),
        ]).single;
        expect(baris.aktif, isTrue);
        expect(baris.rincian, 'Menunggu laptop');
      }
    });

    test('chat tanpa pertanyaan atau isinya hanya batal tidak tampil', () {
      expect(
        susunRiwayatHp([
          _chat('a', const []),
          _chat('b', [p('x', StatusChatHp.batal)]),
        ]),
        isEmpty,
      );
    });
  });
}
