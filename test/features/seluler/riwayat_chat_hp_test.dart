// Riwayat dan hapus chat di HP (CP23 sampai CP27, GB2, GB5). Semua isi
// karangan.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/chat_hp/model_chat_hp.dart';
import 'package:zystock/data/repositories/chat_hp_repository_contoh.dart';
import 'package:zystock/data/repositories/providers_chat_hp.dart';
import 'package:zystock/features/seluler/app_seluler.dart';
import 'package:zystock/features/seluler/layar_chat_hp.dart';
import 'package:zystock/features/seluler/layar_riwayat_chat_hp.dart';
import 'package:zystock/features/seluler/tombol_tanya_hp.dart';

import 'pasang_seluler.dart';

class _Server extends ChatHpRepositoryContoh {
  bool offline = false;
  bool hapusGagal = false;
  final dihapus = <String>[];

  /// Tanggal tetap supaya urutan dan teksnya bisa diuji.
  static DateTime jam = DateTime(2026, 12, 23, 20);

  _Server() : super(sekarang: () => jam = jam.add(const Duration(minutes: 1)));

  @override
  Future<List<ChatHp>> daftar() async {
    if (offline) throw const GalatChatHp(JenisGalatChatHp.jaringan);
    return super.daftar();
  }

  @override
  Future<void> hapusChat(String chatId) async {
    if (hapusGagal || offline) {
      throw const GalatChatHp(JenisGalatChatHp.jaringan);
    }
    dihapus.add(chatId);
    await super.hapusChat(chatId);
  }

  /// Chat [kode] dengan satu pertanyaan; dijawab bila [dijawab].
  Future<String> isi(String kode, String tanya, {bool dijawab = true}) async {
    final chat = await buatChat(kode);
    final id = await kirim(chat, tanya);
    if (dijawab) {
      await ambil(id);
      await tutup(id, StatusChatHp.selesai, jawaban: 'Jawaban $tanya');
    }
    return chat;
  }

  Future<List<String>> sisa() async => [
    for (final c in await super.daftar()) c.id,
  ];
}

List<Override> _pakai(_Server s) => [
  chatHpRepositoryProvider.overrideWithValue(s),
];

void _tanpaGerak(WidgetTester tester) {
  tester.platformDispatcher.accessibilityFeaturesTestValue =
      const FakeAccessibilityFeatures(disableAnimations: true);
  addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
}

Future<void> _bukaRiwayat(
  WidgetTester tester,
  _Server server, {
  Size ukuran = const Size(390, 844),
  double skalaTeks = 1,
}) async {
  await pasangSeluler(
    tester,
    overrides: _pakai(server),
    ukuran: ukuran,
    skalaTeks: skalaTeks,
  );
  await tester.tap(find.byType(TombolTanyaHp));
  await tester.pumpAndSettle();
  await tester.tap(find.bySemanticsLabel('Riwayat chat'));
  await tester.pumpAndSettle();
  expect(find.byType(LayarRiwayatChatHp), findsOneWidget);
}

Future<void> _detik(WidgetTester tester, int detik) async {
  await tester.pump(Duration(seconds: detik));
  await tester.pumpAndSettle();
}

