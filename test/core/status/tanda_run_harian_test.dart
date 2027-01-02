import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/status/freshness_status.dart';
import 'package:zystock/core/status/run_harian.dart';
import 'package:zystock/core/status/sumber_status.dart';

void main() {
  const basi = SumberStatus(
    status: FreshnessStatus.basi,
    keterangan: 'Yahoo · 1 Jan · tertinggal 1 hari bursa',
  );
  const segar = SumberStatus(
    status: FreshnessStatus.segar,
    keterangan: 'Yahoo · 1 Jan',
  );

  group('tambahKeteranganRunHarian', () {
    test('basi dan run gagal: keterangan bertambah, status tetap', () {
      final hasil = tambahKeteranganRunHarian(basi, KeadaanRunHarian.gagal);
      expect(hasil.status, FreshnessStatus.basi);
      expect(
        hasil.keterangan,
        'Yahoo · 1 Jan · tertinggal 1 hari bursa · run harian gagal',
      );
    });

    test('segar tidak pernah diubah oleh run gagal', () {
      expect(tambahKeteranganRunHarian(segar, KeadaanRunHarian.gagal), segar);
    });

    test('run selesai, sebagian, tidak diketahui, atau belum dibaca: tanpa perubahan', () {
      for (final k in [
        KeadaanRunHarian.selesai,
        KeadaanRunHarian.sebagian,
        KeadaanRunHarian.tidakDiketahui,
        null,
      ]) {
        expect(tambahKeteranganRunHarian(basi, k), basi);
      }
    });
  });
}
