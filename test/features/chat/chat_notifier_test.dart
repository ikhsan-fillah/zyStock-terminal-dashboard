import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/bersama/jam.dart';
import 'package:zystock/core/chat/gambar_chat.dart';
import 'package:zystock/core/chat/konstanta_chat.dart';
import 'package:zystock/core/chat/model_chat.dart';
import 'package:zystock/core/chat/panel_chat.dart';
import 'package:zystock/core/chat/pembaca_stream.dart';
import 'package:zystock/core/chat/penjalan_chat.dart';
import 'package:zystock/core/chat/penyusun_data_chat.dart';
import 'package:zystock/core/chat/teks_tampilan_chat.dart';
import 'package:zystock/core/swing/analisa_b/penyebab_gagal.dart';
import 'package:zystock/data/analisa_b/providers_penjalan_claude.dart';
import 'package:zystock/data/chat/providers_chat.dart';
import 'package:zystock/data/chat/riwayat_chat_memori.dart';
import 'package:zystock/features/chat/chat_notifier.dart';
import 'package:zystock/features/chat/isi_panel_chat.dart';
import 'package:zystock/features/chat/konteks_chat.dart';
import 'package:zystock/features/chat/pilihan_model.dart';
import 'package:zystock/features/chat/tambahan_chat.dart';

/// Penjalan yang kejadiannya dikirim dari tes.
class _Penjalan implements PenjalanChat {
  final List<PermintaanChat> permintaan = [];
  StreamController<KejadianChat>? _aktif;

  /// Dijalankan tepat saat proses "dimulai".
  Future<void> Function(PermintaanChat)? saatMulai;

  @override
  Stream<KejadianChat> jalankan(
    PermintaanChat p, {
    TokenBatalClaude? batal,
  }) async* {
    await saatMulai?.call(p);
    final keluar = _aktif = StreamController<KejadianChat>();
    permintaan.add(p);
    unawaited(batal?.saatBatal.then((_) => keluar.close()));
    yield* keluar.stream;
  }

  Future<void> kirim(KejadianChat k) async {
    _aktif!.add(k);
    if (k is ChatSelesai || k is ChatGagal) await _aktif!.close();
    await pumpEventQueue();
  }

  @override
  Future<void> hentikanSemua() async => _aktif?.close();
}

/// Data tiruan per saham; tes mengubah [teks], [tanggal], dan [level].
class _Data {
  String teks = 'harga 8.000';
  String tanggal = '2026-12-22';
  String level = 'S1 7.900';

  KonteksChat susun(String kode) => KonteksChat(
    kode: kode,
    data: DataChatTersusun(
      awal: '$kode $teks',
      level: level,
      akhir: 'tabel',
      tanggalAcuan: tanggal,
      tutup: 8000,
      angkaLevel: const {'S1': 7900},
    ),
    sumber: const [],
  );
}

class _Rakitan {
  /// Data tambahan yang dikembalikan penyusun tiruan.
  List<TambahanChat> tambahan = const [];
  final List<(String, String)> dimintaTambahan = [];

  _Rakitan({bool kunci = false}) {
    var nomor = 0;
    wadah = ProviderContainer(
      overrides: [
        penjalanChatProvider.overrideWithValue(penjalan),
        riwayatChatProvider.overrideWithValue(riwayat),
        teksSistemChatProvider.overrideWith((ref) async => 'sistem'),
        isiPanelChatProvider.overrideWithValue((p) async => null),
        penyusunKonteksChatProvider.overrideWithValue(
          (kode) async => data.susun(kode),
        ),
        penyusunTambahanChatProvider.overrideWithValue((tanya, kode) async {
          dimintaTambahan.add((tanya, kode));
          return tambahan;
        }),
        peringatanEnvTerlarangProvider.overrideWithValue(kunci),
        sumberJamProvider.overrideWithValue(() => DateTime.utc(2026, 12, 23)),
        uuidChatProvider.overrideWithValue(
          () => '00000000-0000-4000-8000-${'${++nomor}'.padLeft(12, '0')}',
        ),
      ],
    );
    addTearDown(wadah.dispose);
  }

