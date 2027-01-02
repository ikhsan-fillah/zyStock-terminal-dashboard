import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/swing/analisa_b/bagian_berita.dart';
import 'package:zystock/core/swing/analisa_b/bagian_teknikal.dart';
import 'package:zystock/core/swing/analisa_b/indikator_analisa_b.dart';
import 'package:zystock/core/swing/analisa_b/penyusun_prompt.dart';
import 'package:zystock/data/models/news_item.dart';
import 'package:zystock/data/models/price_bar.dart';
import 'package:zystock/features/swing/analisa_b/pemetaan_teknikal_b.dart';

import 'berkas_contoh.dart';

DateTime _d(int y, int m, int d) => DateTime.utc(y, m, d);

const _modelMl = 'ml-logit-ta-tb10-2026-11-01';

RingkasanBrokerB _broker({
  required Map<KelompokBrokerB, NetBrokerB> semua,
  required Map<KelompokBrokerB, NetBrokerB> asing,
}) => RingkasanBrokerB(
  tanggalMulai: _d(2026, 12, 8),
  tanggalAkhir: _d(2026, 12, 14),
  semuaInvestor: semua,
  asing: asing,
  kualitas: 'perlu_cek',
);

NetBrokerB _n(double beli, double jual) =>
    NetBrokerB(netBeliLot: beli, netJualLot: jual);

/// Masukan prompt yang meniru isi contoh/prompt_*.txt (ML dan broker disalin
/// dari berkas contoh).
DataPromptB _data(String kode) {
  final bar = barDariPrompt(kode);
  return switch (kode) {
    'BBCA' => DataPromptB(
      kode: kode,
      bar: bar,
      ml: PrediksiMlB(
        modelVersion: _modelMl,
        tanggal: _d(2026, 12, 14),
        horizonHariBursa: 10,
        probUp: 0.2721,
        baseRate: 0.2722,
        sinyal: 'netral',
        jarakAtas: 0.0727,
        jarakBawah: 0.0678,
      ),
      broker: _broker(
        semua: {
          KelompokBrokerB.bigPlayer: _n(953328, 881000),
          KelompokBrokerB.ritel: _n(7700, 82200),
          KelompokBrokerB.belumDiklasifikasi: _n(96215, 90200),
        },
        asing: {
          KelompokBrokerB.bigPlayer: _n(1044588, 640353),
          KelompokBrokerB.ritel: _n(140, 0),
          KelompokBrokerB.belumDiklasifikasi: _n(93083, 671),
        },
      ),
    ),
    'CBRE' => DataPromptB(
      kode: kode,
      bar: bar,
      ml: PrediksiMlB(
        modelVersion: _modelMl,
        tanggal: _d(2026, 12, 14),
        horizonHariBursa: 10,
        probUp: 0.5282,
        baseRate: 0.2722,
        sinyal: 'peluang',
        jarakAtas: 0.1714,
        jarakBawah: 0.1463,
      ),
      broker: _broker(
        semua: {
          KelompokBrokerB.bigPlayer: _n(13279, 18604),
          KelompokBrokerB.ritel: _n(19400, 9100),
          KelompokBrokerB.belumDiklasifikasi: _n(1548, 5823),
        },
        asing: {
          KelompokBrokerB.bigPlayer: _n(0, 2220),
          KelompokBrokerB.ritel: _n(0, 0),
          KelompokBrokerB.belumDiklasifikasi: _n(0, 0),
        },
      ),
    ),
    _ => DataPromptB(
      kode: kode,
      bar: bar,
      ml: PrediksiMlB(
        modelVersion: _modelMl,
        tanggal: _d(2026, 12, 14),
        horizonHariBursa: 10,
        probUp: 0.3471,
        baseRate: 0.2722,
        sinyal: 'peluang',
        jarakAtas: 0.1234,
        jarakBawah: 0.1099,
      ),
    ),
  };
}

