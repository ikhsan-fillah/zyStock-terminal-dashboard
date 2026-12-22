import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/indikator/gap_harga.dart';
import 'package:zystock/core/swing/analisa_b/bagian_gap.dart';
import 'package:zystock/core/swing/analisa_b/penyusun_prompt.dart';

import 'berkas_contoh.dart';

GapHarga _gap(
  double bawah,
  double atas, {
  bool naik = true,
  double? sisaBawah,
  double? sisaAtas,
  DateTime? tanggal,
}) => GapHarga(
  indeks: 10,
  tanggal: tanggal ?? DateTime.utc(2026, 3, 12),
  naik: naik,
  bawahAsli: bawah,
  atasAsli: atas,
  bawah: sisaBawah ?? bawah,
  atas: sisaAtas ?? atas,
);

void main() {
  group('bagianGapB', () {
    test('tanpa gap: kalimat jelas, bukan "-" dan bukan nol palsu', () {
      final t = bagianGapB(const [], tutup: 1000, jumlahBar: 500);
      expect(t, contains('## Gap harga yang belum tertutup (dihitung app)'));
      expect(t, contains('Tidak ada gap sebesar itu yang masih terbuka'));
      expect(t, contains('500 bar terakhir'));
      expect(t, contains('3% atau lebih'));
    });

    test('gap di bawah: jarak dihitung app dari tutup, format Indonesia', () {
      // Zona 800 sampai 900 (12,5%), tutup 1.000: jarak ke sisi atas 10%.
      final t = bagianGapB([_gap(800, 900)], tutup: 1000, jumlahBar: 500);
      expect(t, contains('- Di bawah tutup (terdekat dulu):'));
      expect(
        t,
        contains(
          '1. Gap naik besar 12,5%: zona 800 sampai 900, terbuka sejak '
          '2026-03-12, 10,0% di bawah tutup.',
        ),
      );
      expect(t, contains('- Di atas tutup: tidak ada gap yang masih terbuka.'));
    });

    test('gap di atas dan sisa zona (tersentuh sebagian)', () {
      final t = bagianGapB(
        [_gap(1100, 1180, naik: false, sisaBawah: 1130)],
        tutup: 1000,
        jumlahBar: 300,
      );
      expect(t, contains('- Di atas tutup (terdekat dulu):'));
      expect(t, contains('Gap turun sedang 6,8%')); // 80/1180
      expect(t, contains('sisa zona 1.130 sampai 1.180'));
      expect(t, contains('13,0% di atas tutup'));
      expect(t, contains('300 bar terakhir'));
    });

    test('tutup di dalam zona', () {
      final t = bagianGapB([_gap(980, 1040)], tutup: 1000, jumlahBar: 500);
      expect(t, contains('tutup berada di dalam zona'));
    });

    test('hanya 3 gap di bawah dan 2 di atas, terdekat dulu', () {
      final bawah = [
        for (final a in <double>[900, 800, 700, 600, 500]) _gap(a - 40, a),
      ];
      final atas = [
        for (final b in <double>[1100, 1200, 1300])
          _gap(b, b + 50, naik: false),
      ];
      final t = bagianGapB([...bawah, ...atas], tutup: 1000, jumlahBar: 500);
      expect(RegExp(r'\n  \d\. Gap').allMatches(t), hasLength(5));
      expect(t, contains('zona 860 sampai 900'));
      expect(t, isNot(contains('zona 460 sampai 500')));
      expect(t, contains('zona 1.100 sampai 1.150'));
      expect(t, isNot(contains('zona 1.300 sampai 1.350')));
    });

    test(
      'jumlah bar kurang dari riwayat: yang diperiksa ditulis apa adanya',
      () {
        final t = bagianGapB(const [], tutup: 1000, jumlahBar: 120);
        expect(t, contains('120 bar terakhir'));
      },
    );
  });

  group('susunPromptB dengan gap', () {
    test(
      'tanpa saklar: bagian gap tidak ada (prompt v1 dan v2 tidak berubah)',
      () {
        final t = susunPromptB(
          DataPromptB(kode: 'BBCA', bar: barDariPrompt('BBCA')),
        );
        expect(t, isNot(contains('Gap harga')));
      },
    );

    test(
      'dengan saklar: bagian gap ada, sesudah harga dan sebelum skor ML',
      () {
        final t = susunPromptB(
          DataPromptB(
            kode: 'BBCA',
            bar: barDariPrompt('BBCA'),
            denganGap: true,
          ),
        );
        final iGap = t.indexOf('## Gap harga yang belum tertutup');
        expect(iGap, greaterThan(t.indexOf('## Harga harian')));
        expect(iGap, lessThan(t.indexOf('## Skor ML')));
        expect(t, contains('Jarak dihitung dari tutup acuan'));
      },
    );
  });
}