  final penjalan = _Penjalan();
  final riwayat = RiwayatChatMemori();
  final data = _Data();
  late final ProviderContainer wadah;

  ChatNotifier get notifier => wadah.read(chatProvider.notifier);
  KeadaanChat get keadaan => wadah.read(chatProvider);
  Chat chat(String kode) => keadaan.chatUntuk(kode)!;

  /// Memulai kiriman dan menunggu sampai proses tiruan berjalan.
  Future<Future<bool>> kirim(String teks, {String kode = 'BBCA'}) async {
    final selesai = notifier.kirim(kode, teks);
    await pumpEventQueue();
    return selesai;
  }

  /// Satu tanya jawab yang berhasil.
  Future<void> tanya(String teks, String jawab, {String kode = 'BBCA'}) async {
    final selesai = await kirim(teks, kode: kode);
    final sesi = penjalan.permintaan.last.idSesi;
    await penjalan.kirim(ChatSelesai(jawab, idSesi: sesi));
    await selesai;
  }
}

void main() {
  final png = Uint8List.fromList([0x89, 0x50, 0x4E, 0x47]);

  test('kiriman memakai model yang dipilih, sesi tetap dilanjutkan', () async {
    final r = _Rakitan();
    await r.tanya('satu', 'ok');
    expect(r.penjalan.permintaan.last.model, ModelClaudeChat.sonnet);
    r.wadah.read(modelChatProvider.notifier).pilih(ModelClaudeChat.haiku);
    await r.tanya('dua', 'ok');
    expect(r.penjalan.permintaan.last.model, ModelClaudeChat.haiku);
    expect(r.penjalan.permintaan.last.lanjutkan, isTrue);
  });

  group('chat umum (CH8c)', () {
    test('tidak membawa data saham mana pun, hanya data tambahan', () async {
      final r = _Rakitan();
      await r.tanya('Apa itu RSI?', 'Indikator 7.', kode: kodeChatUmum);
      final p = r.penjalan.permintaan.single;
      expect(p.teks, isNot(contains('harga 8.000')));
      expect(p.teks, endsWith('Apa itu RSI?'));
      final chat = r.chat(kodeChatUmum);
      expect(chat.pesan.map((m) => m.jenis), [
        JenisPesanChat.pengguna,
        JenisPesanChat.claude,
      ]);
      expect(chat.pesan.last.tanggalAcuan, isNull);
      expect(r.dimintaTambahan.single, ('Apa itu RSI?', kodeChatUmum));
    });
  });

  group('data tambahan (CH8c)', () {
    const mmix = TambahanChat(
      'MMIX',
      '# Data saham MMIX\ntutup 660, S1 600',
      angka: {
        'tutup': [660],
        'S1': [600],
      },
    );

    test('ikut ke pesan, tercatat di pertanyaan, tidak diulang', () async {
      final r = _Rakitan()..tambahan = const [mmix];
      await r.tanya('MMIX gimana?', 'S1 600.');
      final p = r.penjalan.permintaan.single;
      expect(p.teks, contains(mmix.teks));
      expect(p.teks.indexOf(mmix.teks), greaterThan(p.teks.indexOf('BBCA')));
      expect(r.dimintaTambahan.single, ('MMIX gimana?', 'BBCA'));
      final tanya = r
          .chat('BBCA')
          .pesan
          .lastWhere((x) => x.jenis == JenisPesanChat.pengguna);
      expect(tanya.dataIkut, ['MMIX']);
      // S1 milik MMIX tidak ditandai walau S1 BBCA lain.
      expect(r.chat('BBCA').pesan.last.perluDicek, isEmpty);

      await r.tanya('MMIX lagi?', 'S1 600.');
      expect(r.penjalan.permintaan.last.teks, isNot(contains(mmix.teks)));
      expect(r.chat('BBCA').pesan.last.perluDicek, isEmpty);
    });

    test('bersama gambar tanpa dicentang tidak diminta', () async {
      final r = _Rakitan()..tambahan = const [mmix];
      final selesai = r.notifier.kirim(
        'BBCA',
        'MMIX?',
        gambar: LampiranKirim(png: png),
      );
      await pumpEventQueue();
      expect(r.dimintaTambahan, isEmpty);
      expect(r.penjalan.permintaan.single.teks, isNot(contains('MMIX\n')));
      final id = r.penjalan.permintaan.single.idSesi;
      await r.penjalan.kirim(ChatSelesai('ok', idSesi: id));
      await selesai;
    });
  });

  group('gambar (CH12)', () {
    test(
      'tanpa dicentang data saham tidak ikut, jawaban tidak dicek',
      () async {
        final r = _Rakitan();
        final selesai = r.notifier.kirim(
          'BBCA',
          '',
          gambar: LampiranKirim(png: png),
        );
        await pumpEventQueue();
        final p = r.penjalan.permintaan.single;
        expect(p.gambarPng, png);
        expect(p.teks, 'Pertanyaan:\n$pertanyaanBawaanGambar');
        await r.penjalan.kirim(ChatSelesai('Harga 9.999.', idSesi: p.idSesi));
        expect(await selesai, isTrue);

        final pesan = r.chat('BBCA').pesan;
        expect(pesan.first.denganData, isFalse);
        expect(await r.riwayat.bacaGambar(pesan.first.gambar!), png);
        expect(pesan.last.perluDicek, isNull);
        expect(pesan.last.tanggalAcuan, isNull);
      },
    );

    test('pertanyaan sesudahnya tetap membawa data penuh', () async {
      final r = _Rakitan();
      final selesai = r.notifier.kirim(
        'BBCA',
        'ini?',
        gambar: LampiranKirim(png: png),
      );
      await pumpEventQueue();
      final sesi = r.penjalan.permintaan.single.idSesi;
      await r.penjalan.kirim(ChatSelesai('ok', idSesi: sesi));
      await selesai;
      await r.tanya('lalu?', 'ya');
      expect(r.penjalan.permintaan.last.teks, contains('BBCA harga 8.000'));
      expect(r.penjalan.permintaan.last.gambarPng, isNull);
    });

    test('dicentang: data ikut, jawaban tetap tidak dicek', () async {
      final r = _Rakitan();
      final selesai = r.notifier.kirim(
        'BBCA',
        'ini?',
        gambar: LampiranKirim(png: png, sertakanData: true),
      );
      await pumpEventQueue();
      final p = r.penjalan.permintaan.single;
      expect(p.teks, contains('BBCA harga 8.000'));
      await r.penjalan.kirim(ChatSelesai('Harga 9.999.', idSesi: p.idSesi));
      await selesai;
      expect(r.chat('BBCA').pesan.last.perluDicek, isNull);
    });

    test('kirim ulang membawa gambar yang sama, tanpa berkas baru', () async {
      final r = _Rakitan();
      final selesai = r.notifier.kirim(
        'BBCA',
        'ini?',
        gambar: LampiranKirim(png: png),
      );
      await pumpEventQueue();
      await r.penjalan.kirim(const ChatGagal(rincian: 'x'));
      await selesai;
      final nama = r.chat('BBCA').pesan.first.gambar;

      final ulang = r.notifier.kirimUlang('BBCA');
      await pumpEventQueue();
      final p = r.penjalan.permintaan.last;
      expect(p.gambarPng, png);
      expect(p.teks, isNot(contains('harga 8.000')));
      await r.penjalan.kirim(ChatSelesai('ok', idSesi: p.idSesi));
      expect(await ulang, isTrue);
      expect(r.chat('BBCA').pesan.first.gambar, nama);
    });
  });

  test('dari tombol Tanya: nama panel ikut di pesan dan tersimpan', () async {
    final r = _Rakitan();
    final selesai = r.notifier.kirim(
      'BBCA',
      'apa?',
      panel: PanelChat.statusData,
    );
    await pumpEventQueue();
    final p = r.penjalan.permintaan.single;
    expect(
      p.teks,
      endsWith(
        'Pertanyaan tentang panel: Status data hari ini\n\nPertanyaan:\napa?',
      ),
    );
    await r.penjalan.kirim(ChatSelesai('ok', idSesi: p.idSesi));
    await selesai;
    expect(r.chat('BBCA').pesan.first.panel, 'Status data hari ini');
  });

  test('dibuang selagi menjawab: proses dihentikan tanpa galat', () async {
    final r = _Rakitan();
    final selesai = await r.kirim('harga?');
    await r.penjalan.kirim(const ChatPotongan('separuh'));
    r.wadah.dispose();
    await expectLater(selesai, completes);
  });

  test('kirim: data ikut di pesan pertama, sesi baru, jawaban bertahap lalu '
      'disimpan', () async {
    final r = _Rakitan();
    final selesai = await r.kirim('apa kabar harga?');
    final p = r.penjalan.permintaan.single;
    expect(p.lanjutkan, isFalse);
    expect(p.teksSistem, 'sistem');
    expect(p.teks, contains('BBCA harga 8.000'));
    expect(p.teks, endsWith('Pertanyaan:\napa kabar harga?'));
    expect(r.keadaan.kodeMenjawab, 'BBCA');

    await r.penjalan.kirim(const ChatPotongan('Harga '));
    expect(r.chat('BBCA').pesan.last.teks, 'Harga ');
    expect(r.chat('BBCA').pesan.last.status, StatusPesanChat.berjalan);
    await r.penjalan.kirim(const ChatPotongan('8.000'));
    await r.penjalan.kirim(
      ChatSelesai('Harga 8.000, bukan 9.999.', idSesi: p.idSesi),
    );
    expect(await selesai, isTrue);

    final chat = r.chat('BBCA');
    expect(chat.pesan.last.status, StatusPesanChat.selesai);
    expect(chat.pesan.last.tanggalAcuan, '2026-12-22');
    expect(chat.pesan.last.perluDicek, ['9.999']);
    expect(chat.idSesi, p.idSesi);
    expect(r.keadaan.kodeMenjawab, isNull);
    final tersimpan = await r.riwayat.baca(chat.id);
    expect(tersimpan!.pesan, hasLength(2));
  });

  test(
    'CH14: sesi sudah tercatat di riwayat sebelum claude dijalankan',
    () async {
      final r = _Rakitan();
      List<String>? tercatat;
      // Diperiksa sesudahnya: galat di dalam penjalan ditelan notifier.
      r.penjalan.saatMulai = (p) async {
        tercatat = (await r.riwayat.daftar('BBCA')).single.semuaSesi;
      };
      await r.tanya('halo', 'hai');
      expect(tercatat, [r.penjalan.permintaan.single.idSesi]);
    },
  );

  test('CH4: satu jawaban dalam satu waktu, juga lintas saham', () async {
    final r = _Rakitan();
    final selesai = await r.kirim('satu');
    expect(await r.notifier.kirim('TLKM', 'dua'), isFalse);
    expect(r.penjalan.permintaan, hasLength(1));
    await r.penjalan.kirim(const ChatSelesai('ok'));
    await selesai;
  });

  test('pertanyaan kosong atau terlalu panjang ditolak', () async {
    final r = _Rakitan();
    expect(await r.notifier.kirim('BBCA', '   '), isFalse);
    expect(await r.notifier.kirim('BBCA', 'a' * 4001), isFalse);
    expect(r.penjalan.permintaan, isEmpty);
  });

  test('CH2: ada variabel kunci, claude tidak dijalankan', () async {
    final r = _Rakitan(kunci: true);
    await r.notifier.kirim('BBCA', 'halo');
    expect(r.penjalan.permintaan, isEmpty);
    final gagal = r.chat('BBCA').pesan.last;
    expect(gagal.jenis, JenisPesanChat.gagal);
    expect(gagal.penyebab, PenyebabGagal.kunci);
    expect(r.keadaan.kodeMenjawab, isNull);
  });

  test(
    'pindah saham saat menjawab: jawaban tetap masuk ke chat asalnya',
    () async {
      final r = _Rakitan();
      final selesai = await r.kirim('soal BBCA');
      await r.notifier.pindah('TLKM');
      await r.penjalan.kirim(const ChatSelesai('jawaban BBCA'));
      await selesai;
      expect(r.keadaan.chatUntuk('TLKM'), isNull);
      expect(r.chat('BBCA').pesan.last.teks, 'jawaban BBCA');
      expect(await r.riwayat.daftar('TLKM'), isEmpty);
    },
  );

  test('CH5: berhenti menyimpan potongan; lanjutannya memakai sesi baru bila '
      'belum pernah ada jawaban utuh', () async {
    final r = _Rakitan();
    final selesai = await r.kirim('satu');
    await r.penjalan.kirim(const ChatPotongan('seteng'));
    r.notifier.berhenti();
    await selesai;
    final henti = r.chat('BBCA').pesan.last;
    expect(henti.status, StatusPesanChat.dihentikan);
    expect(henti.teks, 'seteng');
    expect(r.keadaan.kodeMenjawab, isNull);

    await r.tanya('dua', 'ya');
    final p = r.penjalan.permintaan;
    expect(p.last.lanjutkan, isFalse);
    expect(p.last.idSesi, isNot(p.first.idSesi));
    expect(r.chat('BBCA').semuaSesi, [p.first.idSesi, p.last.idSesi]);
  });

  test('CH5: berhenti sesudah ada sesi sah: lanjutannya --resume', () async {
    final r = _Rakitan();
    await r.tanya('satu', 'ya');
    final selesai = await r.kirim('dua');
    await r.penjalan.kirim(const ChatPotongan('x'));
    r.notifier.berhenti();
    await selesai;
    await r.tanya('tiga', 'ok');
    expect(r.penjalan.permintaan.last.lanjutkan, isTrue);
    expect(
      r.penjalan.permintaan.last.idSesi,
      r.penjalan.permintaan.first.idSesi,
    );
  });

  test('CH8a: tanpa perubahan data tidak dikirim lagi; level saja; data baru '
      'dengan garis pemisah', () async {
    final r = _Rakitan();
    await r.tanya('satu', 'a');
    await r.tanya('dua', 'b');
    expect(r.penjalan.permintaan.last.teks, 'Pertanyaan:\ndua');

    r.data.level = 'S1 7.800';
    await r.tanya('tiga', 'c');
    var teks = r.penjalan.permintaan.last.teks;
    expect(teks, startsWith('DATA DIPERBARUI\n\nS1 7.800'));
    expect(teks, isNot(contains('tabel')));

    r.data
      ..teks = 'harga 8.100'
      ..tanggal = '2026-12-23';
    await r.tanya('empat', 'd');
    teks = r.penjalan.permintaan.last.teks;
    expect(teks, startsWith('DATA DIPERBARUI'));
    expect(teks, contains('harga 8.100'));
    final pesan = r.chat('BBCA').pesan;
    final pemisah = [
      for (final p in pesan)
        if (p.jenis == JenisPesanChat.pemisah) p.teks,
    ];
    expect(pemisah, ['2026-12-23']);
    // Garisnya di atas pertanyaan yang membawa data baru.
    final i = pesan.indexWhere((p) => p.jenis == JenisPesanChat.pemisah);
    expect(pesan[i + 1].teks, 'empat');
  });

  test('CH6: sesi tidak ada dipulihkan satu kali dengan percakapan '
      'sebelumnya', () async {
    final r = _Rakitan();
    await r.tanya('satu', 'jawab satu');
    final selesai = await r.kirim('dua');
    await r.penjalan.kirim(const ChatGagal(rincian: '', sesiTidakAda: true));
    final ulang = r.penjalan.permintaan.last;
    expect(r.penjalan.permintaan, hasLength(3));
    expect(ulang.lanjutkan, isFalse);
    expect(ulang.teks, contains('BBCA harga 8.000'));
    expect(ulang.teks, contains('PERCAKAPAN SEBELUMNYA'));
    expect(ulang.teks, contains('Claude: jawab satu'));
    await r.penjalan.kirim(const ChatGagal(rincian: '', sesiTidakAda: true));
    await selesai;
    expect(r.penjalan.permintaan, hasLength(3));
    expect(r.chat('BBCA').pesan.last.jenis, JenisPesanChat.gagal);
    expect(r.chat('BBCA').semuaSesi, hasLength(2));
  });

  test('gagal: pertanyaan tetap tersimpan dan bisa dikirim ulang', () async {
    final r = _Rakitan();
    final selesai = await r.kirim('satu');
    await r.penjalan.kirim(
      const ChatGagal(rincian: '', penyebab: PenyebabGagal.langganan),
    );
    await selesai;
    var pesan = r.chat('BBCA').pesan;
    expect(pesan.first.teks, 'satu');
    expect(pesan.last.jenis, JenisPesanChat.gagal);
    expect(pesan.last.teks, rincianGagalChat(PenyebabGagal.langganan));

    final ulang = r.notifier.kirimUlang('BBCA');
    await pumpEventQueue();
    await r.penjalan.kirim(const ChatSelesai('beres'));
    expect(await ulang, isTrue);
    pesan = r.chat('BBCA').pesan;
    expect([for (final p in pesan) p.teks], ['satu', 'beres']);
  });

  test(
    'chat baru, lalu buka riwayat; chat lama dimuat lagi saat pindah',
    () async {
      final r = _Rakitan();
      await r.tanya('lama', 'a');
      final lama = r.chat('BBCA').id;
      r.notifier.chatBaru('BBCA');
      expect(r.keadaan.chatUntuk('BBCA'), isNull);
      await r.tanya('baru', 'b');
      expect(r.chat('BBCA').id, isNot(lama));
      r.notifier.buka((await r.riwayat.baca(lama))!);
      expect(r.chat('BBCA').pesan.first.teks, 'lama');
    },
  );

  test('CH14: hapus chat yang sedang menjawab menghentikannya dulu', () async {
    final r = _Rakitan();
    final selesai = await r.kirim('satu');
    final id = r.chat('BBCA').id;
    final hasil = await r.notifier.hapus(id);
    await selesai;
    expect(hasil.bersih, isTrue);
    expect(r.keadaan.kodeMenjawab, isNull);
    expect(r.keadaan.chatUntuk('BBCA'), isNull);
    expect(await r.riwayat.baca(id), isNull);
  });

  test('U4: hapus semua hanya saham itu', () async {
    final r = _Rakitan();
    await r.tanya('satu', 'a');
    await r.tanya('dua', 'b', kode: 'TLKM');
    await r.notifier.hapusSemua('BBCA');
    expect(await r.riwayat.daftar('BBCA'), isEmpty);
    expect(await r.riwayat.daftar('TLKM'), hasLength(1));
    expect(r.keadaan.chatUntuk('BBCA'), isNull);
    expect(r.keadaan.chatUntuk('TLKM'), isNotNull);
  });

  test('CH5: keluar app menunggu potongan tersimpan', () async {
    final r = _Rakitan();
    final selesai = await r.kirim('satu');
    await r.penjalan.kirim(const ChatPotongan('separuh'));
    await r.notifier.berhentiDanTunggu();
    final tersimpan = (await r.riwayat.daftar('BBCA')).single.pesan.last;
    expect(tersimpan.teks, 'separuh');
    expect(tersimpan.status, StatusPesanChat.dihentikan);
    await selesai;
  });
}
