/// Pilihan model chat di SharedPreferences. Bukan rahasia. Instance null
/// (gagal dibuka di `main`) berarti tidak disimpan.
library;

import 'package:shared_preferences/shared_preferences.dart';

import '../../core/chat/konstanta_chat.dart';

const String _kunci = 'chat_model';

/// Model tersimpan, atau bawaan.
ModelClaudeChat bacaModelChat(SharedPreferences? p) {
  final nilai = p?.getString(_kunci);
  return ModelClaudeChat.values.firstWhere(
    (m) => m.argumen == nilai,
    orElse: () => ModelClaudeChat.sonnet,
  );
}

/// Menyimpan [model].
void simpanModelChat(SharedPreferences? p, ModelClaudeChat model) {
  p?.setString(_kunci, model.argumen);
}
