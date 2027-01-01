// M7: bagian lompat Fundamental dan batang laba (ME3, ME5).
import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/seluler/detail_navigasi.dart';
import 'package:zystock/features/seluler/panel_fundamental_hp.dart';

void main() {
  test('Fundamental sesudah Teknikal, sebelum Lebih dalam', () {
    final b = bagianTersedia(indeks: false, adaAnalisa: true);
    expect(
      b.indexOf(BagianLompat.fundamental),
      b.indexOf(BagianLompat.teknikal) + 1,
    );
    expect(
      b.indexOf(BagianLompat.broker),
      b.indexOf(BagianLompat.fundamental) + 1,
    );
  });

  test('ME5: IHSG tanpa Fundamental; bisa dimatikan', () {
    expect(
      bagianTersedia(indeks: true, adaAnalisa: true),
      isNot(contains(BagianLompat.fundamental)),
    );
    expect(
      bagianTersedia(indeks: false, adaAnalisa: true, fundamental: false),
      isNot(contains(BagianLompat.fundamental)),
    );
  });

  test('tanpa laporan: tanpa batang', () {
    expect(batangLaba(const []), isEmpty);
  });
}