/// Judul bagian ("## ...") dalam urutan kemunculan.
List<String> _bagian(String teks) =>
    teks.split('\n').where((l) => l.startsWith('## ')).toList();

/// Toleransi selisih angka (dokumentasi, bukan pemaksaan): kolom yang
/// bergantung riwayat (EMA, Wilder) dihitung dari 120 bar yang ada di contoh,
/// sedangkan contoh dihitung dari riwayat penuh. Lihat laporan B2.
const _tolMacd = 0.2; // MACD, signal, hist (teramati maks sekitar 0,12)
const _tolOsilator = 0.25; // RSI/Stoch RSI, teramati maks 0,2
const _tolVma = 1.0; // VMA20 lot: volume contoh sudah dibulatkan ke lot

final _polaAngka = RegExp(r'−?\d[\d.]*(?:,\d+)?');

List<double> _angkaDiBaris(String l) =>
    _polaAngka.allMatches(l).map((m) => angkaId(m.group(0)!)).toList();

void _cocokDenganToleransi(
  List<String> contoh,
  List<String> hasil,
  List<String> beda,
  List<double> selisihMaks,
) {
  for (var i = 0; i < contoh.length; i++) {
    if (contoh[i] == hasil[i]) continue;
    final a = contoh[i].split(' | ');
    final b = hasil[i].split(' | ');
    if (a.length == 12 && b.length == 12) {
      var ok = true;
      for (var c = 0; c < 12; c++) {
        if (a[c] == b[c]) continue;
        final tol = switch (c) {
          4 || 5 || 6 => _tolMacd,
          7 || 8 || 9 => _tolOsilator,
          11 => _tolVma,
          _ => 0.0,
        };
        final d = (angkaId(a[c]) - angkaId(b[c])).abs();
        if (tol == 0 || d > tol + 1e-9) {
          ok = false;
        } else if (d > selisihMaks[c]) {
          selisihMaks[c] = d;
        }
      }
      if (ok) continue;
    } else if ((contoh[i].startsWith('- MACD') &&
            hasil[i].startsWith('- MACD')) ||
        (contoh[i].startsWith('- RSI 14') && hasil[i].startsWith('- RSI 14'))) {
      final x = _angkaDiBaris(contoh[i]);
      final y = _angkaDiBaris(hasil[i]);
      final tol = contoh[i].startsWith('- MACD') ? _tolMacd : _tolOsilator;
      if (x.length == y.length &&
          [for (var k = 0; k < x.length; k++) (x[k] - y[k]).abs()]
              .every((d) => d <= tol + 1e-9)) {
        continue;
      }
    }
    beda.add('baris ${i + 1}:\n  contoh: ${contoh[i]}\n  hasil : ${hasil[i]}');
  }
}

