import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/data/models/watchlist_item.dart';
import 'package:zystock/features/utama/data_utama.dart';
import 'package:zystock/features/seluler/data_tab_ihsg.dart';

void main() {
  test('watchlist di tab IHSG hanya saham broker collect', () async {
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
    expect(wadah.read(kodeWatchlistBrokerProvider).value, ['BBCA']);
    expect(wadah.read(kodeWatchlistProvider).value, ['BBCA', 'TLKM', 'ASII']);
  });
}
