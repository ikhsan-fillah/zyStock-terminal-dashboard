import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/ml/status_kalibrasi.dart';
import 'package:zystock/core/status/freshness_status.dart';

FreshnessStatus _s({
  bool dimatikan = false,
  bool adaModel = true,
  int dipakai = 100,
  int tidakDipakai = 0,
  bool kecil = false,
  DateTime? terbaru,
  DateTime? acuan,
}) =>
    statusKalibrasi(
      modelDimatikan: dimatikan,
      adaModel: adaModel,
      dipakai: dipakai,
      tidakDipakai: tidakDipakai,
      sampelKecil: kecil,
      hasilTerbaru: terbaru,
      refDate: acuan,
    );

void main() {
  final hari = DateTime.utc(2026, 12, 4);

  test('dimatikan: tanpa model aktif tetapi ada model produksi nonaktif', () {
    expect(_s(dimatikan: true, adaModel: false), FreshnessStatus.dimatikan);
  });

  test('kosong: tanpa model, atau model tanpa baris dipakai', () {
    expect(_s(adaModel: false), FreshnessStatus.kosong);
    expect(_s(dipakai: 0), FreshnessStatus.kosong);
  });

  test('model aktif menang atas penanda dimatikan', () {
    expect(_s(dimatikan: true), isNot(FreshnessStatus.dimatikan));
  });

  test('basi: hasil terbaru tertinggal lebih dari batas hari', () {
    expect(
      _s(terbaru: hari.subtract(const Duration(days: 5)), acuan: hari),
      FreshnessStatus.basi,
    );
    expect(
      _s(terbaru: hari.subtract(const Duration(days: 4)), acuan: hari),
      FreshnessStatus.segar,
    );
  });

  test('tanpa tanggal acuan, kebasian tidak ditebak', () {
    expect(_s(terbaru: DateTime.utc(2020), acuan: null), FreshnessStatus.segar);
  });

  test('sebagian: sampel kecil atau ada baris dibuang', () {
    expect(_s(kecil: true), FreshnessStatus.sebagian);
    expect(_s(tidakDipakai: 2), FreshnessStatus.sebagian);
  });

  test('basi menang atas sebagian', () {
    expect(
      _s(
        kecil: true,
        terbaru: hari.subtract(const Duration(days: 10)),
        acuan: hari,
      ),
      FreshnessStatus.basi,
    );
  });

  test('segar: lengkap dan terbaru', () {
    expect(_s(terbaru: hari, acuan: hari), FreshnessStatus.segar);
  });
}
