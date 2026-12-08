/// Pilihan tampilan broker di HP. Datanya memakai provider Detail desktop.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/broker/mode_broker.dart';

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
