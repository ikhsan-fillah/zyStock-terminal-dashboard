/// Model chat yang dipilih pengguna; berlaku untuk pertanyaan berikutnya.
/// USULAN: pilihannya diingat sesudah app ditutup.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/chat/konstanta_chat.dart';

/// Model saat app dibuka; `main` menimpanya dengan yang tersimpan.
final modelChatAwalProvider = Provider<ModelClaudeChat>(
  (_) => ModelClaudeChat.sonnet,
);

/// Penyimpan pilihan; `main` menimpanya.
final simpanModelChatProvider = Provider<void Function(ModelClaudeChat)>(
  (_) => (_) {},
);

/// Pilihan yang berlaku.
final modelChatProvider = NotifierProvider<ModelChatNotifier, ModelClaudeChat>(
  ModelChatNotifier.new,
);

/// Notifier pilihan model.
class ModelChatNotifier extends Notifier<ModelClaudeChat> {
  @override
  ModelClaudeChat build() => ref.watch(modelChatAwalProvider);

  /// Memakai dan menyimpan [model].
  void pilih(ModelClaudeChat model) {
    if (model == state) return;
    state = model;
    ref.read(simpanModelChatProvider)(model);
  }
}
