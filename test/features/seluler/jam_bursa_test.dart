// M11: waktu periksa (MN2), ketepatan (MX5), saklar, dan muatan notifikasi.
import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/seluler/ketepatan_notifikasi.dart';
import 'package:zystock/data/seluler/pemeriksa_bursa.dart';
import 'package:zystock/data/seluler/pengirim_notifikasi.dart';

DateTime wib(int hari, int jam, int menit) =>
    DateTime.utc(2026, 12, hari, jam - 7, menit);

CatatanTepat catatan(int telat, {int hari = 29}) => (
  diolah: wib(hari, 10, 0),
  tampil: wib(hari, 10, 0).add(Duration(minutes: telat)),
);

void main() {
  test('MN2: hanya hari bursa 09.10 sampai 16.50 WIB', () {
    expect(waktuPeriksaBursa(wib(29, 9, 9)), isFalse);
    expect(waktuPeriksaBursa(wib(29, 9, 10)), isTrue);
    expect(waktuPeriksaBursa(wib(29, 16, 50)), isTrue);
    expect(waktuPeriksaBursa(wib(29, 16, 51)), isFalse);
    // Sabtu, libur Natal, dan tahun tanpa kalender.
    expect(waktuPeriksaBursa(wib(26, 10, 0)), isFalse);
    expect(waktuPeriksaBursa(wib(25, 10, 0)), isFalse);
    expect(waktuPeriksaBursa(DateTime.utc(2030, 1, 8, 3)), isFalse);
  });

  test('MX5: median dan terlama; selisih negatif dan lama dibuang', () {
    final kini = wib(29, 15, 0);
    expect(ketepatanNotifikasi(const [], kini), isNull);
    expect(ketepatanNotifikasi([catatan(14)], kini), (
      median: 14,
      terlama: 14,
    ));
    expect(
      ketepatanNotifikasi([
        catatan(10),
        catatan(41),
        catatan(14),
        catatan(-5),
        catatan(90, hari: 1),
      ], kini),
      (median: 14, terlama: 41),
    );
  });

  test('catatan bolak-balik teks', () {
    final c = catatan(14);
    expect(catatanTepatDari(teksCatatanTepat(c)), c);
    expect(catatanTepatDari('rusak'), isNull);
  });

  test('muatan bergerak dikenali, yang tak dikenal diam', () {
    expect(tujuanDari('bergerak', null), isA<BukaBergerak>());
    expect(tujuanDari('lain', null), isNull);
  });
}
