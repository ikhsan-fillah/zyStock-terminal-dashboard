import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/chat/konstanta_chat.dart';
import 'package:zystock/core/chat/penjalan_chat.dart';

void main() {
  test('permintaan memakai batas waktu 3 menit (CH4) dan argumen CH1', () {
    const p = PermintaanChat(
      teks: 'Pertanyaan:\nTunggu?',
      teksSistem: 'sistem',
      idSesi: 'abc',
      lanjutkan: true,
    );
    expect(p.batasWaktu, const Duration(minutes: 3));
    expect(p.gambarPng, isNull);
    expect(
      p.argumen(r'C:\s.txt'),
      argumenClaudeChat(
        berkasSistem: r'C:\s.txt',
        idSesi: 'abc',
        lanjutkan: true,
      ),
    );
  });
}
