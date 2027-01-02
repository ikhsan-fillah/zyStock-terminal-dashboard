import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Sumber jam. Uji menimpanya untuk memajukan waktu.
final sumberJamProvider = Provider<DateTime Function()>((_) => DateTime.now);

/// Jam sekarang (instan). Tidak berdetak: nilainya diganti saat harinya
/// berganti (desktop: `penjagaJamProvider`; HP: saat app dilanjutkan). Uji
/// menimpanya agar "hari bursa yang seharusnya" tidak bergantung jam komputer.
final waktuSekarangProvider = Provider<DateTime>(
  (ref) => ref.watch(sumberJamProvider)(),
);
