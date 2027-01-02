import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zystock/core/chat/konstanta_chat.dart';
import 'package:zystock/data/chat/model_chat_tersimpan.dart';

void main() {
  test('pilihan model disimpan; nilai asing jadi bawaan', () async {
    SharedPreferences.setMockInitialValues({});
    final p = await SharedPreferences.getInstance();
    expect(bacaModelChat(p), ModelClaudeChat.sonnet);
    simpanModelChat(p, ModelClaudeChat.haiku);
    expect(bacaModelChat(p), ModelClaudeChat.haiku);
    await p.setString('chat_model', 'entah');
    expect(bacaModelChat(p), ModelClaudeChat.sonnet);
  });

  test('penyimpanan tidak tersedia: pakai bawaan, tidak melempar', () {
    expect(bacaModelChat(null), ModelClaudeChat.sonnet);
    simpanModelChat(null, ModelClaudeChat.haiku);
  });
}