Future<void> _hapus(WidgetTester tester, String judul) async {
  await tester.tap(find.bySemanticsLabel('Hapus chat $judul'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('urut kegiatan terakhir, keterangan, dan kaki (CP23, CP26)', (
    tester,
  ) async {
    _tanpaGerak(tester);
    _Server.jam = DateTime(2026, 12, 23, 20);
    final s = _Server();
    await s.isi('BBCA', 'lama');
    await s.isi('*', 'menunggu', dijawab: false);
    await s.isi('^JKSE', 'baru');
    await s.buatChat('TLKM'); // tanpa pertanyaan: tidak tampil
    await _bukaRiwayat(tester, s);
    final atas = tester.getTopLeft(find.text('baru')).dy;
    expect(atas, lessThan(tester.getTopLeft(find.text('menunggu')).dy));
    expect(
      tester.getTopLeft(find.text('menunggu')).dy,
      lessThan(tester.getTopLeft(find.text('lama')).dy),
    );
    expect(find.text('Menunggu laptop'), findsOneWidget);
    expect(find.textContaining('23 Des 20.'), findsNWidgets(2));
    expect(find.textContaining(', 2 pesan'), findsNWidgets(2));
    expect(find.text('TLKM'), findsNothing);
    expect(
      find.textContaining('30 hari sejak pertanyaan terakhirnya'),
      findsOneWidget,
    );
    expect(find.textContaining('USULAN'), findsNothing);
  });

  testWidgets('saring per kode, lalu buka chat dari baris', (tester) async {
    _tanpaGerak(tester);
    final s = _Server();
    await s.isi('BBCA', 'soal bbca');
    await s.isi('^JKSE', 'soal ihsg');
    await _bukaRiwayat(tester, s);
    await tester.tap(find.bySemanticsLabel('Saring BBCA'));
    await tester.pumpAndSettle();
    expect(find.text('soal ihsg'), findsNothing);
    await tester.tap(find.text('soal bbca'));
    await tester.pumpAndSettle();
    expect(find.byType(LayarRiwayatChatHp), findsNothing);
    expect(find.byType(LayarChatHp), findsOneWidget);
    expect(find.bySemanticsLabel('Chat tentang BBCA, ganti'), findsOneWidget);
    expect(find.textContaining('Jawaban soal bbca'), findsOneWidget);
  });

  testWidgets('urungkan di detik 4: tidak ada yang dihapus', (tester) async {
    _tanpaGerak(tester);
    final s = _Server();
    final a = await s.isi('BBCA', 'satu');
    await _bukaRiwayat(tester, s);
    await _hapus(tester, 'satu');
    expect(find.text('satu'), findsNothing);
    expect(find.text('Chat dihapus'), findsOneWidget);
    await _detik(tester, 4);
    await tester.tap(find.text('Urungkan'));
    await tester.pumpAndSettle();
    expect(find.text('satu'), findsOneWidget);
    await _detik(tester, 10);
    expect(await s.sisa(), [a]);
    expect(s.dihapus, isEmpty);
  });

  testWidgets('dua hapus berturut-turut: yang pertama tetap terhapus', (
    tester,
  ) async {
    _tanpaGerak(tester);
    final s = _Server();
    final a = await s.isi('BBCA', 'satu');
    final b = await s.isi('^JKSE', 'dua');
    await _bukaRiwayat(tester, s);
    await _hapus(tester, 'satu');
    await _detik(tester, 2);
    await _hapus(tester, 'dua');
    await tester.tap(find.text('Urungkan'));
    await tester.pumpAndSettle();
    await _detik(tester, 10);
    expect(s.dihapus, [a]);
    expect(await s.sisa(), [b]);
    expect(find.text('dua'), findsOneWidget);
  });

  testWidgets('keluar layar sebelum 5 detik: tetap terhapus', (tester) async {
    _tanpaGerak(tester);
    final s = _Server();
    final a = await s.isi('BBCA', 'satu');
    await _bukaRiwayat(tester, s);
    await _hapus(tester, 'satu');
    await tester.tap(find.bySemanticsLabel('Kembali ke chat'));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('Tutup chat'));
    await tester.pumpAndSettle();
    await _detik(tester, 6);
    expect(s.dihapus, [a]);
  });

  testWidgets('app dimatikan sebelum 5 detik: tidak terhapus', (tester) async {
    _tanpaGerak(tester);
    final s = _Server();
    final a = await s.isi('BBCA', 'satu');
    await _bukaRiwayat(tester, s);
    await _hapus(tester, 'satu');
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 10));
    expect(s.dihapus, isEmpty);
    expect(await s.sisa(), [a]);
  });

  testWidgets('hapus gagal: chat muncul lagi dengan pesan', (tester) async {
    _tanpaGerak(tester);
    final s = _Server()..hapusGagal = true;
    await s.isi('BBCA', 'satu');
    await _bukaRiwayat(tester, s);
    await _hapus(tester, 'satu');
    await _detik(tester, 5);
    expect(find.text('satu'), findsOneWidget);
    expect(find.text('Chat tidak terhapus. Coba lagi.'), findsOneWidget);
    await _detik(tester, 6);
  });

  testWidgets('hapus chat yang sedang dijawab: tombol kembali "Tanya"', (
    tester,
  ) async {
    _tanpaGerak(tester);
    final s = _Server();
    final a = await s.isi('BBCA', 'satu', dijawab: false);
    await _bukaRiwayat(tester, s);
    await _hapus(tester, 'satu');
    await _detik(tester, 6);
    expect(s.dihapus, [a]);
    await tester.tap(find.bySemanticsLabel('Kembali ke chat'));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('Tutup chat'));
    await tester.pumpAndSettle();
    expect(find.text('Tanya'), findsOneWidget);
    expect(find.text('Proses'), findsNothing);
  });

  testWidgets('hapus semua saat tersaring menghapus semuanya (CP25)', (
    tester,
  ) async {
    _tanpaGerak(tester);
    final s = _Server();
    await s.isi('BBCA', 'satu');
    await s.isi('^JKSE', 'dua');
    await _bukaRiwayat(tester, s);
    await tester.tap(find.bySemanticsLabel('Saring BBCA'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hapus semua'));
    await tester.pumpAndSettle();
    expect(find.text('Hapus 2 chat?'), findsOneWidget);
    expect(
      find.text(
        'Terhapus dari HP dan server, tidak bisa dikembalikan. Salinan di '
        'laptop tetap ada.',
      ),
      findsOneWidget,
    );
    await tester.tap(find.text('Batal'));
    await tester.pumpAndSettle();
    expect(s.dihapus, isEmpty);
    await tester.tap(find.text('Hapus semua'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hapus'));
    await tester.pumpAndSettle();
    expect(await s.sisa(), isEmpty);
    expect(find.text('Belum ada chat'), findsOneWidget);
    expect(find.text('Hapus semua'), findsNothing);
  });

  testWidgets('kosong: ajakan bertanya', (tester) async {
    _tanpaGerak(tester);
    await _bukaRiwayat(tester, _Server());
    expect(find.text('Belum ada chat'), findsOneWidget);
    expect(
      find.text('Pertanyaan yang kamu kirim dari HP tersimpan di sini.'),
      findsOneWidget,
    );
    await tester.tap(find.text('Tanya Claude'));
    await tester.pumpAndSettle();
    expect(find.byType(LayarChatHp), findsOneWidget);
    expect(find.byType(LayarRiwayatChatHp), findsNothing);
  });

  testWidgets('offline: riwayat lama terbaca, hapus gagal', (tester) async {
    _tanpaGerak(tester);
    final s = _Server();
    await s.isi('BBCA', 'satu');
    await pasangSeluler(tester, overrides: _pakai(s));
    s.offline = true;
    await tester.tap(find.byType(TombolTanyaHp));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('Riwayat chat'));
    await tester.pumpAndSettle();
    expect(find.text('satu'), findsOneWidget);
    expect(find.text('HP sedang offline'), findsOneWidget);
    await _hapus(tester, 'satu');
    await _detik(tester, 5);
    expect(find.text('Chat tidak terhapus. Coba lagi.'), findsOneWidget);
    expect(find.text('satu'), findsOneWidget);
    s.offline = false;
    await _detik(tester, 10);
  });

  testWidgets('geser ke kiri menghapus, dengan gerak penuh (GB1, GB2)', (
    tester,
  ) async {
    final s = _Server();
    final a = await s.isi('BBCA', 'satu');
    await _bukaRiwayat(tester, s);
    // Geser tegak tidak membuka baris (GB6).
    await tester.drag(find.text('satu'), const Offset(0, -80));
    await tester.pumpAndSettle();
    expect(find.text('satu'), findsOneWidget);
    await tester.drag(find.text('satu'), const Offset(-260, 0));
    await tester.pumpAndSettle();
    expect(find.text('satu'), findsNothing);
    expect(find.text('Chat dihapus'), findsOneWidget);
    await _detik(tester, 5);
    expect(s.dihapus, [a]);
  });

  testWidgets('teks 200% di 360x740: tanpa luapan', (tester) async {
    _tanpaGerak(tester);
    final s = _Server();
    await s.isi('BBCA', 'Siapa pembeli dan penjual terbesar minggu ini?');
    await s.isi('*', 'Apa beda Pantau dan Berbalik?', dijawab: false);
    await _bukaRiwayat(tester, s, ukuran: const Size(360, 740), skalaTeks: 2);
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('Hapus semua'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('ikon hapus setinggi minimal 44', (tester) async {
    _tanpaGerak(tester);
    final s = _Server();
    await s.isi('BBCA', 'satu');
    await _bukaRiwayat(tester, s);
    final kotak = tester.getSize(find.bySemanticsLabel('Hapus chat satu'));
    expect(kotak.width, greaterThanOrEqualTo(44));
    expect(kotak.height, greaterThanOrEqualTo(44));
    expect(find.byType(ZyStockSeluler), findsOneWidget);
  });
}
