import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/chat/letak_chat.dart';

/// Lapisan 1440 × 900 dengan bar status 26, seperti artboard 8.
KotakChat _tombol(
  LetakChat letak, {
  double lebar = 1440,
  double tinggi = 900,
}) => kotakTombolChat(
  lebarLayar: lebar,
  tinggiLayar: tinggi,
  alas: 26,
  letak: letak,
);

KotakChat _kotak(LetakChat letak, {double lebar = 1440, double tinggi = 900}) =>
    kotakIsiChat(
      lebarLayar: lebar,
      tinggiLayar: tinggi,
      alas: 26,
      letak: letak,
    );

void main() {
  test('tombol bawaan: 56 px, 16 dari kanan dan dari bar status', () {
    final t = _tombol(const LetakChat());
    expect((t.lebar, t.tinggi), (56, 56));
    expect(t.kiri, 1440 - 16 - 56);
    expect(t.bawah, 26 + 16);
  });

  test('tombol di sisi kiri', () {
    expect(_tombol(const LetakChat(kiri: true)).kiri, 16);
  });

  test('tombol yang tersimpan terlalu tinggi ditarik ke dalam layar', () {
    final t = _tombol(const LetakChat(naik: 5000));
    expect(t.bawah + t.tinggi, 900 - 16);
  });

  test('kotak normal 380 × 560 dan diperbesar 640 × 720', () {
    final biasa = _kotak(const LetakChat());
    expect((biasa.lebar, biasa.tinggi), (380, 560));
    expect(biasa.kiri, 1440 - 16 - 380);
    final besar = _kotak(const LetakChat(besar: true));
    expect((besar.lebar, besar.tinggi), (640, 720));
  });

  test('kotak di sisi kiri menempel kiri', () {
    expect(_kotak(const LetakChat(kiri: true)).kiri, 16);
  });

  test('jendela sempit atau pendek: kotak dikecilkan, tidak keluar layar', () {
    final k = _kotak(const LetakChat(besar: true), lebar: 500, tinggi: 480);
    expect(k.lebar, 500 - 32);
    expect(k.tinggi, 480 - 26 - 32);
    expect(k.kiri, 16);
    expect(k.bawah, 26 + 16);
    expect(k.bawah + k.tinggi, 480 - 16);
  });

  test('tombol yang dinaikkan: kotaknya turun seperlunya supaya muat', () {
    final k = _kotak(const LetakChat(naik: 700));
    expect(k.bawah, 900 - 16 - 560);
    final rendah = _kotak(const LetakChat(naik: 100));
    expect(rendah.bawah, 26 + 16 + 100, reason: 'sudut bawah tetap diam');
  });

  test('dilepas: menempel ke sisi terdekat dan ketinggiannya dijaga', () {
    LetakChat lepas(double kiri, double bawah) => letakDilepas(
      kiri: kiri,
      bawah: bawah,
      lebarLayar: 1440,
      tinggiLayar: 900,
      alas: 26,
      sebelumnya: const LetakChat(besar: true),
    );
    final a = lepas(600, 142);
    expect(a.kiri, isTrue);
    expect(a.naik, 100);
    expect(a.besar, isTrue, reason: 'ukuran terakhir tidak berubah');
    expect(lepas(800, 142).kiri, isFalse);
    expect(lepas(800, -50).naik, 0);
    expect(lepas(800, 9999).naik, 900 - 16 - 56 - 42);
  });

  test('layar terlalu kecil tidak menghasilkan ukuran negatif', () {
    final k = _kotak(const LetakChat(), lebar: 20, tinggi: 20);
    expect(k.lebar, greaterThanOrEqualTo(0));
    expect(k.tinggi, greaterThanOrEqualTo(0));
  });
}
