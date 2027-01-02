/// Provider tab BUY SELL (CM1, CM5). Hanya membaca.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/catatan_maju.dart';
import '../../data/repositories/catatan_maju_repository.dart';
import '../../data/repositories/providers.dart';

final calonHarianProvider = FutureProvider<List<CalonHarian>>(
  (ref) => ref.watch(catatanMajuRepositoryProvider).calon(),
  retry: (_, _) => null,
);

final titikSiangProvider = FutureProvider<List<TitikSiang>?>(
  (ref) => ref.watch(catatanMajuRepositoryProvider).titik(),
  retry: (_, _) => null,
);

final malamCatatanProvider = FutureProvider<MalamCatatan?>(
  (ref) => ref.watch(catatanMajuRepositoryProvider).malam(),
  retry: (_, _) => null,
);

final terkuatCatatanProvider = FutureProvider<List<CatatanMaju>>(
  (ref) => ref.watch(catatanMajuRepositoryProvider).terkuat(),
  retry: (_, _) => null,
);

final ringkasCatatanProvider = FutureProvider<List<RingkasCatatan>>(
  (ref) => ref.watch(catatanMajuRepositoryProvider).ringkas(),
  retry: (_, _) => null,
);

final ketepatanCatatanProvider = FutureProvider<List<KetepatanCatatan>>(
  (ref) => ref.watch(catatanMajuRepositoryProvider).ketepatan(),
  retry: (_, _) => null,
);

final hitungCatatanProvider =
    FutureProvider.family<HitungCatatan, SaringanCatatan>(
      (ref, s) => ref.watch(catatanMajuRepositoryProvider).hitung(s),
      retry: (_, _) => null,
    );

/// CM26. Satu halaman tabel.
final halamanCatatanProvider =
    FutureProvider.family<List<CatatanMaju>, (SaringanCatatan, int)>(
      (ref, k) => ref
          .watch(catatanMajuRepositoryProvider)
          .catatan(k.$1, dari: k.$2 * barisPerHalamanCatatan),
      retry: (_, _) => null,
    );

/// Nilai yang diingat selama app berjalan (saringan dan pilihan sub tab).
class Ingatan<T> extends Notifier<T> {
  Ingatan(this._awal);

  final T _awal;

  @override
  T build() => _awal;

  void pilih(T v) => state = v;
}

NotifierProvider<Ingatan<T>, T> _ingat<T>(T awal) =>
    NotifierProvider<Ingatan<T>, T>(() => Ingatan<T>(awal));

enum SubTabBuySell { calon, catatan }

final subTabBuySellProvider = _ingat(SubTabBuySell.calon);
final lingkupCalonProvider = _ingat(LingkupDaftar.watchlist);
final saringanCatatanProvider = _ingat<SaringanCatatan>((
  lingkup: LingkupDaftar.watchlist,
  jenis: null,
  sisi: null,
  status: StatusSaring.semua,
));
