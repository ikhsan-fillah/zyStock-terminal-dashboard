// Pekerja chat dari HP di desktop (CP5 sampai CP12). Isi di sini karangan.
import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/bersama/jam.dart';
import 'package:zystock/core/chat/konstanta_chat.dart';
import 'package:zystock/core/chat/pembaca_stream.dart';
import 'package:zystock/core/chat/penjalan_chat.dart';
import 'package:zystock/core/chat/penyusun_data_chat.dart';
import 'package:zystock/core/chat_hp/model_chat_hp.dart';
import 'package:zystock/core/swing/analisa_b/penyebab_gagal.dart';
import 'package:zystock/data/analisa_b/pengaturan_claude.dart';
import 'package:zystock/data/analisa_b/providers_penjalan_claude.dart';
import 'package:zystock/data/chat/providers_chat.dart';
import 'package:zystock/data/chat/riwayat_chat_memori.dart';
import 'package:zystock/data/repositories/auth_repository.dart';
import 'package:zystock/data/repositories/chat_hp_repository_contoh.dart';
import 'package:zystock/data/repositories/providers.dart'
    show authRepositoryProvider;
import 'package:zystock/data/repositories/providers_chat_hp.dart';
import 'package:zystock/features/chat/chat_notifier.dart';
import 'package:zystock/features/chat/isi_panel_chat.dart';
import 'package:zystock/features/chat/konteks_chat.dart';
import 'package:zystock/features/chat/pilihan_model.dart';
import 'package:zystock/features/chat/tambahan_chat.dart';
import 'package:zystock/features/chat_hp/pekerja_chat_hp.dart';

import '../shell/fake_auth.dart';

/// Penjalan yang kejadiannya dikirim dari tes.
class _Penjalan implements PenjalanChat {
  final List<PermintaanChat> permintaan = [];
  StreamController<KejadianChat>? _aktif;
  TokenBatalClaude? token;

  bool get dibatalkan => token?.dibatalkan ?? false;

  @override
  Stream<KejadianChat> jalankan(PermintaanChat p, {TokenBatalClaude? batal}) {
    token = batal;
    permintaan.add(p);
    final keluar = _aktif = StreamController<KejadianChat>();
    unawaited(batal?.saatBatal.then((_) => keluar.close()));
    return keluar.stream;
  }

  Future<void> kirim(KejadianChat k) async {
    _aktif!.add(k);
    if (k is ChatSelesai || k is ChatGagal) await _aktif!.close();
    await pumpEventQueue();
  }

  @override
  Future<void> hentikanSemua() async => _aktif?.close();
}

class _Server extends ChatHpRepositoryContoh {
  /// Kali pertama [tutup] gagal karena jaringan sebanyak ini.
  int putusSaatTutup = 0;
  int panggilanTutup = 0;
  bool kalahCepat = false;
  bool belumAktif = false;
  int panggilanAntrean = 0;

  /// Dijalankan tepat sesudah [ambil] berhasil.
  void Function()? sesudahAmbil;

  @override
  Future<List<PesanChatHp>> antrean() {
    panggilanAntrean++;
    if (belumAktif) throw const GalatChatHp(JenisGalatChatHp.belumAktif);
    return super.antrean();
  }

  @override
  Future<bool> ambil(String id) async {
    if (kalahCepat) return false;
    final ok = await super.ambil(id);
    sesudahAmbil?.call();
    return ok;
  }

  @override
  Future<bool> tutup(
    String id,
    StatusChatHp status, {
    String? jawaban,
    String? tanggalAcuan,
    List<String>? perluDicek,
    PenyebabGagal? penyebab,
    String? alasan,
  }) {
    panggilanTutup++;
    if (putusSaatTutup > 0) {
      putusSaatTutup--;
      throw const GalatChatHp(JenisGalatChatHp.jaringan);
    }
    return super.tutup(
      id,
      status,
      jawaban: jawaban,
      tanggalAcuan: tanggalAcuan,
      perluDicek: perluDicek,
      penyebab: penyebab,
      alasan: alasan,
    );
  }
}

