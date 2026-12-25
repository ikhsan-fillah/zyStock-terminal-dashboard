import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/pemindai/jenuh_bawah.dart';
import 'package:zystock/data/models/price_bar.dart';
import 'package:zystock/features/detail/jenuh_bawah/data_jenuh_bawah.dart';
import 'package:zystock/ui/komponen/penanda_jenuh.dart';
import 'package:zystock/ui/tema/zy_colors.dart';

List<PriceBar> _ihsg(List<double> tutup) => [
  for (var i = 0; i < tutup.length; i++)
    PriceBar(
      ticker: '^JKSE',
      tradeDate: DateTime.utc(2026).add(Duration(days: i)),
      open: tutup[i],
      high: tutup[i],
      low: tutup[i],
      close: tutup[i],
    ),
];

void main() {
  test('JB10: satu simbol, kata, dan warna per kondisi', () {
    expect(
      [for (final k in KondisiJenuh.values) '${k.simbol} ${k.kata}'],
      ['◇ Pantau', '◆ Berbalik', '✕ Batal'],
    );
    expect(KondisiJenuh.pantau.warna, ZyColors.warn);
    expect(KondisiJenuh.pantau.latar, ZyColors.tagSebagianBg);
    expect(KondisiJenuh.berbalik.warna, ZyColors.accent);
    expect(KondisiJenuh.berbalik.latar, ZyColors.jenuhBerbalikBg);
    expect(KondisiJenuh.batal.warna, ZyColors.textBright);
    expect(KondisiJenuh.batal.latar, ZyColors.tagInfoBg);
  });

  testWidgets('JB10: simbol tanpa kata punya tooltip dan label', (t) async {
    final pegangan = t.ensureSemantics();
    await t.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: PenandaJenuh(KondisiJenuh.berbalik)),
      ),
    );
    expect(find.text('◆'), findsOneWidget);
    expect(find.bySemanticsLabel('Berbalik'), findsOneWidget);
    expect(find.byTooltip('Berbalik'), findsOneWidget);
    pegangan.dispose();
  });

  testWidgets('tag berkata', (t) async {
    await t.pumpWidget(
      const MaterialApp(home: Scaffold(body: TagJenuh(KondisiJenuh.pantau))),
    );
    expect(find.text('◇ Pantau'), findsOneWidget);
  });

  group('JB13: baris IHSG', () {
    final dasar = List<double>.filled(20, 7000);

    test('di atas atau sama dengan MA20: bukan peringatan', () {
      expect(barisIhsgJenuh(_ihsg([...dasar, 7000])), [
        (teks: 'IHSG 7.000, di atas MA20 (7.000).', lemah: false),
      ]);
    });

    test('di bawah MA20', () {
      final d = [
        ...List<double>.filled(10, 6000),
        ...List<double>.filled(10, 8000),
      ];
      expect(barisIhsgJenuh(_ihsg([...d, 6500])), [
        (
          teks: '! IHSG 6.500, di bawah MA20 (7.025). Pasar sedang lemah.',
          lemah: true,
        ),
      ]);
    });

    test('di bawah terendah 20 bar sebelumnya: dua baris', () {
      expect(barisIhsgJenuh(_ihsg([...dasar, 6000])), [
        (
          teks: '! IHSG 6.000, di bawah MA20 (6.950). Pasar sedang lemah.',
          lemah: true,
        ),
        (teks: '! IHSG 6.000, tutup di bawah terendah 20 hari.', lemah: true),
      ]);
    });

    test('bar tidak lengkap dilewati, sama dengan chart', () {
      final bolong = PriceBar(
        ticker: '^JKSE',
        tradeDate: DateTime.utc(2026, 3),
        close: 6000,
      );
      expect(
        barisIhsgJenuh([
          ..._ihsg([...dasar, 7000]),
          bolong,
        ]),
        [(teks: 'IHSG 7.000, di atas MA20 (7.000).', lemah: false)],
      );
    });

    test('belum terbaca atau kurang dari 21 bar', () {
      expect(barisIhsgJenuh(null), [(teks: '-', lemah: false)]);
      expect(barisIhsgJenuh(_ihsg(dasar.sublist(1))), [
        (teks: '-', lemah: false),
      ]);
    });
  });

  test('memo: data yang sama tidak dihitung ulang', () {
    final memo = MemoJenuhBawah();
    final bar = _ihsg(List<double>.filled(30, 100));
    final a = memo.ambil(bar);
    expect(memo.ambil(bar), same(a));
    expect(memo.jumlah, 1);
    // Dimuat ulang dengan harga hari itu dikoreksi: tanggal dan jumlah bar
    // sama, tetapi harus dihitung lagi.
    final koreksi = [...bar.sublist(0, 29), _ihsg(List.filled(30, 90.0))[29]];
    expect(memo.ambil(koreksi), isNot(same(a)));
    expect(memo.jumlah, 2);
  });
}
