import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/chat/konstanta_chat.dart';

const _dasar = [
  '-p',
  '--model',
  'sonnet',
  '--effort',
  'medium',
  '--input-format',
  'stream-json',
  '--output-format',
  'stream-json',
  '--verbose',
  '--include-partial-messages',
  '--system-prompt-file',
  r'C:\x\sistem.txt',
  '--permission-prompts',
  'none',
  '--strict-mcp-config',
  '--disallowedTools',
  'mcp__*',
  '--tools',
  '',
  '--safe-mode',
];

void main() {
  test('pesan pertama: argumen persis CH1 lalu --session-id', () {
    expect(
      argumenClaudeChat(
        berkasSistem: r'C:\x\sistem.txt',
        idSesi: 'abc',
        lanjutkan: false,
      ),
      [..._dasar, '--session-id', 'abc'],
    );
  });

  test('lanjutan: --resume menggantikan --session-id', () {
    expect(
      argumenClaudeChat(
        berkasSistem: r'C:\x\sistem.txt',
        idSesi: 'abc',
        lanjutkan: true,
      ),
      [..._dasar, '--resume', 'abc'],
    );
  });

  test('folder chat berbeda dari folder analisa B (CH3)', () {
    expect(folderKerjaChat, r'zystock\chat\kerja');
    expect(folderRiwayatChat, r'zystock\chat\riwayat');
    expect(folderGambarChat, r'zystock\chat\gambar');
  });

  test('lib/core/chat tidak mengimpor dart:io, Flutter, atau Riverpod', () {
    final terlarang = RegExp(
      r'''import\s+['"](dart:io|dart:ui|package:flutter|package:flutter_riverpod|package:riverpod|package:supabase)''',
    );
    final berkas = Directory('lib/core/chat')
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.dart'))
        .toList();
    expect(berkas, isNotEmpty);
    for (final f in berkas) {
      expect(terlarang.hasMatch(f.readAsStringSync()), isFalse, reason: f.path);
    }
  });

  test('model mengikuti pilihan; bawaannya Sonnet', () {
    List<String> argumen(ModelClaudeChat? model) => model == null
        ? argumenClaudeChat(
            berkasSistem: 's.txt',
            idSesi: 'abc',
            lanjutkan: false,
          )
        : argumenClaudeChat(
            berkasSistem: 's.txt',
            idSesi: 'abc',
            lanjutkan: false,
            model: model,
          );
    String dipakai(List<String> a) => a[a.indexOf('--model') + 1];
    expect(dipakai(argumen(null)), 'sonnet');
    expect(dipakai(argumen(ModelClaudeChat.haiku)), 'haiku');
  });
}
