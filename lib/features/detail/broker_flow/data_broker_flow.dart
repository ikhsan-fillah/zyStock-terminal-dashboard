import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/broker/flow/seri_flow.dart';
import '../../../core/config/fitur.dart';
import '../../../data/repositories/providers.dart';

/// Hari bursa terbanyak yang dimuat (rentang 15H).
const int hariFlowTermuat = 15;

/// Net harian per broker satu saham, atau null bila belum ada data. Tanpa
/// pengulangan otomatis: galat ditampilkan di panel.
final seriFlowProvider = FutureProvider.family<List<HariFlow>?, String>(
  (ref, kode) => ref
      .watch(brokerRepositoryProvider)
      .seriFlow(kode, jumlahHari: hariFlowTermuat),
  retry: (_, _) => null,
);

/// Apakah Broker flow menyala ([brokerFlowDinyalakan]).
final brokerFlowAktifProvider = Provider<bool>((_) => brokerFlowDinyalakan);
