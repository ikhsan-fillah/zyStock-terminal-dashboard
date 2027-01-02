import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/chat/cek_angka.dart';
import 'package:zystock/core/chat/penyusun_data_chat.dart';
import 'package:zystock/core/indikator/sr_fibo.dart';
import 'package:zystock/core/swing/analisa_b/indikator_analisa_b.dart';
import 'package:zystock/core/swing/analisa_b/penyusun_prompt.dart';
import 'package:zystock/core/teknikal/tren_pasar.dart';
import 'package:zystock/data/models/broker_models.dart';

final List<String> _contoh = File(
  'docs/2026-12-23/chat-desktop/contoh/data_BBCA.txt',
).readAsStringSync().replaceAll('\r\n', '\n').trimRight().split('\n');

double _angka(String t) => double.parse(
  t.trim().replaceAll('.', '').replaceAll(',', '.').replaceAll('−', '-'),
);

List<BarHargaB> _barContoh() {
  final mulai = _contoh.indexOf('## Harga harian 120 bar terakhir');
  return [
    for (final l in _contoh.skip(mulai + 2).takeWhile((l) => l.isNotEmpty))
      () {
        final p = l.split('|').map((e) => e.trim()).toList();
        final t = p[0].split('-').map(int.parse).toList();
        return BarHargaB(
          tanggal: DateTime.utc(t[0], t[1], t[2]),
          buka: _angka(p[1]),
          tinggi: _angka(p[2]),
          rendah: _angka(p[3]),
          tutup: _angka(p[4]),
          volumeLembar: _angka(p[5]) * 100,
        );
      }(),
  ];
}

final _acuan = DateTime.utc(2026, 12, 14);

Map<KelompokBrokerB, NetBrokerB> _net(List<double> v) => {
  KelompokBrokerB.bigPlayer: NetBrokerB(netBeliLot: v[0], netJualLot: v[1]),
  KelompokBrokerB.ritel: NetBrokerB(netBeliLot: v[2], netJualLot: v[3]),
  KelompokBrokerB.belumDiklasifikasi: NetBrokerB(
    netBeliLot: v[4],
    netJualLot: v[5],
  ),
};

const _sr = HasilSr(
  support: [LevelSr(5425, 1), LevelSr(5325, 2), LevelSr(4810, 2)],
  resist: [LevelSr(5962, 2), LevelSr(6142, 3), LevelSr(6212, 4)],
);

DataSahamChat _bbca({
  LevelTampilChat? level = const LevelTampilChat(jumlahBar: 90, sr: _sr),
  BrokerRingkasan? teratas,
  bool basi = false,
  bool denganBroker = true,
}) => DataSahamChat(
  kode: 'bbca',
  bar: _barContoh(),
  basi: basi,
  level: level,
  ml: PrediksiMlB(
    modelVersion: 'ml-logit-ta-tb10-2026-11-01',
    tanggal: _acuan,
    horizonHariBursa: 10,
    probUp: 0.2721,
    baseRate: 0.2722,
    sinyal: 'netral',
    jarakAtas: 0.0727,
    jarakBawah: 0.0678,
  ),
  broker: denganBroker
      ? RingkasanBrokerB(
          tanggalMulai: DateTime.utc(2026, 12, 8),
          tanggalAkhir: _acuan,
          semuaInvestor: _net([953328, 881000, 7700, 82200, 96215, 90200]),
          asing: _net([1044588, 640353, 140, 0, 93083, 671]),
          kualitas: 'perlu_cek',
        )
      : null,
  brokerTeratas: teratas,
);

