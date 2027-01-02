import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/fundamental/fundamental_tampilan.dart';

void main() {
  group('skala', () {
    test('posisi di dalam rentang dan dijepit di ujung', () {
      expect(posisiSkala(20, rentangSkala.per), (posisi: 0.5, luar: 0));
      expect(posisiSkala(55, rentangSkala.per), (posisi: 1.0, luar: 1));
      expect(posisiSkala(-0.04, rentangSkala.roe), (posisi: 0.0, luar: -1));
      expect(posisiSkala(0, rentangSkala.der), (posisi: 0.0, luar: 0));
    });

    test('tanpa nilai: tidak ada penanda', () {
      expect(posisiSkala(null, rentangSkala.pbv), isNull);
    });

    test('rentang yang disetujui', () {
      expect(rentangSkala.per.maks, 40);
      expect(rentangSkala.pbv.maks, 8);
      expect(rentangSkala.roe.maks, 0.30);
      expect(rentangSkala.der.maks, 3);
    });
  });

  group('irisan kepemilikan', () {
    test('pemegang di atas 1% urut menurun; sisanya Publik lainnya', () {
      final i = irisanKepemilikan([0.2, 0.5, 0.01, 0.005])!;
      expect(i.pemegang, [0.5, 0.2]);
      expect(i.total, closeTo(0.7, 1e-9));
      expect(i.sisa, closeTo(0.3, 1e-9));
    });

    test('sisa tidak negatif pada toleransi pembulatan', () {
      expect(irisanKepemilikan([0.6, 0.40005])!.sisa, 0);
    });

    test('tidak digambar: kosong, janggal, atau persen tidak diketahui', () {
      expect(irisanKepemilikan(const []), isNull);
      expect(irisanKepemilikan([0.7, 0.4]), isNull);
      expect(irisanKepemilikan([0.5, null]), isNull);
    });
  });

  group('perubahan', () {
    test('jumlah pemegang: jumlah dan persen', () {
      expect(teksPerubahanPemegang(10100, 100), '▲ +100 (+1,00%)');
      expect(teksPerubahanPemegang(9900, -100), '▼ −100 (−1,00%)');
      expect(teksPerubahanPemegang(100, 0), '◆ 0 (0,00%)');
      expect(teksPerubahanPemegang(null, 5), '▲ +5');
      expect(teksPerubahanPemegang(5, 5), '▲ +5');
      expect(teksPerubahanPemegang(100, null), '-');
    });

    test('Δ MoM apa adanya; nol dan tidak ada data dibedakan', () {
      expect(teksPerubahanMom(0.0012), '▲ +0,0012');
      expect(teksPerubahanMom(-1.5), '▼ −1,5');
      expect(teksPerubahanMom(2), '▲ +2');
      expect(teksPerubahanMom(100), '▲ +100');
      expect(teksPerubahanMom(0), '◆ 0');
      expect(teksPerubahanMom(null), '-');
    });
  });
}