void main() {
  for (final kode in const ['BBCA', 'CBRE', 'COCO']) {
    group('penyusun prompt $kode', () {
      final contoh = teksPrompt(kode).split('\n');
      final hasil = susunPromptB(_data(kode)).split('\n');

      test('jumlah baris dan urutan bagian sama dengan contoh', () {
        expect(hasil.length, contoh.length);
        expect(_bagian(hasil.join('\n')), _bagian(contoh.join('\n')));
      });

      test('semua baris sama; kolom bergantung riwayat dalam toleransi', () {
        final beda = <String>[];
        final maks = List<double>.filled(12, 0);
        _cocokDenganToleransi(contoh, hasil, beda, maks);
        expect(beda, isEmpty, reason: beda.join('\n'));
        // ignore: avoid_print
        print(
          '[$kode] selisih maks MACD ${maks[4]}, signal ${maks[5]}, '
          'hist ${maks[6]}, RSI ${maks[7]}, StochK ${maks[8]}, '
          'StochD ${maks[9]}, VMA ${maks[11]}',
        );
      });

      test('tanpa baris baru di akhir', () {
        expect(susunPromptB(_data(kode)).endsWith('\n'), isFalse);
      });
    });
  }

  group('bagian yang tidak ada ditulis "-"', () {
    test('tanpa ML dan tanpa broker', () {
      final d = DataPromptB(kode: 'bbca', bar: barDariPrompt('BBCA'));
      final t = susunPromptB(d);
      expect(
        t,
        contains('# Data analisa swing BBCA (IDX), tanggal acuan 2026-12-14'),
      );
      expect(
        t,
        contains(
          '- Tidak ada skor ML untuk tanggal acuan: -. Jangan menilai dari ML.',
        ),
      );
      expect(
        t,
        contains(
          '## Broker summary 7D (Stockbit, 8–14 Des 2026, board regular, basis net)\n'
          '- Tidak ada data broker untuk saham ini: -. '
          'Jangan menilai akumulasi atau distribusi.',
        ),
      );
    });

    test(
      'ML dari tanggal lain dan broker yang tidak berakhir di acuan dibuang',
      () {
        final asli = _data('BBCA');
        final d = DataPromptB(
          kode: 'BBCA',
          bar: asli.bar,
          ml: PrediksiMlB(
            modelVersion: _modelMl,
            tanggal: _d(2026, 12, 11),
            probUp: 0.3,
          ),
          broker: RingkasanBrokerB(
            tanggalMulai: _d(2026, 12, 4),
            tanggalAkhir: _d(2026, 12, 10),
            semuaInvestor: const {},
            asing: const {},
          ),
        );
        final t = susunPromptB(d);
        expect(t, contains('Tidak ada skor ML untuk tanggal acuan'));
        expect(t, contains('Tidak ada data broker untuk saham ini'));
        expect(t, isNot(contains('prob_up 0,3000')));
      },
    );

    test('bar kurang dari 120 dan kurang dari 60: indikator belum ada "-"', () {
      final bar = barDariPrompt('BBCA').sublist(100); // 20 bar
      final t = susunPromptB(DataPromptB(kode: 'BBCA', bar: bar));
      expect(t, contains('## Harga harian 20 bar terakhir'));
      // MA50 belum ada.
      expect(t, contains('MA50 -.'));
      expect(t, contains('120 bar: - / -.'));
      expect(t, contains('60 bar: - / -.'));
      expect(t, isNot(contains('NaN')));
    });

    test('bar kosong melempar ArgumentError', () {
      expect(
        () => susunPromptB(const DataPromptB(kode: 'BBCA', bar: [])),
        throwsArgumentError,
      );
    });

    test('nol sungguhan ditulis 0, bukan "-" (broker CBRE asing)', () {
      final t = susunPromptB(_data('CBRE'));
      expect(t, contains('ritel: net beli 0 lot, net jual 0 lot (selisih 0)'));
    });
  });

  group('agregasi broker', () {
    test('menjumlah beli dan jual per kelompok, asing terpisah', () {
      final a = agregasiBrokerB(const [
        BarisBrokerB(
          kelompok: KelompokBrokerB.bigPlayer,
          sisi: SisiBrokerB.beli,
          lot: 100,
          asing: true,
        ),
        BarisBrokerB(
          kelompok: KelompokBrokerB.bigPlayer,
          sisi: SisiBrokerB.beli,
          lot: 50,
          asing: false,
        ),
        BarisBrokerB(
          kelompok: KelompokBrokerB.bigPlayer,
          sisi: SisiBrokerB.jual,
          lot: 30,
        ),
        BarisBrokerB(
          kelompok: KelompokBrokerB.ritel,
          sisi: SisiBrokerB.jual,
          lot: null,
        ),
      ]);
      final big = a.semuaInvestor[KelompokBrokerB.bigPlayer]!;
      expect(big.netBeliLot, 150);
      expect(big.netJualLot, 30);
      expect(big.selisih, 120);
      final bigAsing = a.asing[KelompokBrokerB.bigPlayer]!;
      expect(bigAsing.netBeliLot, 100);
      // baris tanpa tanda asing tidak masuk total asing.
      expect(bigAsing.netJualLot, 0);
      // kelompok tanpa baris sama sekali = 0 sungguhan karena batch ada.
      final belum = a.semuaInvestor[KelompokBrokerB.belumDiklasifikasi]!;
      expect(belum.netBeliLot, 0);
      expect(belum.netJualLot, 0);
      // baris dengan lot null membuat total sisi itu null ("-"), bukan 0.
      final ritel = a.semuaInvestor[KelompokBrokerB.ritel]!;
      expect(ritel.netBeliLot, 0);
      expect(ritel.netJualLot, isNull);
      expect(ritel.selisih, isNull);
    });

    test(
      'lot null atau tidak finite membuat total sisi itu null, bukan parsial',
      () {
        final a = agregasiBrokerB(const [
          BarisBrokerB(
            kelompok: KelompokBrokerB.bigPlayer,
            sisi: SisiBrokerB.beli,
            lot: 100,
            asing: true,
          ),
          BarisBrokerB(
            kelompok: KelompokBrokerB.bigPlayer,
            sisi: SisiBrokerB.beli,
            lot: null,
            asing: true,
          ),
          BarisBrokerB(
            kelompok: KelompokBrokerB.ritel,
            sisi: SisiBrokerB.jual,
            lot: 40,
            asing: false,
          ),
          BarisBrokerB(
            kelompok: KelompokBrokerB.ritel,
            sisi: SisiBrokerB.jual,
            lot: double.nan,
            asing: false,
          ),
        ]);
        final big = a.semuaInvestor[KelompokBrokerB.bigPlayer]!;
        expect(big.netBeliLot, isNull);
        expect(big.netJualLot, 0);
        expect(a.asing[KelompokBrokerB.bigPlayer]!.netBeliLot, isNull);
        expect(a.semuaInvestor[KelompokBrokerB.ritel]!.netJualLot, isNull);
        // baris asing=false dengan lot rusak tidak mengganggu total asing.
        expect(a.asing[KelompokBrokerB.ritel]!.netJualLot, 0);
      },
    );

    test(
      'asing seluruhnya null bila tidak ada satu pun baris asing diketahui',
      () {
        final a = agregasiBrokerB(const [
          BarisBrokerB(
            kelompok: KelompokBrokerB.bigPlayer,
            sisi: SisiBrokerB.beli,
            lot: 100,
          ),
          BarisBrokerB(
            kelompok: KelompokBrokerB.ritel,
            sisi: SisiBrokerB.jual,
            lot: 30,
          ),
        ]);
        expect(a.semuaInvestor[KelompokBrokerB.bigPlayer]!.netBeliLot, 100);
        for (final k in KelompokBrokerB.values) {
          expect(a.asing[k]!.netBeliLot, isNull, reason: '$k');
          expect(a.asing[k]!.netJualLot, isNull, reason: '$k');
        }
      },
    );

    test('kolom asing hanya null: tampil "-" di prompt, selisih "-"', () {
      final a = agregasiBrokerB(const [
        BarisBrokerB(
          kelompok: KelompokBrokerB.bigPlayer,
          sisi: SisiBrokerB.beli,
          lot: 100,
          asing: null,
        ),
      ]);
      final t = susunPromptB(
        DataPromptB(
          kode: 'BBCA',
          bar: barDariPrompt('BBCA'),
          broker: _broker(semua: a.semuaInvestor, asing: a.asing),
        ),
      );
      expect(
        t,
        contains(
          '- Asing: big player: net beli -, net jual - (selisih -); '
          'ritel: net beli -, net jual - (selisih -); '
          'belum diklasifikasi: net beli -, net jual - (selisih -).',
        ),
      );
      expect(t, contains('- Semua investor: big player: net beli 100 lot, '));
    });

    test('ada baris asing diketahui: kelompok tanpa baris asing tetap 0', () {
      final a = agregasiBrokerB(const [
        BarisBrokerB(
          kelompok: KelompokBrokerB.bigPlayer,
          sisi: SisiBrokerB.beli,
          lot: 100,
          asing: true,
        ),
        BarisBrokerB(
          kelompok: KelompokBrokerB.ritel,
          sisi: SisiBrokerB.beli,
          lot: 7,
          asing: false,
        ),
      ]);
      expect(a.asing[KelompokBrokerB.bigPlayer]!.netBeliLot, 100);
      expect(a.asing[KelompokBrokerB.bigPlayer]!.netJualLot, 0);
      expect(a.asing[KelompokBrokerB.ritel]!.netBeliLot, 0);
      expect(a.asing[KelompokBrokerB.belumDiklasifikasi]!.netJualLot, 0);
    });

    test('selisih null bila salah satu sisi tidak ada', () {
      expect(const NetBrokerB(netBeliLot: 5).selisih, isNull);
    });
  });

  // Contoh v2: data contoh v1 ditambah level dan pola (dihitung dari 120 bar
  // contoh) serta berita karangan uji (bukan berita sungguhan).
  for (final kode in const ['BBCA', 'CBRE', 'COCO']) {
    group('penyusun prompt v2 $kode', () {
      final dasar = _data(kode);
      final tanggal = urutkanBarB(dasar.bar).last.tanggal;
      final teknikal = teknikalAnalisaB(
        kode,
        _mentah(kode, dasar.bar),
        tanggal,
      );
      final berita = _beritaKarangan(kode, tanggal);
      final hasil = susunPromptB(
        DataPromptB(
          kode: kode,
          bar: dasar.bar,
          ml: dasar.ml,
          broker: dasar.broker,
          teknikal: teknikal,
          berita: berita,
        ),
      );

      test('sama persis dengan berkas contoh v2', () {
        final contoh = File('test/fixtures/analisa_b_v2/prompt_$kode.txt')
            .readAsStringSync()
            .replaceAll('\r\n', '\n');
        expect(hasil.split('\n'), contoh.split('\n'));
      });

      test('tanpa kedua bagian sama dengan prompt v1', () {
        final tutup = hitungIndikatorAnalisaB(dasar.bar).acuan.tutup;
        final tanpa = hasil
            .replaceFirst('${bagianTeknikalB(teknikal, tutup: tutup)}\n', '')
            .replaceFirst('${bagianBeritaB(berita)}\n', '')
            .replaceFirst(
              '- Fundamental: tidak dipakai.',
              '- Berita: dimatikan, tidak dipakai. Fundamental: tidak dipakai.',
            );
        expect(tanpa, susunPromptB(dasar));
      });
    });
  }
}

List<PriceBar> _mentah(String kode, List<BarHargaB> bar) => [
  for (final b in bar)
    PriceBar(
      ticker: kode,
      tradeDate: b.tanggal,
      open: b.buka,
      high: b.tinggi,
      low: b.rendah,
      close: b.tutup,
      volume: b.volumeLembar?.round(),
    ),
];

BeritaPromptB _beritaKarangan(String kode, DateTime tanggal) {
  NewsItem butir(String id, String judul, SentimenLabel label) => NewsItem(
    id: id,
    url: 'https://contoh.invalid/$id',
    title: judul,
    source: 'CNBC Indonesia',
    publishedAt: DateTime.utc(tanggal.year, tanggal.month, tanggal.day, 3),
    label: label,
  );
  return susunBeritaB(
    kode: kode,
    tanggalAcuan: tanggal,
    beritaSaham: [
      butir('s1', 'Judul karangan uji tentang $kode', SentimenLabel.positif),
    ],
    beritaIhsg: [
      butir('i1', 'Judul karangan uji tentang pasar', SentimenLabel.netral),
    ],
  );
}
