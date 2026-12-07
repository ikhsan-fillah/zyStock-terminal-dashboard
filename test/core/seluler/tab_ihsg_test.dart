import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/broker/kategori_broker.dart';
import 'package:zystock/core/seluler/tab_ihsg.dart';

void main() {
  test('status bursa menurut jam WIB', () {
    // Jumat 4 Des 2026.
    expect(teksStatusBursa(DateTime.utc(2026, 12, 4, 1)), 'Pasar belum buka');
    expect(teksStatusBursa(DateTime.utc(2026, 12, 4, 2)), 'Pasar sedang buka');
    expect(teksStatusBursa(DateTime.utc(2026, 12, 4, 9)), 'Pasar sudah tutup');
    // Sabtu.
    expect(teksStatusBursa(DateTime.utc(2026, 12, 5, 4)), 'Bursa libur');
  });

  test('kata MACD mengikuti arah histogram', () {
    expect(kataMacd(2, 1), 'Menguat');
    expect(kataMacd(-2, -1), 'Melemah');
    expect(kataMacd(0, 0), 'Tetap');
    expect(kataMacd(null, 1), '-');
    expect(kataMacd(1, null), '-');
  });

  test('tag kategori: "-" bila tidak ada data atau hari belum cukup', () {
    final akum = KategoriKelompok.dariString('AA ');
    final campur = KategoriKelompok.dariString('AD ');
    final hanyaTigaBulan = KategoriKelompok.dariString('  A');
    expect(teksKategoriKartu('BIG', akum, true), 'BIG akum');
    expect(teksKategoriKartu('BIG', akum, false), 'BIG -');
    expect(teksKategoriKartu('BIG', campur, true), 'BIG campur');
    expect(teksKategoriKartu('BIG', hanyaTigaBulan, true), 'BIG -');
    expect(teksKategoriKartu('RITEL', null, true), 'RITEL -');
  });

  test('angka ringkas HP: null "-", nol "0", akhiran rb, jt, M, T', () {
    expect(teksRingkasHp(null), '-');
    expect(teksRingkasHp(0), '0');
    expect(teksRingkasHp(999), '999');
    expect(teksRingkasHp(1200), '1,2 rb');
    expect(teksRingkasHp(3400000), '3,4 jt');
    expect(teksRingkasHp(5600000000), '5,6 M');
    expect(teksRingkasHp(1500000000000), '1,5 T');
    expect(teksRingkasHp(2000), '2 rb');
    expect(teksRingkasHp(999960), '1 jt');
    expect(teksRingkasHp(-1200), '−1,2 rb');
  });

  test('riwayat panjang hanya diminta untuk rentang Maks', () {
    for (final r in RentangIhsg.values) {
      expect(
        r.jumlahDimuat,
        r == RentangIhsg.maks ? jumlahBarIhsgMaks : jumlahBarIhsg,
      );
      expect(r.jumlahBar, lessThanOrEqualTo(r.jumlahDimuat));
    }
  });
}
