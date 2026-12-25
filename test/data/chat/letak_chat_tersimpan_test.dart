import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zystock/core/chat/letak_chat.dart';
import 'package:zystock/data/chat/letak_chat_tersimpan.dart';

void main() {
  test('CH17: posisi dan ukuran terakhir disimpan lalu dibaca lagi', () async {
    SharedPreferences.setMockInitialValues({});
    final p = await SharedPreferences.getInstance();
    expect(bacaLetakChat(p), const LetakChat());
    const letak = LetakChat(kiri: true, naik: 120.5, besar: true);
    simpanLetakChat(p, letak);
    expect(bacaLetakChat(p), letak);
  });

  test('penyimpanan tidak tersedia: pakai bawaan, tidak melempar', () {
    expect(bacaLetakChat(null), const LetakChat());
    simpanLetakChat(null, const LetakChat(besar: true));
  });
}
