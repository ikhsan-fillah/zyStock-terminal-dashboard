import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/chart/peta_koordinat.dart';

void main() {
  group('PetaX', () {
    const peta = PetaX(lebar: 600, jumlah: 60);

    test('slot = lebar / jumlah; x tengah di tengah slot', () {
      expect(peta.slot, 10);
      expect(peta.xTengah(0), 5);
      expect(peta.xTengah(59), 595);
    });

    test('lebar badan 62% slot, minimal 1 px', () {
      expect(peta.lebarBadan, closeTo(6.2, 1e-9));
      const rapat = PetaX(lebar: 600, jumlah: 1300);
      expect(rapat.lebarBadan, 1.0);
    });

    test('indeksDariX adalah kebalikan xTengah', () {
      for (var i = 0; i < 60; i++) {
        expect(peta.indeksDariX(peta.xTengah(i)), i);
      }
    });

    test('indeksDariX null di luar plot', () {
      expect(peta.indeksDariX(-0.1), isNull);
      expect(peta.indeksDariX(600), isNull);
      expect(peta.indeksDariX(700), isNull);
      expect(peta.indeksDariX(0), 0);
      expect(peta.indeksDariX(599.9), 59);
    });

    test('jumlah 0: tidak ada indeks dan tidak membagi nol', () {
      const kosong = PetaX(lebar: 600, jumlah: 0);
      expect(kosong.slot, 0);
      expect(kosong.indeksDariX(10), isNull);
    });
  });

  group('PetaHarga', () {
    final peta = PetaHarga.dengan(
      atas: 10,
      tinggi: 200,
      tertinggi: 110,
      terendah: 100,
    );

    test('jarak 5% di atas dan bawah rentang', () {
      expect(peta.tertinggi, closeTo(110.5, 1e-9));
      expect(peta.terendah, closeTo(99.5, 1e-9));
    });

    test('y: tepi atas dan bawah area', () {
      expect(peta.y(peta.tertinggi), 10);
      expect(peta.y(peta.terendah), 210);
      expect(peta.y(105), closeTo(110, 1e-9));
    });

    test('harga dan y saling kebalikan', () {
      for (final h in [100.0, 103.3, 105.0, 109.9]) {
        expect(peta.harga(peta.y(h)), closeTo(h, 1e-9));
      }
    });

    test('y dijepit ke dalam area', () {
      expect(peta.y(1000), 10);
      expect(peta.y(-1000), 210);
    });

    test('semua harga sama: garis di tengah, tidak membagi nol', () {
      final datar = PetaHarga.dengan(
        atas: 0,
        tinggi: 100,
        tertinggi: 50,
        terendah: 50,
      );
      expect(datar.tertinggi, greaterThan(datar.terendah));
      expect(datar.y(50), closeTo(50, 1e-9));
    });

    test('nilaiGrid: n baris berjarak sama dari atas ke bawah', () {
      final g = peta.nilaiGrid(6);
      expect(g, hasLength(6));
      expect(g.first, closeTo(peta.tertinggi, 1e-9));
      expect(g.last, closeTo(peta.terendah, 1e-9));
      final langkah = g[0] - g[1];
      for (var i = 1; i < g.length; i++) {
        expect(g[i - 1] - g[i], closeTo(langkah, 1e-9));
      }
    });

    test('nilaiGrid dengan baris < 2 tidak melempar', () {
      expect(peta.nilaiGrid(1), [peta.tertinggi]);
      expect(peta.nilaiGrid(0), [peta.tertinggi]);
    });
  });

  group('PetaSimetris', () {
    const peta = PetaSimetris(atas: 0, tinggi: 68, maksMutlak: 2);

    test('nol di tengah area', () {
      expect(peta.nol, 34);
      expect(peta.y(0), 34);
    });

    test('positif di atas nol, negatif di bawah, sisa 2 px di tepi', () {
      expect(peta.y(2), 2);
      expect(peta.y(-2), 66);
      expect(peta.y(1), lessThan(peta.nol));
      expect(peta.y(-1), greaterThan(peta.nol));
    });

    test('nilai di luar batas dijepit', () {
      expect(peta.y(99), 2);
      expect(peta.y(-99), 66);
    });

    test('maksMutlak nol tidak membagi nol', () {
      const nol = PetaSimetris(atas: 0, tinggi: 68, maksMutlak: 0);
      expect(nol.y(0), 34);
      expect(nol.y(0.5).isFinite, isTrue);
    });
  });
}