class _Rakitan {
  _Rakitan({bool masuk = true, bool terima = true}) {
    var nomor = 0;
    wadah = ProviderContainer(
      overrides: [
        authRepositoryProvider.overrideWithValue(
          AuthTiruan(sesi: masuk ? const SesiPengguna(userId: 'saya') : null),
        ),
        chatHpRepositoryProvider.overrideWithValue(server),
        penjalanChatProvider.overrideWithValue(penjalan),
        riwayatChatProvider.overrideWithValue(riwayat),
        teksSistemChatProvider.overrideWith((ref) async => 'sistem laptop'),
        teksSistemChatHpProvider.overrideWith((ref) async => 'sistem hp'),
        isiPanelChatProvider.overrideWithValue((p) async => null),
        penyusunKonteksChatProvider.overrideWithValue((kode) async {
          await tahanData?.future;
          return KonteksChat(
            kode: kode,
            data: DataChatTersusun(
              awal: '$kode harga 8.000',
              level: 'S1 7.900',
              akhir: 'tabel',
              tanggalAcuan: '2026-12-23',
              tutup: 8000,
              angkaLevel: const {'S1': 7900},
            ),
            sumber: const [],
          );
        }),
        penyusunTambahanChatProvider.overrideWithValue(
          (tanya, kode) async => const [],
        ),
        peringatanEnvTerlarangProvider.overrideWithValue(false),
        sumberJamProvider.overrideWithValue(() => DateTime.utc(2026, 12, 27)),
        uuidChatProvider.overrideWithValue(
          () => '00000000-0000-4000-8000-${'${++nomor}'.padLeft(12, '0')}',
        ),
      ],
    );
    addTearDown(wadah.dispose);
    if (terima) wadah.read(terimaDariHpProvider.notifier).atur(terima: true);
    pekerja = PekerjaChatHp(
      wadah.read(_ref),
      mulaiPewaktu: false,
      tunda: (d) async => jeda.add(d),
    );
  }

  final server = _Server();
  final penjalan = _Penjalan();
  final riwayat = RiwayatChatMemori();
  final List<Duration> jeda = [];
  Completer<void>? tahanData;
  late final ProviderContainer wadah;
  late final PekerjaChatHp pekerja;

  ChatNotifier get notifier => wadah.read(chatProvider.notifier);
  KeadaanChat get keadaan => wadah.read(chatProvider);

  /// HP membuat chat dan bertanya.
  Future<({String chat, String pesan})> tanyaHp(
    String teks, {
    String kode = 'BBCA',
  }) async {
    final chat = await server.buatChat(kode);
    final pesan = await server.kirim(chat, teks);
    return (chat: chat, pesan: pesan);
  }

  Future<PesanChatHp> baris(String chatId) async =>
      (await server.satu(chatId))!.pesan.last;

  /// Memulai satu putaran dan menunggu sampai proses tiruan berjalan.
  Future<Future<bool>> mulai() async {
    final jalan = pekerja.periksa().then((_) => true);
    await pumpEventQueue();
    return jalan;
  }
}

final _ref = Provider<Ref>((ref) => ref);

