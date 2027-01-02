import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/swing/analisa_b/indikator_analisa_b.dart';
import 'package:zystock/core/swing/analisa_b/penyusun_prompt.dart';

BarHargaB _bar(int hari, double tutup, {double? vol = 10000}) => BarHargaB(
  tanggal: DateTime.utc(2026, 1, 1).add(Duration(days: hari)),
  buka: tutup,
  tinggi: tutup + 10,
  rendah: tutup - 10,
  tutup: tutup,
  volumeLembar: vol,
);

/// [n] bar berurutan; volume bar ke-[nullDi] dikosongkan.
List<BarHargaB> _deret(int n, {Set<int> nullDi = const {}}) => [
  for (var i = 0; i < n; i++)
    _bar(i, 1000.0 + i, vol: nullDi.contains(i) ? null : 10000.0 + i * 100),
];

void main() {
  group('volume null (tidak ada data)', () {
    test('volumeLot null bila volumeLembar null, bukan 0', () {
      expect(_bar(0, 1000, vol: null).volumeLot, isNull);
      expect(_bar(0, 1000, vol: 12345).volumeLot, closeTo(123.45, 1e-9));
      expect(_bar(0, 1000, vol: 0).volumeLot, 0);
    });

    test('VMA20 null bila ada volume null dalam jendela 20 bar', () {
      // bar ke-30 tanpa volume; jendela bar i mencakup (i-19)..i.
      final h = hitungIndikatorAnalisaB(_deret(60, nullDi: {30}));
      expect(h.deret[29].vma20Lot, isNotNull);
      for (var i = 30; i <= 49; i++) {
        expect(h.deret[i].vma20Lot, isNull, reason: 'bar $i');
      }
      expect(h.deret[50].vma20Lot, isNotNull);
      expect(h.deret[30].volumeLembar, isNull);
      expect(h.deret[31].volumeLembar, isNotNull);
    });

    test('VMA20 sama dengan rata-rata lot bila semua volume ada', () {
      final h = hitungIndikatorAnalisaB(_deret(25));
      // volume lembar 10000+100*i -> lot 100+i; rata-rata i=5..24 = 114,5.
      expect(h.deret[24].vma20Lot, closeTo(114.5, 1e-9));
      expect(h.deret[18].vma20Lot, isNull);
    });

    test('bar acuan tanpa volume: volumeLembar acuan null', () {
      final h = hitungIndikatorAnalisaB(_deret(60, nullDi: {59}));
      expect(h.acuan.volumeLembar, isNull);
      expect(h.acuan.vma20Lot, isNull);
    });

    test('prompt menulis "-" untuk volume null di tiga tempat', () {
      final t = susunPromptB(
        DataPromptB(
          kode: 'TEST',
          bar: _deret(60, nullDi: {59}),
        ),
      );
      expect(t, contains('- Volume - lot; rata-rata 20 hari - lot.'));
      // baris terakhir tabel indikator: vol_lot dan VMA20_lot "-".
      final akhir = t
          .split('\n')
          .where((l) => l.startsWith('2026-03-01 | '))
          .toList();
      expect(akhir, hasLength(2));
      // tabel indikator (12 kolom): vol_lot dan VMA20_lot "-".
      expect(akhir[0].split('|'), hasLength(12));
      expect(akhir[0].endsWith(' | - | -'), isTrue, reason: akhir[0]);
      // tabel harga (6 kolom): vol_lot "-".
      expect(akhir[1].split('|'), hasLength(6));
      expect(akhir[1].endsWith(' | -'), isTrue, reason: akhir[1]);
      expect(t, isNot(contains('NaN')));
    });
  });

  group('tanggal ganda', () {
    test(
      'diurutkan naik dan duplikat dibuang, yang terakhir muncul dipakai',
      () {
        final bar = [
          _bar(2, 1002),
          _bar(0, 1000),
          _bar(1, 1001),
          _bar(1, 5555), // duplikat tanggal hari ke-1, muncul belakangan
          _bar(3, 1003),
        ];
        final urut = urutkanBarB(bar);
        expect(urut.map((b) => b.tutup), [1000, 5555, 1002, 1003]);
      },
    );

    test('hitungIndikatorAnalisaB: satu baris per tanggal unik', () {
      final bar = [..._deret(60), _bar(59, 7777), _bar(10, 8888)];
      final h = hitungIndikatorAnalisaB(bar);
      expect(h.deret.length, 60);
      expect(h.acuan.tutup, 7777);
      expect(h.deret[10].tutup, 8888);
    });

    test('susunPromptB: tabel harga tidak memuat tanggal ganda', () {
      final bar = [..._deret(60), _bar(59, 7777)];
      final t = susunPromptB(DataPromptB(kode: 'TEST', bar: bar));
      expect(t, contains('## Harga harian 60 bar terakhir'));
      expect(
        t.split('\n').where((l) => l.startsWith('2026-03-01 | ')).length,
        2,
      ); // satu di tabel indikator, satu di tabel harga
    });

    test('tanggal sama dengan jam berbeda dihitung satu', () {
      final a = BarHargaB(
        tanggal: DateTime.utc(2026, 1, 5, 0),
        buka: 1,
        tinggi: 1,
        rendah: 1,
        tutup: 1,
        volumeLembar: 100,
      );
      final b = BarHargaB(
        tanggal: DateTime.utc(2026, 1, 5, 9),
        buka: 2,
        tinggi: 2,
        rendah: 2,
        tutup: 2,
        volumeLembar: 100,
      );
      expect(urutkanBarB([a, b]).single.tutup, 2);
    });
  });
}
