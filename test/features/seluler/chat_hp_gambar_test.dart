// Gambar di chat HP (CG1 sampai CG8, artboard 41). Semua isi karangan.
import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/bersama/jam.dart';
import 'package:zystock/core/chat/gambar_chat.dart';
import 'package:zystock/core/chat_hp/model_chat_hp.dart';
import 'package:zystock/data/chat/olah_gambar_chat.dart';
import 'package:zystock/data/repositories/chat_hp_repository_contoh.dart';
import 'package:zystock/data/repositories/providers_chat_hp.dart';
import 'package:zystock/data/seluler/sumber_gambar_hp.dart';
import 'package:zystock/features/seluler/layar_chat_hp.dart';
import 'package:zystock/features/seluler/tombol_tanya_hp.dart';

import 'pasang_seluler.dart';

/// PNG 1x1 yang sah.
final _png = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGA'
  'WjR9awAAAABJRU5ErkJggg==',
);

class _Server extends ChatHpRepositoryContoh {
  _Server() : super(sekarang: () => kini);

  static DateTime kini = DateTime.utc(2026, 12, 27, 13);
  bool unggahGagal = false;
  Completer<void>? tahanUnggah;

  @override
  Future<void> unggahGambar(String nama, Uint8List png) async {
    await tahanUnggah?.future;
    if (unggahGagal) throw const GalatChatHp(JenisGalatChatHp.jaringan);
    await super.unggahGambar(nama, png);
  }

  Future<PesanChatHp> pesanTunggal() async =>
      (await daftar()).single.pesan.single;
}

class _Pemilih implements PemilihGambarHp {
  Uint8List? hasil = _png;
  Uint8List? tertinggal;
  final diminta = <SumberGambarHp>[];

  @override
  Future<Uint8List?> ambil(SumberGambarHp sumber) async {
    diminta.add(sumber);
    return hasil;
  }

  @override
  Future<Uint8List?> yangTertinggal() async {
    final t = tertinggal;
    tertinggal = null;
    return t;
  }
}

class _Rakitan {
  _Rakitan() {
    _Server.kini = DateTime.utc(2026, 12, 27, 13);
  }

  final server = _Server();
  final pemilih = _Pemilih();
  bool terlaluBesar = false;

  List<Override> get overrides => [
    chatHpRepositoryProvider.overrideWithValue(server),
    pemilihGambarHpProvider.overrideWithValue(pemilih),
    sumberJamProvider.overrideWithValue(() => _Server.kini),
    pengolahGambarChatProvider.overrideWithValue(
      (byte) async => terlaluBesar
          ? const GambarDitolak(pesanGambarTerlaluBesar)
          : GambarSiap(byte),
    ),
  ];
}

void _tanpaGerak(WidgetTester tester) {
  tester.platformDispatcher.accessibilityFeaturesTestValue =
      const FakeAccessibilityFeatures(disableAnimations: true);
  addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
}

Future<void> _bukaChat(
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
  await tester.tap(find.byType(TombolTanyaHp));
  await tester.pumpAndSettle();
  expect(find.byType(LayarChatHp), findsOneWidget);
}

Future<void> _ketuk(WidgetTester tester, String nama) async {
  await tester.tap(find.bySemanticsLabel(nama));
  await tester.pumpAndSettle();
}

Future<void> _pilih(WidgetTester tester, [String sumber = 'Galeri']) async {
  await _ketuk(tester, 'Lampirkan gambar');
  await tester.tap(find.text(sumber));
  await tester.pumpAndSettle();
}

/// Bacaan berkala selesai, supaya tidak ada pewaktu yang tertinggal.
Future<void> _akhiri(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox.shrink());
  await tester.pump(const Duration(seconds: 15));
}

