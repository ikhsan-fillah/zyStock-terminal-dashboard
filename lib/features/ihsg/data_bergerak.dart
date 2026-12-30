/// Data halaman Saham bergerak (LS9 sampai LS12).
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/pemindai/saham_bergerak.dart';

/// LS9. Batas terakhir yang tersimpan; diisi `main`.
final batasGerakAwalProvider = Provider<int>((_) => batasGerakBawaan);

/// Menyimpan batas; diisi `main`.
final simpanBatasGerakProvider = Provider<void Function(int)>((_) => (_) {});

/// Batas yang dipilih di halaman.
class BatasGerakNotifier extends Notifier<int> {
  @override
  int build() {
    final awal = ref.watch(batasGerakAwalProvider);
    return pilihanBatasGerak.contains(awal) ? awal : batasGerakBawaan;
  }

  /// Memilih dan menyimpan [batas].
  void pilih(int batas) {
    state = batas;
    ref.read(simpanBatasGerakProvider)(batas);
  }
}

/// Batas gerak yang dipakai.
final batasGerakProvider = NotifierProvider<BatasGerakNotifier, int>(
  BatasGerakNotifier.new,
);
