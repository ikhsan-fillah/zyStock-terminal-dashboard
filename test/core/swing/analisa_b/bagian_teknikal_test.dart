import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/status/freshness_status.dart';
import 'package:zystock/core/swing/analisa_b/bagian_teknikal.dart';

TeknikalPromptB data({
  FreshnessStatus status = FreshnessStatus.segar,
  IsiTeknikalB<SrTeknikalB>? sr,
  IsiTeknikalB<FiboTeknikalB?>? fibo,
  IsiTeknikalB<List<PolaTeknikalB>>? bentuk,
  IsiTeknikalB<List<PolaTeknikalB>>? candle,
}) => TeknikalPromptB(
  status: status,
  sr:
      sr ??
      const IsiTeknikalB.ada(
        SrTeknikalB(
          support: [LevelSrTeknikalB(5750, 3), LevelSrTeknikalB(5525, 2)],
          resist: [LevelSrTeknikalB(6000, 4), LevelSrTeknikalB(6200, 2)],
        ),
      ),
  fibo:
      fibo ??
      IsiTeknikalB.ada(
        FiboTeknikalB(
          naik: true,
          tanggalAwal: DateTime.utc(2026, 10, 20),
          hargaAwal: 4740,
          tanggalAkhir: DateTime.utc(2026, 12, 2),
          hargaAkhir: 6200,
          level: const [
            LevelFiboTeknikalB(0, 6200),
            LevelFiboTeknikalB(23.6, 5855.44),
            LevelFiboTeknikalB(50, 5470),
            LevelFiboTeknikalB(100, 4740),
          ],
        ),
      ),
  bentukHarga:
      bentuk ??
      const IsiTeknikalB.ada([
        PolaTeknikalB(
          nama: 'Double top',
          arah: '▼ Turun',
          keyakinan: 'Keyakinan sedang',
          barLalu: '3 bar lalu',
        ),
        PolaTeknikalB(nama: 'Gap', arah: '◆ Netral', barLalu: 'hari ini'),
      ]),
  candlestick:
      candle ??
      const IsiTeknikalB.ada([
        PolaTeknikalB(
          nama: 'Spinning top',
          arah: '◆ Netral',
          keyakinan: 'Keyakinan tinggi',
          barLalu: 'hari ini',
        ),
      ]),
);

TeknikalPromptB tanpaData(String alasan) => data(
  status: FreshnessStatus.kosong,
  sr: IsiTeknikalB.tidakAdaData(alasan),
  fibo: IsiTeknikalB.tidakAdaData(alasan),
  bentuk: IsiTeknikalB.tidakAdaData(alasan),
  candle: IsiTeknikalB.tidakAdaData(alasan),
);

void main() {
  test('bagian lengkap', () {
    expect(
      bagianTeknikalB(data(), tutup: 5800),
      '## Level dan pola dari tab Teknikal saham (dihitung app)\n'
      '- Support swing (terdekat dulu): 5.750 (3 sentuhan, −0,9%); '
      '5.525 (2 sentuhan, −4,7%).\n'
      '- Resist swing (terdekat dulu): 6.000 (4 sentuhan, +3,4%); '
      '6.200 (2 sentuhan, +6,9%).\n'
      '- Fibonacci: ayunan naik 2026-10-20 4.740 ke 2026-12-02 6.200. '
      'Level 0% 6.200; 23,6% 5.855; 50% 5.470; 100% 4.740.\n'
      '- Pola Bentuk harga: Double top (▼ Turun, Keyakinan sedang, '
      '3 bar lalu); Gap (◆ Netral, hari ini).\n'
      '- Pola Candlestick: Spinning top (◆ Netral, Keyakinan tinggi, '
      'hari ini).\n',
    );
  });

  test('dihitung tetapi tidak ada yang cocok: "tidak ada"', () {
    final teks = bagianTeknikalB(
      data(
        sr: const IsiTeknikalB.ada(SrTeknikalB(support: [], resist: [])),
        fibo: const IsiTeknikalB.ada(null),
        bentuk: const IsiTeknikalB.ada([]),
        candle: const IsiTeknikalB.ada([]),
      ),
      tutup: 5800,
    );
    expect(teks, contains('- Support swing (terdekat dulu): tidak ada.\n'));
    expect(teks, contains('- Resist swing (terdekat dulu): tidak ada.\n'));
    expect(
      teks,
      contains('- Fibonacci: tidak ada ayunan pivot sedikitnya 4%.\n'),
    );
    expect(teks, contains('- Pola Bentuk harga: tidak ada.\n'));
    expect(teks, contains('- Pola Candlestick: tidak ada.\n'));
  });

  test('data tidak ada: "-" dengan alasan, tanpa angka pengisi', () {
    expect(
      bagianTeknikalB(tanpaData('dimatikan'), tutup: 5800),
      '## Level dan pola dari tab Teknikal saham (dihitung app)\n'
      '- Support swing (terdekat dulu): - (dimatikan).\n'
      '- Resist swing (terdekat dulu): - (dimatikan).\n'
      '- Fibonacci: - (dimatikan).\n'
      '- Pola Bentuk harga: - (dimatikan).\n'
      '- Pola Candlestick: - (dimatikan).\n',
    );
  });

  test('level tepat di tutup ditulis 0,0%', () {
    final teks = bagianTeknikalB(data(), tutup: 5750);
    expect(teks, contains('5.750 (3 sentuhan, 0,0%)'));
  });

  group('ringkasan', () {
    test('lengkap', () {
      expect(ringkasanTeknikalB(data()), 'S/R 2+2 · Fibo ada · 3 pola');
    });

    test('nol sungguhan', () {
      expect(
        ringkasanTeknikalB(
          data(
            sr: const IsiTeknikalB.ada(SrTeknikalB(support: [], resist: [])),
            fibo: const IsiTeknikalB.ada(null),
            bentuk: const IsiTeknikalB.ada([]),
            candle: const IsiTeknikalB.ada([]),
          ),
        ),
        'S/R 0+0 · Fibo tidak ada · 0 pola',
      );
    });

    test('tanpa data sama sekali: "-"', () {
      expect(ringkasanTeknikalB(tanpaData('galat')), '-');
    });

    test('sebagian tidak ada data', () {
      expect(
        ringkasanTeknikalB(
          data(
            fibo: const IsiTeknikalB.tidakAdaData('data kurang'),
            bentuk: const IsiTeknikalB.tidakAdaData('data kurang'),
          ),
        ),
        'S/R 2+2 · Fibo - · 1 pola (sebagian)',
      );
      expect(
        ringkasanTeknikalB(
          data(
            bentuk: const IsiTeknikalB.tidakAdaData('x'),
            candle: const IsiTeknikalB.tidakAdaData('x'),
          ),
        ),
        'S/R 2+2 · Fibo ada · pola -',
      );
    });
  });
}