void main() {
  testWidgets('pilih dari galeri: peringatan, sakelar mati, lalu kirim', (
    tester,
  ) async {
    final r = _Rakitan();
    await _bukaChat(tester, r);
    await _ketuk(tester, 'Lampirkan gambar');
    expect(find.text('Lampirkan gambar'), findsOneWidget);
    expect(find.textContaining('dihapus setelah laptop'), findsOneWidget);
    await tester.tap(find.text('Galeri'));
    await tester.pumpAndSettle();
    expect(r.pemilih.diminta, [SumberGambarHp.galeri]);
    expect(find.text(peringatanKirimGambar), findsOneWidget);
    expect(find.text('Data app tidak ikut dikirim'), findsOneWidget);
    expect(tester.widget<Switch>(find.byType(Switch)).value, isFalse);
    // Tanpa tulisan: pertanyaan bawaan.
    await _ketuk(tester, 'Kirim');
    final p = await r.server.pesanTunggal();
    expect(p.pertanyaan, pertanyaanBawaanGambar);
    expect(p.sertakanData, isFalse);
    expect(r.server.bucket.keys, [p.gambar]);
    expect(r.server.salinan[p.gambar], _png);
    expect(find.text(peringatanKirimGambar), findsNothing);
    expect(find.byKey(const Key('gambar-gelembung')), findsOneWidget);
    await _akhiri(tester);
  });

  testWidgets('sakelar hidup dan pertanyaan sendiri, dari kamera', (
    tester,
  ) async {
    final r = _Rakitan();
    await _bukaChat(tester, r);
    await _pilih(tester, 'Kamera');
    expect(r.pemilih.diminta, [SumberGambarHp.kamera]);
    await tester.tap(find.byType(Switch));
    await tester.pump();
    expect(find.text('Data app tidak ikut dikirim'), findsNothing);
    await tester.enterText(find.byKey(kunciKotakChat), 'trennya?');
    await tester.pump();
    await _ketuk(tester, 'Kirim');
    final p = await r.server.pesanTunggal();
    expect(p.pertanyaan, 'trennya?');
    expect(p.sertakanData, isTrue);
    await _akhiri(tester);
  });

  testWidgets('batal memilih, lepas gambar', (tester) async {
    final r = _Rakitan()..pemilih.hasil = null;
    await _bukaChat(tester, r);
    await _pilih(tester);
    expect(find.text(peringatanKirimGambar), findsNothing);
    r.pemilih.hasil = _png;
    await _pilih(tester);
    await _ketuk(tester, 'Lepas gambar');
    expect(find.text(peringatanKirimGambar), findsNothing);
    await _akhiri(tester);
  });

  testWidgets('bukan gambar dan terlalu besar ditolak dengan pesan (CG2)', (
    tester,
  ) async {
    final r = _Rakitan()..pemilih.hasil = Uint8List.fromList([1, 2, 3]);
    await _bukaChat(tester, r);
    await _pilih(tester);
    expect(find.text(pesanBukanGambar), findsOneWidget);
    expect(find.text(peringatanKirimGambar), findsNothing);
    r.pemilih.hasil = _png;
    r.terlaluBesar = true;
    await _pilih(tester);
    expect(find.text(pesanGambarTerlaluBesar), findsOneWidget);
    expect(find.text(peringatanKirimGambar), findsNothing);
    expect(r.server.bucket, isEmpty);
    await _akhiri(tester);
  });

  testWidgets('unggah gagal: tidak ada baris, lalu kirim ulang (CG4)', (
    tester,
  ) async {
    final r = _Rakitan()..server.unggahGagal = true;
    await _bukaChat(tester, r);
    await _pilih(tester);
    await _ketuk(tester, 'Kirim');
    expect(find.text('Gambar gagal terkirim'), findsOneWidget);
    expect(await r.server.daftar(), isEmpty);
    r.server.unggahGagal = false;
    await tester.tap(find.text('Kirim ulang'));
    await tester.pumpAndSettle();
    expect(find.text('Gambar gagal terkirim'), findsNothing);
    expect((await r.server.pesanTunggal()).gambar, isNotNull);
    await _akhiri(tester);
  });

  testWidgets('unggah gagal: "Ubah dulu" mengembalikan ke kotak tulis', (
    tester,
  ) async {
    final r = _Rakitan()..server.unggahGagal = true;
    await _bukaChat(tester, r);
    await _pilih(tester);
    await tester.enterText(find.byKey(kunciKotakChat), 'cek ini');
    await tester.pump();
    await _ketuk(tester, 'Kirim');
    await tester.tap(find.text('Ubah dulu'));
    await tester.pumpAndSettle();
    expect(find.text('Gambar gagal terkirim'), findsNothing);
    expect(find.text(peringatanKirimGambar), findsOneWidget);
    expect(find.text('cek ini'), findsOneWidget);
    await _akhiri(tester);
  });

  testWidgets('mengunggah: tahap tampil, bisa dibatalkan', (tester) async {
    final r = _Rakitan();
    final tahan = r.server.tahanUnggah = Completer<void>();
    await _bukaChat(tester, r);
    await _pilih(tester);
    await _ketuk(tester, 'Kirim');
    expect(find.text('Mengunggah gambar'), findsOneWidget);
    await _ketuk(tester, 'Batalkan unggahan');
    tahan.complete();
    await tester.pumpAndSettle();
    expect(await r.server.daftar(), isEmpty);
    expect(r.server.bucket, isEmpty);
    expect(find.text(peringatanKirimGambar), findsOneWidget);
    await _akhiri(tester);
  });

  testWidgets('app dimatikan saat kamera terbuka: gambarnya kembali (CG1)', (
    tester,
  ) async {
    final r = _Rakitan()..pemilih.tertinggal = _png;
    await _bukaChat(tester, r);
    expect(find.text(peringatanKirimGambar), findsOneWidget);
    await _akhiri(tester);
  });

  testWidgets('jawaban dari gambar bertag, tidak dicek (CG6)', (tester) async {
    final r = _Rakitan();
    await _bukaChat(tester, r);
    await _pilih(tester);
    await _ketuk(tester, 'Kirim');
    final p = await r.server.pesanTunggal();
    await r.server.ambil(p.id);
    await r.server.tutup(
      p.id,
      StatusChatHp.selesai,
      jawaban: 'Harga mendatar di dekat garis bawah.',
    );
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
    expect(find.text('Dari gambar'), findsOneWidget);
    expect(find.text('Tidak dicek dengan data app'), findsOneWidget);
    await _akhiri(tester);
  });

  testWidgets('salinan hilang di HP: kotak keterangan (CG7)', (tester) async {
    final r = _Rakitan();
    final chat = await r.server.buatChat('^JKSE');
    await r.server.kirim(
      chat,
      'ini apa?',
      gambar: '00000000-0000-4000-8000-000000000001.png',
      sertakanData: false,
    );
    await _bukaChat(tester, r);
    expect(find.text('Gambar tidak ada di HP ini'), findsOneWidget);
    await _akhiri(tester);
  });

  testWidgets('sisa berkas di server dibersihkan (CG8)', (tester) async {
    final r = _Rakitan();
    const lama = '00000000-0000-4000-8000-00000000000a.png';
    const baru = '00000000-0000-4000-8000-00000000000b.png';
    const gagal = '00000000-0000-4000-8000-00000000000c.png';
    _Server.kini = DateTime.utc(2026, 12, 25);
    await r.server.unggahGambar(lama, _png);
    _Server.kini = DateTime.utc(2026, 12, 27, 13);
    await r.server.unggahGambar(baru, _png);
    await r.server.unggahGambar(gagal, _png);
    final chat = await r.server.buatChat('^JKSE');
    final id = await r.server.kirim(chat, 'x', gambar: gagal);
    await r.server.ambil(id);
    await r.server.tutup(id, StatusChatHp.gagal, alasan: 'gagal');
    await _bukaChat(tester, r);
    expect(r.server.bucket.keys, [baru]);
    await _akhiri(tester);
  });

  testWidgets('salinan tanpa chat dipangkas saat dibaca (CG7)', (tester) async {
    final r = _Rakitan();
    await r.server.simpanSalinanGambar(
      '00000000-0000-4000-8000-00000000000d.png',
      _png,
    );
    await _bukaChat(tester, r);
    expect(r.server.salinan, isEmpty);
    await _akhiri(tester);
  });

  testWidgets('hapus chat ikut menghapus berkas dan salinannya', (
    tester,
  ) async {
    final r = _Rakitan();
    await _bukaChat(tester, r);
    await _pilih(tester);
    await _ketuk(tester, 'Kirim');
    await _ketuk(tester, 'Riwayat chat');
    await _ketuk(tester, 'Hapus chat $pertanyaanBawaanGambar');
    await tester.pump(const Duration(seconds: 6));
    await tester.pumpAndSettle();
    expect(await r.server.daftar(), isEmpty);
    expect(r.server.bucket, isEmpty);
    expect(r.server.salinan, isEmpty);
    await _akhiri(tester);
  });

  testWidgets('teks 200% di 360x740: lampiran tanpa luapan', (tester) async {
    final r = _Rakitan();
    await _bukaChat(tester, r, ukuran: const Size(360, 740), skalaTeks: 2);
    await _pilih(tester);
    expect(tester.takeException(), isNull);
    await _ketuk(tester, 'Kirim');
    expect(tester.takeException(), isNull);
    await _akhiri(tester);
  });

  for (final skala in [1.0, 2.0]) {
    testWidgets('keyboard terbuka, teks ${skala}x: tanpa luapan', (
      tester,
    ) async {
      final r = _Rakitan()..terlaluBesar = false;
      await _bukaChat(
        tester,
        r,
        ukuran: const Size(360, 740),
        skalaTeks: skala,
      );
      await _pilih(tester);
      tester.view.viewInsets = FakeViewPadding(
        bottom: 300 * tester.view.devicePixelRatio,
      );
      addTearDown(tester.view.resetViewInsets);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.byKey(kunciKotakChat).hitTestable(), findsOneWidget);
      expect(find.bySemanticsLabel('Kirim').hitTestable(), findsOneWidget);
      await _akhiri(tester);
    });
  }
}
