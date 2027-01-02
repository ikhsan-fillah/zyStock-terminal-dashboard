/// Pilihan tampilan broker di HP. Datanya memakai provider Detail desktop.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/broker/keadaan_broker.dart';
import '../../core/broker/mode_broker.dart';
import '../../core/idx/kode_saham.dart';
import '../detail/broker/data_broker.dart';
import '../detail/broker/rentang_broker.dart';
import '../utama/data_utama.dart' show barUtamaProvider;
import '../../core/seluler/broker_hp.dart';
import '../../bersama/saham_terpilih.dart';

/// Semua broker atau Asing.
class ModeBrokerHpNotifier extends Notifier<ModeBroker> {
  @override
  ModeBroker build() => ModeBroker.semua;

  /// Mengganti mode.
  void pilih(ModeBroker mode) => state = mode;
}

/// Mode Broker summary yang aktif.
final modeBrokerHpProvider = NotifierProvider<ModeBrokerHpNotifier, ModeBroker>(
  ModeBrokerHpNotifier.new,
);

/// HB2. Rentang panel Big player vs ritel, terpisah dari Broker summary.
/// Bawaan 1M (USULAN), bertahan selama app terbuka.
class RentangBigHpNotifier extends Notifier<RentangBroker> {
  @override
  RentangBroker build() => RentangBroker.m1;

  /// Mengganti rentang.
  void pilih(RentangBroker r) => state = r;
}

/// Rentang Big player vs ritel yang aktif.
final rentangBigHpProvider =
    NotifierProvider<RentangBigHpNotifier, RentangBroker>(
      RentangBigHpNotifier.new,
    );

/// HB5. Rentang Net per hari, bertahan selama app terbuka.
class RentangNetHpNotifier extends Notifier<int> {
  @override
  int build() => hariNetHpBawaan;

  /// Mengganti rentang.
  void pilih(int hari) => state = hari;
}

/// Jumlah hari Net per hari.
final rentangNetHpProvider = NotifierProvider<RentangNetHpNotifier, int>(
  RentangNetHpNotifier.new,
);

/// HB6. Hari terpilih keempat grafik; null = hari terakhir. Kembali null saat
/// saham atau rentang berganti.
class SorotNetHpNotifier extends Notifier<DateTime?> {
  @override
  DateTime? build() {
    ref.watch(sahamTerpilihProvider);
    ref.watch(rentangNetHpProvider);
    return null;
  }

  /// Memilih hari.
  void pilih(DateTime tanggal) => state = tanggal;
}

/// Hari terpilih Net per hari.
final sorotNetHpProvider = NotifierProvider<SorotNetHpNotifier, DateTime?>(
  SorotNetHpNotifier.new,
);

/// Saham dan rentang Broker summary.
typedef KunciInfoRentang = ({String kode, RentangBroker rentang});

/// Keadaan broker untuk rentang terpilih (K18). Latest sama persis dengan
/// desktop; rentang lain dinilai dengan aturan yang sama dari batch rentang
/// itu, jadi status panel tidak meminjam status Latest.
final infoBrokerRentangHpProvider =
    Provider.family<AsyncValue<InfoBroker>, KunciInfoRentang>((ref, k) {
      if (k.rentang == RentangBroker.latest) {
        return ref.watch(infoBrokerProvider(k.kode));
      }
      final indeks = isIndeks(k.kode);
      final collect = ref.watch(brokerCollectProvider(k.kode));
      final bar = ref.watch(barUtamaProvider(k.kode)).value;
      final batch = ref.watch(
        brokerRingkasanRentangProvider((
          kode: k.kode,
          rentang: k.rentang.label,
          investor: 'all',
        )),
      );
      return batch.whenData((data) {
        final tertinggal = (data == null || bar == null)
            ? 0
            : hariBursaTertinggal(data.tanggal, bar.map((b) => b.tradeDate));
        final keadaan = tentukanKeadaanBroker(
          adaData: data != null,
          brokerCollect: collect,
          indeks: indeks,
          brokerTerbaca: data?.kualitas.brokerTerbaca,
          brokerTotal: data?.kualitas.brokerTotal,
          hariTertinggal: tertinggal,
        );
        return InfoBroker(
          keadaan: keadaan,
          data: keadaan == KeadaanBroker.bukanWatchlist ? null : data,
          hariTertinggal: tertinggal,
          brokerCollect: collect,
          indeks: indeks,
        );
      });
    });