/// Kolom yang bergantung panjang riwayat (EMA, Wilder) dihitung dari 120 bar,
/// sedangkan contoh dari riwayat penuh. Toleransi hanya untuk 15 baris
/// terakhir (sudah konvergen); baris sebelumnya dicek di kolom yang eksak.
bool _cocok(String contoh, String hasil, {required bool ekor}) {
  if (contoh == hasil) return true;
  final a = contoh.split(' | ');
  final b = hasil.split(' | ');
  if (a.length == 12 && b.length == 12) {
    for (var c = 0; c < 12; c++) {
      if (a[c] == b[c]) continue;
      if (c >= 4 && c <= 9) {
        if (!ekor) continue;
        if ((_angka(a[c]) - _angka(b[c])).abs() > 0.25) return false;
      } else if (c == 11) {
        if ((_angka(a[c]) - _angka(b[c])).abs() > 1) return false;
      } else {
        return false;
      }
    }
    return true;
  }
  if (contoh.startsWith('- MACD') || contoh.startsWith('- RSI 14')) {
    final pola = RegExp(r'−?\d[\d.]*(?:,\d+)?');
    final x = [for (final m in pola.allMatches(contoh)) _angka(m[0]!)];
    final y = [for (final m in pola.allMatches(hasil)) _angka(m[0]!)];
    return x.length == y.length &&
        [for (var i = 0; i < x.length; i++) (x[i] - y[i]).abs()]
            .every((d) => d <= 0.25);
  }
  return false;
}

