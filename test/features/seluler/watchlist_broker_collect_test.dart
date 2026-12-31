import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/status/freshness_status.dart';
import 'package:zystock/data/models/watchlist_item.dart';
import 'package:zystock/data/repositories/providers.dart';
import 'package:zystock/features/utama/data_utama.dart';
import 'package:zystock/features/seluler/data_tab_ihsg.dart';
import 'package:zystock/features/seluler/halaman_tab.dart';
import 'package:zystock/features/seluler/panel_watchlist_ihsg.dart';

import 'pasang_seluler.dart';

void main() {
  Future<List<String>?> saya(List<WatchlistItem> isi) async {
    final wadah = ProviderContainer(
      overrides: [watchlistProvider.overrideWith((ref) async => isi)],
    );
    addTearDown(wadah.dispose);
    await wadah.read(watchlistProvider.future);
    return wadah.read(kodeWatchlistSayaProvider).value;
  }

  WatchlistItem butir(
    String kode, {
    bool aktif = true,
    bool? broker,
    bool? pilihan,
  }) => WatchlistItem(
    id: kode,
    ticker: kode,
    isActive: aktif,
    brokerCollect: broker,
    pilihan: pilihan,
  );

  test('WL15. Watchlist saya = saham aktif berbintang, bukan Broker', () async {
    expect(
      await saya([
        butir('AAAA', broker: true, pilihan: false),
        butir('BBCA', pilihan: true),
        butir('BMRI', broker: true, pilihan: true),
        butir('CUAN', aktif: false, pilihan: true),
        butir('^JKSE', pilihan: true),
        butir('TLKM'),
      ]),
      ['BBCA', 'BMRI'],
    );
  });

  test('WL15. kolom ada tetapi belum ada bintang: kosong', () async {
    expect(await saya([butir('AAAA', broker: true, pilihan: false)]), isEmpty);
  });

  test('WL15. cache lama tanpa kolom pilihan: memakai daftar Broker', () async {
    expect(
      await saya([butir('AAAA', broker: true), butir('BBCA', broker: false)]),
      ['AAAA'],
    );
  });

  test('tanpa kolom pilihan: hanya saham broker collect', () async {
    final wadah = ProviderContainer(
      overrides: [
        watchlistProvider.overrideWith(
          (ref) async => const [
            WatchlistItem(
              id: '1',
              ticker: 'BBCA',
              isActive: true,
              brokerCollect: true,
            ),
            WatchlistItem(
              id: '2',
              ticker: 'TLKM',
              isActive: true,
              brokerCollect: false,
            ),
            WatchlistItem(id: '3', ticker: 'ASII', isActive: true),
            WatchlistItem(
              id: '4',
              ticker: 'BMRI',
              isActive: false,
              brokerCollect: true,
            ),
          ],
        ),
      ],
    );
    addTearDown(wadah.dispose);
    await wadah.read(watchlistProvider.future);
    expect(wadah.read(kodeWatchlistSayaProvider).value, ['BBCA']);
    expect(wadah.read(kodeWatchlistProvider).value, ['BBCA', 'TLKM', 'ASII']);
  });

  test('urutan kode mengikuti repositori', () async {
    final wadah = ProviderContainer(
      overrides: [
        watchlistProvider.overrideWith(
          (ref) async => const [
            WatchlistItem(
              id: '1',
              ticker: 'BBCA',
              isActive: true,
              brokerCollect: true,
            ),
            WatchlistItem(
              id: '2',
              ticker: 'CUAN',
              isActive: true,
              brokerCollect: true,
            ),
            WatchlistItem(
              id: '3',
              ticker: 'DOOH',
              isActive: true,
              brokerCollect: true,
            ),
          ],
        ),
      ],
    );
    addTearDown(wadah.dispose);
    await wadah.read(watchlistProvider.future);
    expect(wadah.read(kodeWatchlistSayaProvider).value, [
      'BBCA',
      'CUAN',
      'DOOH',
    ]);
  });

  Future<void> pasang(WidgetTester tester, List<String> kode) async {
    tester.view.physicalSize = const Size(360, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appConfigProvider.overrideWithValue(konfigContoh),
          daftarWatchlist, // MD1
          kodeWatchlistSayaProvider.overrideWithValue(AsyncData(kode)),
          kartuSahamProvider.overrideWith(
            (ref, k) => KartuSaham(kode: k, status: FreshnessStatus.segar),
          ),
        ],
        child: const MaterialApp(
          home: Scaffold(
            body: HalamanTab(judul: 'Uji', bagian: [BagianWatchlist()]),
          ),
        ),
      ),
    );
    await tester.pump();
  }

  // MD1: keterangan daftar pindah ke atas; sel ganjil hanya menyebut laptop.
  const keterangan = 'Isi daftar diubah dari laptop.';

  testWidgets('jumlah ganjil: label N dan keterangan di sel terakhir', (
    tester,
  ) async {
    await pasang(tester, ['BBCA', 'CUAN', 'DOOH']);
    expect(find.text('Watchlist 3'), findsOneWidget);
    expect(find.textContaining(keterangan), findsOneWidget);
  });

  testWidgets('jumlah genap: tanpa keterangan', (tester) async {
    await pasang(tester, ['BBCA', 'CUAN']);
    expect(find.text('Watchlist 2'), findsOneWidget);
    expect(find.textContaining(keterangan), findsNothing);
  });

  testWidgets('kosong: teks penjelas, bukan bagian hilang', (tester) async {
    await pasang(tester, const []);
    expect(find.text('Daftar saham'), findsOneWidget);
    expect(find.text('Watchlist masih kosong'), findsOneWidget);
  });
}