void main() {
  group('alur berhasil', () {
    test('diambil, dijawab, dan ditutup dengan hasil lengkap', () async {
      final r = _Rakitan();
      final t = await r.tanyaHp('bagaimana BBCA?');
      final jalan = await r.mulai();
      expect((await r.baris(t.chat)).status, StatusChatHp.berjalan);
      await r.penjalan.kirim(
        const ChatSelesai('Harga 8.000, S1 7.900.', idSesi: 'sesi-1'),
      );
      await jalan;
      final baris = await r.baris(t.chat);
      expect(baris.status, StatusChatHp.selesai);
      expect(baris.jawaban, 'Harga 8.000, S1 7.900.');
      expect(baris.tanggalAcuan, '2026-12-23');
      expect(baris.perluDicek, isEmpty);
      expect(baris.penyebab, isNull);
    });

    test(
      'Sonnet dan teks sistem HP, apa pun pilihan di laptop (CP10)',
      () async {
        final r = _Rakitan();
        r.wadah.read(modelChatProvider.notifier).pilih(ModelClaudeChat.haiku);
        await r.tanyaHp('satu');
        final jalan = await r.mulai();
        final p = r.penjalan.permintaan.single;
        expect(p.model, ModelClaudeChat.sonnet);
        expect(p.teksSistem, 'sistem hp');
        expect(p.namaBerkasSistem, namaBerkasSistemChatHp);
        expect(namaBerkasSistemChatHp, isNot(namaBerkasSistemChat));
        await r.penjalan.kirim(const ChatSelesai('ya', idSesi: 's'));
        await jalan;
      },
    );

    test('chat HP masuk riwayat laptop dengan id yang sama (CP5)', () async {
      final r = _Rakitan();
      final t = await r.tanyaHp('satu');
      final jalan = await r.mulai();
      await r.penjalan.kirim(const ChatSelesai('ya', idSesi: 's'));
      await jalan;
      final chat = (await r.riwayat.baca(t.chat))!;
      expect(chat.kode, 'BBCA');
      expect(chat.pesan.map((p) => p.teks), ['satu', 'ya']);
    });

    test('tahap ambil_data, berpikir, lalu menulis (CP11)', () async {
      final r = _Rakitan()..tahanData = Completer<void>();
      final t = await r.tanyaHp('satu');
      final jalan = await r.mulai();
      await r.pekerja.kirimKabar();
      expect((await r.baris(t.chat)).tahap, TahapChatHp.ambilData);
      r.tahanData!.complete();
      await pumpEventQueue();
      await r.pekerja.kirimKabar();
      expect((await r.baris(t.chat)).tahap, TahapChatHp.berpikir);
      expect((await r.baris(t.chat)).jawaban, isNull);
      await r.penjalan.kirim(const ChatPotongan('Har'));
      await r.pekerja.kirimKabar();
      expect((await r.baris(t.chat)).tahap, TahapChatHp.menulis);
      expect((await r.baris(t.chat)).jawaban, 'Har');
      await r.penjalan.kirim(const ChatSelesai('Harga', idSesi: 's'));
      await jalan;
      expect((await r.baris(t.chat)).jawaban, 'Harga');
    });

    test(
      'layar chat yang sedang dibuka di laptop tidak berpindah (CP8)',
      () async {
        final r = _Rakitan();
        final sendiri = r.notifier.kirim('BBCA', 'punya laptop');
        await pumpEventQueue();
        await r.penjalan.kirim(const ChatSelesai('jawab', idSesi: 's0'));
        await sendiri;
        final dibuka = r.keadaan.dipilih['BBCA'];
        final t = await r.tanyaHp('dari HP');
        final jalan = await r.mulai();
        expect(r.keadaan.dipilih['BBCA'], dibuka);
        expect(r.keadaan.kodeMenjawab, 'BBCA');
        await r.penjalan.kirim(const ChatSelesai('ya', idSesi: 's1'));
        await jalan;
        expect(r.keadaan.dipilih['BBCA'], dibuka);
        expect(r.keadaan.chat[t.chat]!.pesan.length, 2);
        expect(r.keadaan.kodeMenjawab, isNull);
      },
    );

    test(
      'saham yang belum pernah dibuka di laptop tetap tidak terpilih',
      () async {
        final r = _Rakitan();
        await r.tanyaHp('dari HP', kode: 'TLKM');
        final jalan = await r.mulai();
        await r.penjalan.kirim(const ChatSelesai('ya', idSesi: 's'));
        await jalan;
        expect(r.keadaan.dipilih.containsKey('TLKM'), isFalse);
      },
    );

    test(
      'membuka saham itu di laptop tidak menimpa jawaban berjalan',
      () async {
        final r = _Rakitan();
        final t = await r.tanyaHp('dari HP', kode: 'TLKM');
        final jalan = await r.mulai();
        await r.penjalan.kirim(const ChatPotongan('Har'));
        await r.notifier.pindah('TLKM');
        expect(r.keadaan.dipilih['TLKM'], t.chat);
        expect(r.keadaan.chat[t.chat]!.pesan.last.teks, 'Har');
        await r.penjalan.kirim(const ChatSelesai('Harga', idSesi: 's'));
        await jalan;
      },
    );

    test('riwayat laptop hilang: dibangun lagi dari server (CP9)', () async {
      final r = _Rakitan();
      final t = await r.tanyaHp('pertanyaan lama');
      await r.server.ambil(t.pesan);
      await r.server.tutup(
        t.pesan,
        StatusChatHp.selesai,
        jawaban: 'jawaban lama',
      );
      await r.server.kirim(t.chat, 'pertanyaan baru');
      final jalan = await r.mulai();
      final teks = r.penjalan.permintaan.single.teks;
      expect(teks, contains('pertanyaan lama'));
      expect(teks, contains('jawaban lama'));
      expect(teks, contains('pertanyaan baru'));
      await r.penjalan.kirim(const ChatSelesai('ya', idSesi: 's'));
      await jalan;
      expect((await r.riwayat.baca(t.chat))!.pesan.map((p) => p.teks), [
        'pertanyaan lama',
        'jawaban lama',
        'pertanyaan baru',
        'ya',
      ]);
    });

    test('yang tertua dulu, satu per satu (CP6)', () async {
      final r = _Rakitan();
      final a = await r.tanyaHp('pertama');
      final b = await r.tanyaHp('kedua', kode: 'BBRI');
      final jalan = await r.mulai();
      expect(r.penjalan.permintaan, hasLength(1));
      expect((await r.baris(b.chat)).status, StatusChatHp.antre);
      await r.penjalan.kirim(const ChatSelesai('satu', idSesi: 's1'));
      expect(r.penjalan.permintaan, hasLength(2));
      await r.penjalan.kirim(const ChatSelesai('dua', idSesi: 's2'));
      await jalan;
      expect((await r.baris(a.chat)).jawaban, 'satu');
      expect((await r.baris(b.chat)).jawaban, 'dua');
    });
  });

  group('tidak diambil', () {
    Future<void> tidakDiambil(_Rakitan r) async {
      final t = await r.tanyaHp('satu');
      await (await r.mulai());
      expect((await r.baris(t.chat)).status, StatusChatHp.antre);
      expect(r.penjalan.permintaan, isEmpty);
    }

    test('sakelar mati', () => tidakDiambil(_Rakitan(terima: false)));

    test('belum masuk', () => tidakDiambil(_Rakitan(masuk: false)));

    test('diambil lebih dulu oleh yang lain', () async {
      final r = _Rakitan()..server.kalahCepat = true;
      await tidakDiambil(r);
    });

    test('laptop sedang menjawab chat lain', () async {
      final r = _Rakitan();
      unawaited(r.notifier.kirim('BBRI', 'punya laptop'));
      await pumpEventQueue();
      final t = await r.tanyaHp('dari HP');
      await (await r.mulai());
      expect((await r.baris(t.chat)).status, StatusChatHp.antre);
      expect(r.penjalan.permintaan, hasLength(1));
      await r.penjalan.kirim(const ChatSelesai('ya', idSesi: 's'));
    });

    test('tabel belum ada: pekerja diam', () async {
      final r = _Rakitan()..server.belumAktif = true;
      await (await r.mulai());
      expect(r.penjalan.permintaan, isEmpty);
    });

    test('sakelar dimatikan tepat saat diambil: Claude tidak jalan', () async {
      final r = _Rakitan();
      r.server.sesudahAmbil = () =>
          r.wadah.read(terimaDariHpProvider.notifier).atur(terima: false);
      final t = await r.tanyaHp('satu');
      await (await r.mulai());
      expect((await r.baris(t.chat)).status, StatusChatHp.gagal);
      expect(r.penjalan.permintaan, isEmpty);
    });
  });

  group('dibatalkan, dihentikan, dihapus dari HP (CP11)', () {
    test('dibatalkan selagi menyusun data: Claude tidak jalan', () async {
      final r = _Rakitan()..tahanData = Completer<void>();
      final t = await r.tanyaHp('satu');
      final jalan = await r.mulai();
      await r.server.batalkan(t.pesan);
      await r.pekerja.kirimKabar();
      r.tahanData!.complete();
      await jalan;
      expect(r.penjalan.permintaan, isEmpty);
      expect((await r.baris(t.chat)).status, StatusChatHp.batal);
      expect(r.keadaan.kodeMenjawab, isNull);
    });

    for (final (nama, potongan) in [('berpikir', null), ('menulis', 'Har')]) {
      test('dibatalkan selagi $nama: claude dihentikan', () async {
        final r = _Rakitan();
        final t = await r.tanyaHp('satu');
        final jalan = await r.mulai();
        if (potongan != null) await r.penjalan.kirim(ChatPotongan(potongan));
        await r.server.batalkan(t.pesan);
        await r.pekerja.kirimKabar();
        await jalan;
        expect(r.penjalan.dibatalkan, isTrue);
        expect((await r.baris(t.chat)).status, StatusChatHp.batal);
        expect(r.server.panggilanTutup, 0);
      });
    }

    test('dihentikan selagi menulis: teks terakhir tetap', () async {
      final r = _Rakitan();
      final t = await r.tanyaHp('satu');
      final jalan = await r.mulai();
      await r.penjalan.kirim(const ChatPotongan('Har'));
      await r.pekerja.kirimKabar();
      await r.server.hentikan(t.pesan);
      await r.pekerja.kirimKabar();
      await jalan;
      final baris = await r.baris(t.chat);
      expect(baris.status, StatusChatHp.dihentikan);
      expect(baris.jawaban, 'Har');
      expect(r.penjalan.dibatalkan, isTrue);
    });

    test('chat dihapus di tengah jawaban', () async {
      final r = _Rakitan();
      final t = await r.tanyaHp('satu');
      final jalan = await r.mulai();
      await r.server.hapusChat(t.chat);
      await r.pekerja.kirimKabar();
      await jalan;
      expect(r.penjalan.dibatalkan, isTrue);
      expect(await r.server.satu(t.chat), isNull);
      // CP5: salinan di laptop tetap ada.
      expect(await r.riwayat.baca(t.chat), isNotNull);
      expect(r.keadaan.kodeMenjawab, isNull);
    });
  });

  group('gagal dan akhir', () {
    for (final penyebab in [PenyebabGagal.langganan, PenyebabGagal.waktu]) {
      test('${penyebab.name} diteruskan ke HP', () async {
        final r = _Rakitan();
        final t = await r.tanyaHp('satu');
        final jalan = await r.mulai();
        await r.penjalan.kirim(ChatGagal(penyebab: penyebab, rincian: 'x'));
        await jalan;
        final baris = await r.baris(t.chat);
        expect(baris.status, StatusChatHp.gagal);
        expect(baris.penyebab, penyebab);
        expect(baris.alasan, isNotEmpty);
      });
    }

    test('dihentikan di laptop selagi menulis: dihentikan', () async {
      final r = _Rakitan();
      final t = await r.tanyaHp('satu');
      final jalan = await r.mulai();
      await r.penjalan.kirim(const ChatPotongan('Har'));
      r.notifier.berhenti();
      await jalan;
      final baris = await r.baris(t.chat);
      expect(baris.status, StatusChatHp.dihentikan);
      expect(baris.jawaban, 'Har');
    });

    test(
      'dihentikan di laptop sebelum ada huruf: gagal, bisa dikirim ulang',
      () async {
        final r = _Rakitan();
        final t = await r.tanyaHp('satu');
        final jalan = await r.mulai();
        r.notifier.berhenti();
        await jalan;
        final baris = await r.baris(t.chat);
        expect(baris.status, StatusChatHp.gagal);
        expect(baris.alasan, contains('laptop'));
      },
    );

    test('jaringan putus di update terakhir: diulang 2, 4, 8 detik', () async {
      final r = _Rakitan()..server.putusSaatTutup = 3;
      final t = await r.tanyaHp('satu');
      final jalan = await r.mulai();
      await r.penjalan.kirim(const ChatSelesai('ya', idSesi: 's'));
      await jalan;
      expect(r.jeda, const [
        Duration(seconds: 2),
        Duration(seconds: 4),
        Duration(seconds: 8),
      ]);
      expect((await r.baris(t.chat)).status, StatusChatHp.selesai);
    });

    test('jaringan tetap putus: menyerah sesudah 3 ulangan', () async {
      final r = _Rakitan()..server.putusSaatTutup = 99;
      await r.tanyaHp('satu');
      final jalan = await r.mulai();
      await r.penjalan.kirim(const ChatSelesai('ya', idSesi: 's'));
      await jalan;
      expect(r.server.panggilanTutup, 4);
    });

    test('app ditutup di tengah jawaban: hasil sempat ditulis', () async {
      final r = _Rakitan();
      final t = await r.tanyaHp('satu');
      final jalan = await r.mulai();
      await r.penjalan.kirim(const ChatPotongan('Har'));
      final selesai = r.pekerja.akhiri();
      await r.notifier.berhentiDanTunggu();
      await selesai;
      await jalan;
      final baris = await r.baris(t.chat);
      expect(baris.status, StatusChatHp.dihentikan);
      expect(baris.jawaban, 'Har');
    });

    test('sesudah akhiri, tidak ada yang diambil lagi', () async {
      final r = _Rakitan();
      await r.pekerja.akhiri();
      final t = await r.tanyaHp('satu');
      await (await r.mulai());
      expect((await r.baris(t.chat)).status, StatusChatHp.antre);
    });

    test('penanda "dari HP" menyala hanya selama menjawab', () async {
      final r = _Rakitan();
      await r.tanyaHp('satu');
      final jalan = await r.mulai();
      expect(r.wadah.read(chatHpBerjalanProvider), isTrue);
      await r.penjalan.kirim(const ChatSelesai('ya', idSesi: 's'));
      await jalan;
      expect(r.wadah.read(chatHpBerjalanProvider), isFalse);
    });
  });

  group('gambar (CG5, CG6)', () {
    const nama = '00000000-0000-4000-8000-0000000000aa.png';
    final png = Uint8List.fromList([
      0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 1, 2, 3, //
    ]);

    Future<({String chat, String pesan})> tanyaGambar(
      _Rakitan r, {
      Uint8List? isi,
    }) async {
      if (isi != null) await r.server.unggahGambar(nama, isi);
      final chat = await r.server.buatChat('BBCA');
      final pesan = await r.server.kirim(
        chat,
        'gimana chart ini?',
        gambar: nama,
        sertakanData: false,
      );
      return (chat: chat, pesan: pesan);
    }

    test(
      'diunduh, disimpan di riwayat, dihapus dari bucket, baru claude',
      () async {
        final r = _Rakitan();
        final t = await tanyaGambar(r, isi: png);
        final jalan = await r.mulai();
        // Claude sudah berjalan: bucket harus sudah kosong.
        expect(r.server.bucket, isEmpty);
        expect(r.penjalan.permintaan.single.gambarPng, png);
        expect(await r.riwayat.bacaGambar(nama), png);
        await r.penjalan.kirim(
          const ChatSelesai('Garis bawah 1.230.', idSesi: 's'),
        );
        await jalan;
        final baris = await r.baris(t.chat);
        expect(baris.status, StatusChatHp.selesai);
        expect(baris.perluDicek, isNull);
        final chat = (await r.riwayat.baca(t.chat))!;
        expect(chat.pesan.first.gambar, nama);
        expect(chat.pesan.first.denganData, isFalse);
      },
    );

    for (final (kasus, isi) in [
      ('berkas tidak ada di bucket', null),
      ('isinya bukan gambar', Uint8List.fromList([1, 2, 3])),
    ]) {
      test('$kasus: gagal, claude tidak jalan', () async {
        final r = _Rakitan();
        final t = await tanyaGambar(r, isi: isi);
        await (await r.mulai());
        final baris = await r.baris(t.chat);
        expect(baris.status, StatusChatHp.gagal);
        expect(baris.alasan, 'gambar tidak terbaca di laptop');
        expect(r.penjalan.permintaan, isEmpty);
        expect(r.server.bucket, isEmpty);
      });
    }
  });
}
