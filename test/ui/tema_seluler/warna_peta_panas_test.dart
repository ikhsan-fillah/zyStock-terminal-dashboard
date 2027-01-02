import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/ui/tema_seluler/warna_peta_panas.dart';

void main() {
  group('warnaPetaPanas: batas tingkat', () {
    // Nilai tepat di batas masuk tingkat yang lebih dekat ke nol.
    final kasus = <double, TingkatPetaPanas>{
      -9: TingkatPetaPanas.turunSangat,
      -5.51: TingkatPetaPanas.turunSangat,
      -5.5: TingkatPetaPanas.turunBesar,
      -3.51: TingkatPetaPanas.turunBesar,
      -3.5: TingkatPetaPanas.turunSedang,
      -1.51: TingkatPetaPanas.turunSedang,
      -1.5: TingkatPetaPanas.turunKecil,
      -0.01: TingkatPetaPanas.turunKecil,
      0: TingkatPetaPanas.datar,
      0.01: TingkatPetaPanas.naikKecil,
      1.5: TingkatPetaPanas.naikKecil,
      1.51: TingkatPetaPanas.naikSedang,
      3.5: TingkatPetaPanas.naikSedang,
      3.51: TingkatPetaPanas.naikBesar,
      5.5: TingkatPetaPanas.naikBesar,
      5.51: TingkatPetaPanas.naikSangat,
      12: TingkatPetaPanas.naikSangat,
    };
    kasus.forEach((nilai, tingkat) {
      test('$nilai%', () => expect(tingkatPetaPanas(nilai), tingkat));
    });

    test('null berarti tidak ada data, bukan datar', () {
      expect(tingkatPetaPanas(null), isNull);
      expect(warnaPetaPanas(null), isNull);
      expect(tingkatPetaPanas(double.nan), isNull);
    });

    test(
      'nilai yang membulat ke 0,00 adalah datar, sama dengan tulisannya',
      () {
        expect(tingkatPetaPanas(0.004), TingkatPetaPanas.datar);
        expect(tingkatPetaPanas(-0.004), TingkatPetaPanas.datar);
      },
    );
  });

  test('sembilan tingkat dengan warna dari rangkuman 11 Des', () {
    expect(TingkatPetaPanas.values, hasLength(9));
    final w = warnaPetaPanas(-7)!;
    expect(w.latar, const Color(0xFFFF6B7E));
    expect(w.teks, const Color(0xFF0E1220));
    final n = warnaPetaPanas(7)!;
    expect(n.latar, const Color(0xFF4BE3A0));
    expect(warnaPetaPanas(0)!.latar, const Color(0xFF343B55));
    expect(warnaPetaPanas(2)!.latar, const Color(0xFF24855F));
  });
}
