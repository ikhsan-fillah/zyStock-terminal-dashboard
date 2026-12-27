// Layar chat dan tombol Tanya di HP (CP13 sampai CP22, DK3, DK4). Semua isi di
// sini karangan.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:zystock/bersama/jam.dart';
import 'package:zystock/bersama/saham_terpilih.dart';
import 'package:zystock/core/chat_hp/model_chat_hp.dart';
import 'package:zystock/core/swing/analisa_b/penyebab_gagal.dart';
import 'package:zystock/data/repositories/chat_hp_repository_contoh.dart';
import 'package:zystock/data/repositories/providers_chat_hp.dart';
import 'package:zystock/data/seluler/pengaturan_seluler.dart';
import 'package:zystock/data/seluler/providers_seluler.dart';
import 'package:zystock/features/seluler/app_seluler.dart';
import 'package:zystock/features/seluler/isi_chat_hp.dart';
import 'package:zystock/features/seluler/layar_chat_hp.dart';
import 'package:zystock/features/seluler/tombol_tanya_hp.dart';

import 'pasang_seluler.dart';

class _Server extends ChatHpRepositoryContoh {
  _Server(DateTime Function() jam) : super(sekarang: jam);

  bool offline = false;
  int panggilanDaftar = 0;
  int panggilanKirim = 0;
  Completer<void>? tahanKirim;
  GalatChatHp? galatKirim;

  @override
  Future<List<ChatHp>> daftar() async {
    panggilanDaftar++;
    if (offline) throw const GalatChatHp(JenisGalatChatHp.jaringan);
    return super.daftar();
  }

  @override
  Future<String> buatChat(String kode) async {
    if (offline) throw const GalatChatHp(JenisGalatChatHp.jaringan);
    return super.buatChat(kode);
  }

  @override
  Future<String> kirim(
    String chatId,
    String pertanyaan, {
    String? gambar,
    bool? sertakanData,
  }) async {
    panggilanKirim++;
    await tahanKirim?.future;
    if (galatKirim case final g?) throw g;
    return super.kirim(
      chatId,
      pertanyaan,
      gambar: gambar,
      sertakanData: sertakanData,
    );
  }
}

class _Rakitan {
  _Rakitan() {
    server = _Server(() => sekarang);
  }

  DateTime sekarang = DateTime.utc(2026, 12, 27, 13);
  late final _Server server;

  List<Override> get overrides => [
    chatHpRepositoryProvider.overrideWithValue(server),
    sumberJamProvider.overrideWithValue(() => sekarang),
  ];
}

/// Gerak dikurangi: cincin dan garis bergerak tidak menahan `pumpAndSettle`.
void _tanpaGerak(WidgetTester tester) {
  tester.platformDispatcher.accessibilityFeaturesTestValue =
      const FakeAccessibilityFeatures(disableAnimations: true);
  addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
}

Future<void> _pasang(
  WidgetTester tester,
  _Rakitan r, {
  Size ukuran = const Size(390, 844),
  double skalaTeks = 1,
}) async {
  _tanpaGerak(tester);
  await pasangSeluler(
    tester,
    overrides: r.overrides,
    ukuran: ukuran,
    skalaTeks: skalaTeks,
  );
}

ProviderContainer _wadah(WidgetTester tester) =>
    ProviderScope.containerOf(tester.element(find.byType(ZyStockSeluler)));

Future<void> _bukaChat(WidgetTester tester) async {
  await tester.tap(find.byType(TombolTanyaHp));
  await tester.pumpAndSettle();
  expect(find.byType(LayarChatHp), findsOneWidget);
}

/// Satu putaran baca berkala.
Future<void> _putaran(WidgetTester tester) async {
  await tester.pump(const Duration(seconds: 2));
  await tester.pumpAndSettle();
}

Future<void> _kirim(WidgetTester tester, String teks) async {
  await tester.enterText(find.byKey(kunciKotakChat), teks);
  await tester.pump();
  await tester.tap(find.bySemanticsLabel('Kirim'));
  await tester.pumpAndSettle();
}

String _isiKotak(WidgetTester tester) =>
    tester.widget<TextField>(find.byKey(kunciKotakChat)).controller!.text;

