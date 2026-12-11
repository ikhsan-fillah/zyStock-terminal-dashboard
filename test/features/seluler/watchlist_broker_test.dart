import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/data/models/watchlist_item.dart';
import 'package:zystock/features/seluler/data_tab_ihsg.dart';
import 'package:zystock/features/utama/data_utama.dart';

void main() {
  test('kartu Watchlist saya hanya memuat saham aktif dan ber-B', () async {
    final c = ProviderContainer(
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
              ticker: 'GOTO',
              isActive: true,
              brokerCollect: false,
            ),
            WatchlistItem(id: '3', ticker: 'CUAN', isActive: true),
            WatchlistItem(
              id: '4',
              ticker: 'MMIX',
              isActive: false,
              brokerCollect: true,
            ),
            WatchlistItem(
              id: '5',
              ticker: 'CBRE',
              isActive: true,
              brokerCollect: true,
            ),
          ],
        ),
      ],
    );
    addTearDown(c.dispose);
    await c.read(watchlistProvider.future);

    expect(c.read(kodeWatchlistBrokerProvider).value, ['BBCA', 'CBRE']);
    // Pencarian tetap memakai daftar semua watchlist aktif.
    expect(c.read(kodeWatchlistProvider).value, [
      'BBCA',
      'GOTO',
      'CUAN',
      'CBRE',
    ]);
  });
}
