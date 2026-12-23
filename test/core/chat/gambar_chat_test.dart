import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/chat/gambar_chat.dart';

void main() {
  const png = [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0];
  const jpg = [0xFF, 0xD8, 0xFF, 0xE0, 0];
  const bmp = [0x42, 0x4D, 0x36, 0, 0];

  test('CH12: hanya PNG atau JPG yang diterima dari berkas', () {
    expect(berkasGambarDidukung(png), isTrue);
    expect(berkasGambarDidukung(jpg), isTrue);
    expect(berkasGambarDidukung(bmp), isFalse);
    expect(berkasGambarDidukung('halo'.codeUnits), isFalse);
    expect(berkasGambarDidukung(const []), isFalse);
  });

  test('CH12: sisi terpanjang diperkecil ke 1.568, yang kecil dibiarkan', () {
    expect(ukuranGambarDiperkecil(3136, 2000), (lebar: 1568, tinggi: 1000));
    expect(ukuranGambarDiperkecil(1000, 4000), (lebar: 392, tinggi: 1568));
    expect(ukuranGambarDiperkecil(800, 600), (lebar: 800, tinggi: 600));
    // Sisi pendek tidak pernah jadi 0.
    expect(ukuranGambarDiperkecil(100000, 10), (lebar: 1568, tinggi: 1));
  });
}