void main() {
  test('data saham BBCA sama dengan contoh, kecuali resist dibulatkan', () {
    final hasil = susunDataSahamChat(_bbca()).teks.split('\n');
    // Contoh menulis resist mentah; CH8 meminta angka label chart.
    final contoh = [..._contoh];
    final iResist = contoh.indexWhere((l) => l.startsWith('- Resist'));
    contoh[iResist] =
        '- Resist, terdekat dulu: R1 5.950 (2 sentuhan); '
        'R2 6.150 (3 sentuhan); R3 6.200 (4 sentuhan).';
    expect(hasil.length, contoh.length);
    final akhirTabel = contoh.indexOf('## Harga harian 120 bar terakhir') - 1;
    final beda = [
      for (var i = 0; i < contoh.length; i++)
        if (!_cocok(
          contoh[i],
          hasil[i],
          ekor: i < akhirTabel && i >= akhirTabel - 15 || i < 12,
        ))
          'baris ${i + 1}:\n  contoh: ${contoh[i]}\n  hasil : ${hasil[i]}',
    ];
    expect(beda, isEmpty, reason: beda.join('\n'));
  });

  test('angka yang dikirim bisa dipakai cek angka (CH9)', () {
    final d = susunDataSahamChat(_bbca());
    expect(d.tutup, 5800);
    expect(d.angkaLevel, {
      'S1': 5425.0,
      'S2': 5325.0,
      'S3': 4810.0,
      'R1': 5950.0,
      'R2': 6150.0,
      'R3': 6200.0,
    });
    expect(d.kolom.keys, ['MA20', 'MA50', 'RSI']);
    final data = DataCek(
      teks: d.teks,
      tutup: d.tutup!,
      level: d.angkaLevel,
      kolom: d.kolom,
    );
    expect(
      angkaPerluDicek(
        'MA20 (5.880), MA50 (5.584), RSI 49,9, S1 5.425, R1 5.950.',
        data,
      ),
      isEmpty,
    );
    expect(angkaPerluDicek('R1 5.962.', data), ['5.962']);
  });

  test('tanggal acuan dan bagian level terpisah', () {
    final d = susunDataSahamChat(_bbca());
    expect(d.tanggalAcuan, '2026-12-14');
    expect(d.level, startsWith('## Level yang sedang tampil di chart'));
    expect(d.awal, isNot(contains('## Level')));
    expect(d.akhir, startsWith('## Indikator 60 bar terakhir'));
  });

  test('level paling banyak 5 per sisi dan dibulatkan ke tick', () {
    final d = susunDataSahamChat(
      _bbca(
        level: const LevelTampilChat(
          jumlahBar: 120,
          sr: HasilSr(
            support: [
              LevelSr(5432, 1),
              LevelSr(5300, 1),
              LevelSr(5200, 1),
              LevelSr(5100, 1),
              LevelSr(4996, 1),
              LevelSr(4800, 1),
            ],
            resist: [],
          ),
        ),
      ),
    );
    expect(d.level, contains('(jendela 120 bar)'));
    expect(d.level, contains('S1 5.425'));
    expect(d.level, contains('S5 5.000'));
    expect(d.level, isNot(contains('S6')));
    expect(d.level, contains('- Resist, terdekat dulu: -.'));
  });

  test('S/R disembunyikan ditulis; level tidak diketahui ditulis "-"', () {
    final sembunyi = susunDataSahamChat(
      _bbca(
        level: const LevelTampilChat(
          jumlahBar: 90,
          sr: _sr,
          disembunyikan: true,
        ),
      ),
    );
    expect(sembunyi.level, contains('S/R sedang disembunyikan'));
    expect(sembunyi.level, contains('S1 5.425'));
    final kosong = susunDataSahamChat(_bbca(level: null));
    expect(kosong.level, '## Level yang sedang tampil di chart\n- -.');
  });

  test('data basi disebut di teks, bukan ditolak (CH8)', () {
    expect(susunDataSahamChat(_bbca(basi: true)).awal, contains('BASI'));
    expect(susunDataSahamChat(_bbca()).teks, isNot(contains('BASI')));
  });

  test('10 broker teratas tiap sisi; lot kosong "-", nol tetap 0', () {
    BrokerRow r(int i, SisiBroker sisi, double? lot) =>
        BrokerRow(kodeBroker: 'B$i', sisi: sisi, tanggal: _acuan, lot: lot);
    final d = susunDataSahamChat(
      _bbca(
        teratas: BrokerRingkasan(
          ticker: 'BBCA',
          tanggal: _acuan,
          beli: [
            for (var i = 1; i <= 12; i++)
              r(i, SisiBroker.beli, i == 2 ? null : (i == 3 ? 0 : 1000.0 * i)),
          ],
          jual: const [],
        ),
      ),
    );
    expect(
      d.akhir,
      contains('- Net beli teratas (lot): B1 1.000; B2 -; B3 0; B4 4.000;'),
    );
    expect(d.akhir, contains('B10 10.000.'));
    expect(d.akhir, isNot(contains('B11')));
    expect(d.akhir, contains('- Net jual teratas (lot): -.'));
  });

  test('broker tidak ada atau bukan tanggal acuan: tanpa daftar teratas', () {
    final teratas = BrokerRingkasan(
      ticker: 'BBCA',
      tanggal: DateTime.utc(2026, 12, 11),
      beli: const [],
      jual: const [],
    );
    for (final d in [
      _bbca(denganBroker: false, teratas: teratas),
      _bbca(teratas: teratas),
    ]) {
      expect(susunDataSahamChat(d).teks, isNot(contains('teratas (lot)')));
    }
  });

  test('tanpa bar harga: "-", tidak melempar', () {
    final d = susunDataSahamChat(const DataSahamChat(kode: 'ABCD', bar: []));
    expect(d.tanggalAcuan, '-');
    expect(d.teks, contains('Tidak ada data harga'));
    final i = susunDataIhsgChat(const DataIhsgChat(bar: []));
    expect(i.teks, contains('Tidak ada data harga'));
  });

  group('IHSG', () {
    final bar = [
      for (final b in _barContoh())
        BarHargaB(
          tanggal: b.tanggal,
          buka: b.buka + 0.25,
          tinggi: b.tinggi + 0.5,
          rendah: b.rendah + 0.125,
          tutup: b.tutup + 0.75,
          volumeLembar: b.volumeLembar,
        ),
    ];

    test('desimal dipertahankan; tanpa level, ML, dan broker', () {
      final d = susunDataIhsgChat(
        DataIhsgChat(
          bar: bar,
          arah: const HitunganArah(naik: 3, turun: 2, tetap: 0, total: 6),
        ),
      );
      expect(d.level, isNull);
      expect(d.teks, startsWith('# Data IHSG'));
      expect(d.teks, contains('- Tutup 5.800,75.'));
      expect(d.teks, contains('2026-12-14 | 5.900,25 | 5.950,50 |'));
      expect(d.teks, contains('## Indikator 60 bar terakhir'));
      expect(d.teks, contains('## Harga harian 120 bar terakhir'));
      expect(
        d.teks,
        contains(
          '- Naik 3, turun 2, tetap 0 dari 6 saham yang dipantau '
          '(5 punya data).',
        ),
      );
      expect(d.teks, isNot(contains('## Skor ML')));
      expect(d.teks, isNot(contains('## Broker')));
      expect(d.teks, isNot(contains('## Level')));
    });

    test('arah tidak diketahui ditulis "-"', () {
      final d = susunDataIhsgChat(DataIhsgChat(bar: bar, basi: true));
      expect(d.teks, contains('## Arah saham yang dipantau\n- -.'));
      expect(d.awal, contains('BASI'));
    });
  });
}