/// Pertanyaan terakhir di server.
Future<PesanChatHp> _baris(_Rakitan r) async =>
    (await r.server.daftar()).first.pesan.last;

Future<void> _jawab(
  _Rakitan r,
  String jawaban, {
  List<String>? perluDicek,
  String? tanggal = '2026-12-23',
}) async {
  final p = await _baris(r);
  await r.server.ambil(p.id);
  await r.server.tutup(
    p.id,
    StatusChatHp.selesai,
    jawaban: jawaban,
    tanggalAcuan: tanggal,
    perluDicek: perluDicek,
  );
}

Finder _teks(String potongan) =>
    find.textContaining(potongan, findRichText: true);

void main() {
  group('tombol Tanya (DK3, DK4, CP3)', () {
    testWidgets('tanpa fitur chat: tombol tidak tampil', (tester) async {
      _tanpaGerak(tester);
      await pasangSeluler(tester);
      expect(find.byType(TombolTanyaHp), findsNothing);
    });

    testWidgets('tampil 72 px di kanan dock dan membuka chat', (tester) async {
      await _pasang(tester, _Rakitan());
      expect(tester.getSize(find.byType(TombolTanyaHp)), const Size(72, 72));
      expect(find.bySemanticsLabel('Tanya Claude'), findsOneWidget);
      await _bukaChat(tester);
      expect(find.text('Sonnet, lewat laptop'), findsOneWidget);
      expect(find.text('Bukan saran investasi'), findsOneWidget);
      expect(find.byType(TombolTanyaHp), findsNothing);
      await tester.tap(find.bySemanticsLabel('Tutup chat'));
      await tester.pumpAndSettle();
      expect(find.byType(LayarChatHp), findsNothing);
    });

    testWidgets('Proses saat menunggu, Siap sampai dibuka (CP22)', (
      tester,
    ) async {
      final r = _Rakitan();
      await _pasang(tester, r);
      await _bukaChat(tester);
      await _kirim(tester, 'Ringkas pasar');
      await tester.tap(find.bySemanticsLabel('Tutup chat'));
      await tester.pumpAndSettle();
      expect(find.text('Proses'), findsOneWidget);
      expect(
        find.bySemanticsLabel('Buka chat, menunggu jawaban'),
        findsOneWidget,
      );
      await _jawab(r, 'Sudah.');
      await _putaran(tester);
      expect(find.text('Siap'), findsOneWidget);
      expect(find.bySemanticsLabel('Buka chat, jawaban siap'), findsOneWidget);
      await _bukaChat(tester);
      expect(_teks('Sudah.'), findsOneWidget);
      await tester.tap(find.bySemanticsLabel('Tutup chat'));
      await tester.pumpAndSettle();
      expect(find.text('Siap'), findsNothing);
      expect(find.text('Tanya'), findsOneWidget);
    });
  });

  testWidgets('pemasangan app HP membawa tombol Tanya', (tester) async {
    _tanpaGerak(tester);
    await pasangSeluler(
      tester,
      overrides: overridePenyimpanan(cache: null, pengaturan: null),
    );
    expect(find.byType(TombolTanyaHp), findsOneWidget);
  });

  testWidgets('jawaban yang sudah dibuka diingat di HP (CP22)', (tester) async {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    final pengaturan = (await tester.runAsync(PengaturanSeluler.buka))!;
    final r = _Rakitan();
    _tanpaGerak(tester);
    await pasangSeluler(
      tester,
      overrides: [
        ...r.overrides,
        pengaturanSelulerProvider.overrideWithValue(pengaturan),
      ],
    );
    await _bukaChat(tester);
    await _kirim(tester, 'satu');
    expect(pengaturan.chatDibaca, isNull);
    await _jawab(r, 'Sudah.');
    await _putaran(tester);
    expect(pengaturan.chatDibaca, (await _baris(r)).id);
  });

  group('konteks (CP21) dan keadaan awal', () {
    testWidgets('dari IHSG: IHSG; keping berganti konteks', (tester) async {
      await _pasang(tester, _Rakitan());
      await _bukaChat(tester);
      expect(_teks('Tanya soal IHSG'), findsOneWidget);
      expect(find.text('Ringkas kondisi pasar hari ini'), findsOneWidget);
      await tester.tap(find.bySemanticsLabel('Chat tentang IHSG, ganti'));
      await tester.pumpAndSettle();
      expect(_teks('Tanya soal saham'), findsOneWidget);
    });

    testWidgets('dari Detail: saham terpilih', (tester) async {
      await _pasang(tester, _Rakitan());
      _wadah(tester).read(sahamTerpilihProvider.notifier).pilih('BBCA');
      await tester.tap(tombolTab('Detail'));
      await tester.pumpAndSettle();
      await _bukaChat(tester);
      expect(_teks('Tanya soal BBCA'), findsOneWidget);
      expect(find.text('Ringkas kondisi teknikal BBCA'), findsOneWidget);
      expect(_teks('Data penutupan '), findsOneWidget);
    });

    testWidgets('dari daftar Analisa: Umum', (tester) async {
      await _pasang(tester, _Rakitan());
      await tester.tap(tombolTab('Analisa'));
      await tester.pumpAndSettle();
      await _bukaChat(tester);
      expect(_teks('Tanya soal saham'), findsOneWidget);
    });
  });

  group('kirim (CP17)', () {
    testWidgets('saran terkirim dan menunggu laptop', (tester) async {
      final r = _Rakitan();
      await _pasang(tester, r);
      await _bukaChat(tester);
      await tester.tap(find.text('Ringkas kondisi pasar hari ini'));
      await tester.pumpAndSettle();
      expect(find.text('Pertanyaan terkirim, menunggu laptop'), findsOneWidget);
      final chat = (await r.server.daftar()).single;
      expect(chat.kode, '^JKSE');
      expect(chat.pesan.single.status, StatusChatHp.antre);
    });

    testWidgets('diketuk dua kali cepat: sekali; teks ada sampai diterima', (
      tester,
    ) async {
      final r = _Rakitan()..server.tahanKirim = Completer<void>();
      await _pasang(tester, r);
      await _bukaChat(tester);
      await tester.enterText(find.byKey(kunciKotakChat), 'satu');
      await tester.pump();
      await tester.tap(find.bySemanticsLabel('Kirim'));
      await tester.pump();
      await tester.tap(find.bySemanticsLabel('Kirim'));
      await tester.pump();
      expect(_isiKotak(tester), 'satu');
      r.server.tahanKirim!.complete();
      await tester.pumpAndSettle();
      expect(r.server.panggilanKirim, 1);
      expect(_isiKotak(tester), '');
    });

    testWidgets('ditolak server: pesannya tampil dan teks tetap', (
      tester,
    ) async {
      final r = _Rakitan()
        ..server.galatKirim = const GalatChatHp(JenisGalatChatHp.batasHarian);
      await _pasang(tester, r);
      await _bukaChat(tester);
      await _kirim(tester, 'satu');
      expect(
        _teks('Batas 50 pertanyaan per hari sudah tercapai.'),
        findsOneWidget,
      );
      expect(_isiKotak(tester), 'satu');
      await tester.pump(const Duration(seconds: 10));
      await tester.pumpAndSettle();
    });
  });

  testWidgets('"+" lalu pertanyaan contoh membuat chat baru', (tester) async {
    final r = _Rakitan();
    await _pasang(tester, r);
    await _bukaChat(tester);
    await _kirim(tester, 'satu');
    await _jawab(r, 'Sudah.');
    await _putaran(tester);
    await tester.tap(find.bySemanticsLabel('Chat baru'));
    await tester.pumpAndSettle();
    expect(_teks('Sudah.'), findsNothing);
    await tester.tap(find.text('Ringkas kondisi pasar hari ini'));
    await tester.pumpAndSettle();
    final chat = await r.server.daftar();
    expect(chat, hasLength(2));
    expect(chat.every((c) => c.pesan.length == 1), isTrue);
  });

  group('keadaan (CP14, CP15)', () {
    testWidgets('"belum menjawab" muncul tepat sesudah 1 menit', (
      tester,
    ) async {
      final r = _Rakitan();
      await _pasang(tester, r);
      await _bukaChat(tester);
      await _kirim(tester, 'satu');
      r.sekarang = r.sekarang.add(const Duration(seconds: 59));
      await _putaran(tester);
      expect(find.text('Laptop belum menjawab'), findsNothing);
      r.sekarang = r.sekarang.add(const Duration(seconds: 2));
      await _putaran(tester);
      expect(find.text('Laptop belum menjawab'), findsOneWidget);
      expect(find.text('Belum diambil laptop, sudah 1 menit'), findsOneWidget);
      expect(_teks('paling lama 12 jam'), findsOneWidget);
      expect(
        find.text('Laptop menyala dan tersambung internet'),
        findsOneWidget,
      );
      expect(
        find.text('App zyStock di laptop terbuka dan sudah login'),
        findsOneWidget,
      );
      expect(
        find.text('Saklar "Terima permintaan dari HP" menyala'),
        findsOneWidget,
      );
      expect(find.text('Batalkan pertanyaan'), findsOneWidget);
    });

    testWidgets('batal mengembalikan teks dan menyembunyikan baris', (
      tester,
    ) async {
      final r = _Rakitan();
      await _pasang(tester, r);
      await _bukaChat(tester);
      await _kirim(tester, 'mau dibatalkan');
      await tester.tap(find.bySemanticsLabel('Batalkan pertanyaan'));
      await tester.pumpAndSettle();
      expect(_isiKotak(tester), 'mau dibatalkan');
      expect((await _baris(r)).status, StatusChatHp.batal);
      expect(find.text('Pertanyaan terkirim, menunggu laptop'), findsNothing);
      expect(find.byType(GelembungTanyaHp), findsNothing);
    });

    testWidgets('ambil data, berpikir, menulis, lalu dihentikan', (
      tester,
    ) async {
      final r = _Rakitan();
      await _pasang(tester, r);
      _wadah(tester).read(sahamTerpilihProvider.notifier).pilih('BBCA');
      await tester.tap(tombolTab('Detail'));
      await tester.pumpAndSettle();
      await _bukaChat(tester);
      await _kirim(tester, 'satu');
      final p = await _baris(r);
      await r.server.ambil(p.id);
      await _putaran(tester);
      expect(find.text('Laptop mengambil data BBCA'), findsOneWidget);
      await r.server.perbarui(p.id, tahap: TahapChatHp.berpikir);
      await _putaran(tester);
      expect(find.text('Claude sedang berpikir'), findsOneWidget);
      await r.server.perbarui(
        p.id,
        tahap: TahapChatHp.menulis,
        jawaban: 'Harga sedang',
      );
      await _putaran(tester);
      expect(_teks('Harga sedang'), findsOneWidget);
      expect(find.text('Claude sedang berpikir'), findsNothing);
      await tester.tap(find.bySemanticsLabel('Hentikan jawaban'));
      await tester.pumpAndSettle();
      expect(
        find.text('Dihentikan. Jawaban di atas belum lengkap.'),
        findsOneWidget,
      );
      expect((await _baris(r)).status, StatusChatHp.dihentikan);
    });

    testWidgets('langganan penuh: kirim ulang menambah lalu menghapus', (
      tester,
    ) async {
      final r = _Rakitan();
      await _pasang(tester, r);
      await _bukaChat(tester);
      await _kirim(tester, 'satu');
      final lama = await _baris(r);
      await r.server.ambil(lama.id);
      await r.server.tutup(
        lama.id,
        StatusChatHp.gagal,
        penyebab: PenyebabGagal.langganan,
      );
      await _putaran(tester);
      expect(find.text('Batas langganan Claude penuh'), findsOneWidget);
      await tester.tap(find.text('Kirim ulang'));
      await tester.pumpAndSettle();
      final pesan = (await r.server.daftar()).single.pesan;
      expect(pesan.single.id, isNot(lama.id));
      expect(pesan.single.status, StatusChatHp.antre);
      expect(find.text('Batas langganan Claude penuh'), findsNothing);
    });

    testWidgets('gagal lain memakai alasan dari laptop', (tester) async {
      final r = _Rakitan();
      await _pasang(tester, r);
      await _bukaChat(tester);
      await _kirim(tester, 'satu');
      final p = await _baris(r);
      await r.server.ambil(p.id);
      await r.server.tutup(
        p.id,
        StatusChatHp.gagal,
        alasan: 'Dihentikan di laptop sebelum ada jawaban.',
      );
      await _putaran(tester);
      expect(find.text('Claude tidak menjawab'), findsOneWidget);
      expect(
        find.text('Dihentikan di laptop sebelum ada jawaban.'),
        findsOneWidget,
      );
      expect(find.text('Kirim ulang'), findsOneWidget);
    });

    testWidgets('kedaluwarsa: kirim ulang atau hapus', (tester) async {
      final r = _Rakitan();
      await _pasang(tester, r);
      await _bukaChat(tester);
      await _kirim(tester, 'satu');
      final p = await _baris(r);
      await r.server.ambil(p.id);
      await r.server.tutup(p.id, StatusChatHp.kedaluwarsa);
      await _putaran(tester);
      expect(find.text('Pertanyaan ini kedaluwarsa'), findsOneWidget);
      expect(find.text('Kirim ulang'), findsOneWidget);
      await tester.tap(find.text('Hapus'));
      await tester.pumpAndSettle();
      expect((await r.server.daftar()).single.pesan, isEmpty);
    });

    testWidgets('offline: kartu, kotak menunggu, kirim mati', (tester) async {
      final r = _Rakitan();
      await _pasang(tester, r);
      await _bukaChat(tester);
      await _kirim(tester, 'satu');
      await _jawab(r, 'Jawaban lama.');
      await _putaran(tester);
      await tester.tap(find.bySemanticsLabel('Tutup chat'));
      await tester.pumpAndSettle();
      r.server.offline = true;
      await _bukaChat(tester);
      expect(find.text('HP sedang offline'), findsOneWidget);
      expect(_teks('Jawaban lama.'), findsOneWidget);
      expect(find.text('Menunggu koneksi'), findsOneWidget);
      await tester.enterText(find.byKey(kunciKotakChat), 'dua');
      await tester.pump();
      await tester.tap(find.bySemanticsLabel('Kirim'));
      await tester.pumpAndSettle();
      expect(r.server.panggilanKirim, 1);
      r.server.offline = false;
      await tester.pump(const Duration(seconds: 10));
      await tester.pumpAndSettle();
      expect(find.text('HP sedang offline'), findsNothing);
    });

    testWidgets('pembacaan berkala berhenti di latar (CP13)', (tester) async {
      final r = _Rakitan();
      await _pasang(tester, r);
      await _bukaChat(tester);
      await _kirim(tester, 'satu');
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      final sebelum = r.server.panggilanDaftar;
      await tester.pump(const Duration(seconds: 10));
      expect(r.server.panggilanDaftar, sebelum);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();
      expect(r.server.panggilanDaftar, sebelum + 1);
    });
  });

  group('jawaban (CP18, CP19)', () {
    Future<_Rakitan> dijawab(
      WidgetTester tester,
      String jawaban, {
      List<String>? perluDicek,
      Size ukuran = const Size(390, 844),
    }) async {
      final r = _Rakitan();
      await _pasang(tester, r, ukuran: ukuran);
      await _bukaChat(tester);
      await _kirim(tester, 'satu');
      await _jawab(r, jawaban, perluDicek: perluDicek);
      await _putaran(tester);
      expect(tester.takeException(), isNull);
      return r;
    }

    testWidgets('kalimat utama, baris angka, dan keterangan', (tester) async {
      await dijawab(
        tester,
        'BBCA tutup 5.950.\n\n- **5.935** MA20, harga di atasnya\n'
        '- butir tanpa angka\n\nPenutup.',
        perluDicek: const [],
      );
      final utama = tester.widget<Text>(find.text('BBCA tutup 5.950.'));
      expect(utama.textSpan!.style!.fontSize, 25);
      expect(find.byType(BarisAngkaHp), findsOneWidget);
      expect(tester.getSize(find.byKey(const Key('angka-baris'))).width, 104);
      expect(_teks('harga di atasnya'), findsOneWidget);
      expect(_teks('butir tanpa angka'), findsOneWidget);
      expect(
        find.text('Penutupan 23 Des 2026, angka ada di data'),
        findsOneWidget,
      );
      expect(find.bySemanticsLabel('Salin jawaban'), findsOneWidget);
    });

    testWidgets('perlu_dicek berisi: angka bertanda "?" dan peringatan', (
      tester,
    ) async {
      await dijawab(tester, 'Area 5.425 perlu dilihat.', perluDicek: ['5.425']);
      expect(_teks('5.425 ?'), findsOneWidget);
      expect(_teks('Cek dulu: 5.425 tidak ada di data app.'), findsOneWidget);
      expect(find.text('Penutupan 23 Des 2026'), findsOneWidget);
    });

    testWidgets('perlu_dicek null: tanpa klaim apa pun', (tester) async {
      await dijawab(tester, 'Jawaban.');
      expect(find.text('Penutupan 23 Des 2026'), findsOneWidget);
      expect(_teks('angka ada di data'), findsNothing);
      expect(_teks('Cek dulu'), findsNothing);
    });

    testWidgets('paragraf pertama panjang: bukan kalimat utama', (
      tester,
    ) async {
      final panjang = 'Kalimat panjang sekali. ' * 10;
      await dijawab(tester, panjang.trim());
      final teks = tester.widget<Text>(find.text(panjang.trim()));
      expect(teks.textSpan!.style!.fontSize, 16);
    });

    testWidgets('tanpa format, sangat panjang: tetap terbaca', (tester) async {
      await dijawab(tester, '**rusak\n- \n-tanpa spasi ${'x ' * 4000}');
    });

    testWidgets('jawaban kosong ditulis "-"', (tester) async {
      await dijawab(tester, '');
      expect(find.text('-'), findsOneWidget);
    });
  });

  testWidgets('sedang membaca ke atas: daftar tidak meloncat', (tester) async {
    final r = _Rakitan();
    await _pasang(tester, r);
    await _bukaChat(tester);
    await _kirim(tester, 'satu');
    final p = await _baris(r);
    final panjang = 'Baris jawaban yang cukup panjang.\n\n' * 60;
    await r.server.ambil(p.id);
    await r.server.perbarui(p.id, tahap: TahapChatHp.menulis, jawaban: panjang);
    await _putaran(tester);
    final gulir = tester
        .widget<SingleChildScrollView>(
          find.ancestor(
            of: find.byType(GelembungTanyaHp),
            matching: find.byType(SingleChildScrollView),
          ),
        )
        .controller!;
    // Di dasar: ikut turun.
    expect(gulir.offset, gulir.position.maxScrollExtent);
    await tester.dragFrom(const Offset(195, 300), const Offset(0, 500));
    await tester.pumpAndSettle();
    final posisi = gulir.offset;
    expect(posisi, lessThan(gulir.position.maxScrollExtent - 40));
    await r.server.perbarui(
      p.id,
      tahap: TahapChatHp.menulis,
      jawaban: '$panjang$panjang',
    );
    await _putaran(tester);
    expect(gulir.offset, posisi);
  });

  testWidgets('teks 200% di 360x740 dengan papan ketik: tanpa luapan', (
    tester,
  ) async {
    final r = _Rakitan();
    await _pasang(tester, r, ukuran: const Size(360, 740), skalaTeks: 2);
    await _bukaChat(tester);
    tester.view.viewInsets = const FakeViewPadding(bottom: 300);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await _kirim(tester, 'satu dua tiga empat lima enam tujuh delapan');
    expect(tester.takeException(), isNull);
    await _jawab(
      r,
      'Ringkas.\n\n- **5.935** MA20, harga di atasnya',
      perluDicek: ['5.935'],
    );
    await _putaran(tester);
    expect(tester.takeException(), isNull);
    expect(
      tester.getRect(find.byKey(kunciKotakChat)).bottom,
      lessThanOrEqualTo(440),
    );
  });
}
