/// Broker flow di HP. Seri, pilihan, dan kumulatifnya memakai fungsi
/// `core/broker/flow` yang sama dengan desktop, jadi angkanya sama.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../bersama/saham_terpilih.dart';
import '../../core/broker/flow/pilihan_flow.dart';
import '../../core/broker/flow/seri_flow.dart';
import '../../core/broker/flow/status_flow.dart';
import '../../core/status/freshness_status.dart';
import '../../data/models/price_bar.dart';
import '../../data/repositories/providers.dart';
import '../detail/broker/data_broker.dart';
import '../detail/broker_flow/data_broker_flow.dart';
import '../utama/data_utama.dart';

/// Rentang dan garis pilihan pengguna. [pilihan] null berarti bawaan.
typedef TampilanFlow = ({int hari, PilihanFlow? pilihan});

/// Disimpan di luar widget karena kartu di daftar panjang dibuang saat keluar
/// layar. Kembali ke bawaan saat saham diganti, sama dengan desktop.
class TampilanFlowNotifier extends Notifier<TampilanFlow> {
  @override
  TampilanFlow build() {
    ref.watch(sahamTerpilihProvider);
    return (hari: hariFlowTermuat, pilihan: null);
  }

  /// Mengganti rentang; pilihan garis kembali ke bawaan.
  void rentang(int hari) {
    if (hari != state.hari) state = (hari: hari, pilihan: null);
  }

  /// Menyimpan garis pilihan.
  void pilih(PilihanFlow pilihan) =>
      state = (hari: state.hari, pilihan: pilihan);
}

/// Tampilan Broker flow saham terpilih.
final tampilanFlowProvider =
    NotifierProvider<TampilanFlowNotifier, TampilanFlow>(
      TampilanFlowNotifier.new,
    );

/// Nama sekuritas per kode. Gagal dibaca: kosong, jadi hanya kode yang tampil.
final namaBrokerProvider = FutureProvider<Map<String, String>>((ref) async {
  try {
    return await ref.watch(brokerMasterRepositoryProvider).namaSekuritas();
  } on Object {
    return const {};
  }
}, retry: (_, _) => null);

/// Isi Broker flow satu saham dan rentang. [seri] null berarti belum ada data.
typedef FlowHp = ({
  SeriBrokerFlow? seri,
  List<PriceBar> bar,
  FreshnessStatus status,
});

/// Broker flow satu saham untuk [hari] hari bursa.
final flowHpProvider =
    Provider.family<AsyncValue<FlowHp>, ({String kode, int hari})>((ref, k) {
      final data = ref.watch(seriFlowProvider(k.kode));
      final bar = ref.watch(barUtamaProvider(k.kode));
      final grup = ref.watch(kelompokBrokerProvider);
      if (data.hasError && !data.isLoading) {
        return AsyncValue.error(data.error!, data.stackTrace!);
      }
      // Harga gagal dibaca: garis broker tetap digambar tanpa harga.
      if (!data.hasValue || (!bar.hasValue && !bar.hasError)) {
        return const AsyncValue.loading();
      }
      if (!grup.hasValue) return const AsyncValue.loading();
      final isi = data.value;
      final harga = bar.value ?? const <PriceBar>[];
      final seri = isi == null
          ? null
          : susunSeriFlow(
              tanggalHarga: harga.map((b) => b.tradeDate),
              data: isi,
              grup: grup.value!,
              jumlah: k.hari,
            );
      return AsyncValue.data((
        seri: seri,
        bar: harga,
        status: seri == null ? FreshnessStatus.kosong : statusFlow(seri),
      ));
    });
