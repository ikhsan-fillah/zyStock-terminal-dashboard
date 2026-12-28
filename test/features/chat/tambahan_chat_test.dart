// Data tambahan chat umum (CH8c) disusun dari repositori mode sample.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/config/app_config.dart';
import 'package:zystock/data/models/watchlist_item.dart';
import 'package:zystock/data/repositories/providers.dart';
import 'package:zystock/data/repositories/watchlist_repository_contoh.dart';
import 'package:zystock/features/chat/tambahan_chat.dart';

import '../shell/fake_harga.dart';

class _TanpaKolom extends WatchlistRepositoryContoh {
  @override
  Future<List<WatchlistItem>> baca({bool hanyaAktif = true}) async => [
    for (final w in await super.baca(hanyaAktif: hanyaAktif))
      WatchlistItem(id: w.id, ticker: w.ticker, isActive: w.isActive),
  ];
}

Future<List<TambahanChat>> _susun(
  String tanya, {
  String kode = 'BBCA',
  WatchlistRepositoryContoh? watchlist,
}) {
  final wadah = ProviderContainer(
    overrides: [
      appConfigProvider.overrideWithValue(
        const AppConfig(
          supabaseUrl: '',
          supabasePublishableKey: '',
          modeMentah: 'sample',
        ),
      ),
      hargaRepositoryProvider.overrideWithValue(const HargaTiruan()),
      if (watchlist != null)
        watchlistRepositoryProvider.overrideWithValue(watchlist),
    ],
  );
  addTearDown(wadah.dispose);
  return wadah.read(penyusunTambahanChatProvider)(tanya, kode);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'saham yang disebut: datanya lengkap dengan angka untuk dicek',
    () async {
      final hasil = await _susun('bandingkan sama mmix');
      expect([for (final t in hasil) t.nama], ['MMIX']);
      expect(hasil.single.teks, contains('# Data saham MMIX'));
      expect(hasil.single.angka['tutup'], isNotEmpty);
    },
  );

  const tanyaWatchlist = 'saham apa di watchlist yang menarik?';

  test('pertanyaan watchlist: hanya saham berbintang', () async {
    final repo = WatchlistRepositoryContoh();
    await repo.ubahPilihan('BBCA', nilai: true);
    final hasil = await _susun(tanyaWatchlist, watchlist: repo);
    expect([for (final t in hasil) t.nama], ['Watchlist']);
    expect(hasil.single.teks, contains('# Ringkasan watchlist (1 saham)'));
    expect(hasil.single.teks, contains('\nBBCA | '));
    expect(hasil.single.teks, isNot(contains('\nMMIX | ')));
  });

  test('belum ada bintang: ringkasan kosong, bukan semua saham', () async {
    final hasil = await _susun(tanyaWatchlist);
    expect(hasil.single.teks, contains('# Ringkasan watchlist (0 saham)'));
  });

  test('kolom pilihan belum ada: semua saham aktif', () async {
    final hasil = await _susun(tanyaWatchlist, watchlist: _TanpaKolom());
    expect(hasil.single.teks, contains('\nBBCA | '));
    expect(hasil.single.teks, contains('\nMMIX | '));
  });

  test('pertanyaan valuasi: fundamental saham yang dibuka', () async {
    final hasil = await _susun('PER-nya berapa?');
    expect([for (final t in hasil) t.nama], ['Fundamental BBCA']);
    expect(hasil.single.teks, contains('# Fundamental BBCA'));
  });

  test('di chat IHSG tidak ada fundamental indeks', () async {
    expect(await _susun('PER berapa?', kode: '^JKSE'), isEmpty);
  });

  test('pertanyaan biasa tidak menambah apa pun', () async {
    expect(await _susun('support satunya di mana?'), isEmpty);
  });
}
