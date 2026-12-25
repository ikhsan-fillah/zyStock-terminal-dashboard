import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/format/format_angka.dart';
import 'package:zystock/core/pemindai/jenuh_bawah.dart';
import 'package:zystock/core/status/freshness_status.dart';
import 'package:zystock/features/detail/jenuh_bawah/model_tab_jenuh.dart';

import 'bantu_jenuh.dart';

const _nilaiKosong = NilaiJenuh(
  tutup: 100,
  stochK: null,
  hist: null,
  hist1: null,
  hist2: null,
  hn: null,
  p10: null,
  supportCalon: null,
  highSebelum: null,
  volume: null,
  volumeRata: null,
);

/// Satu hari buatan ke-[i].
HariJenuh _hari(
  int i,
  KondisiJenuh? kondisi, {
  int? umur,
  double tutup = 100,
  double? support,
  NilaiJenuh nilai = _nilaiKosong,
}) => HariJenuh(
  tanggal: DateTime.utc(2026).add(Duration(days: i)),
  tutup: tutup,
  kondisi: kondisi,
  mulai: kondisi == null
      ? null
      : DateTime.utc(2026).add(Duration(days: i - (umur ?? 0))),
  umurBar: kondisi == null ? null : (umur ?? 0),
  support: support,
  tanggalPantau: null,
  syaratPantau: const SyaratPantau(
    stoch: false,
    histogram: false,
    support: false,
  ),
  syaratBerbalik: const SyaratBerbalik(
    momentum: false,
    harga: false,
    volume: false,
  ),
  nilai: nilai,
  nilaiPantau: null,
  nilaiBerbalik: nilai,
  nilaiRata20: null,
);

HasilJenuh _hasil(List<HariJenuh> hari, {int jumlahBar = 500}) =>
    HasilJenuh(jumlahBar: jumlahBar, alasan: null, hari: hari);

void main() {
  group('JB12: teks sejak', () {
    String s(KondisiJenuh? k, int umur, {bool basi = false}) =>
        teksSejakJenuh(_hari(10, k, umur: umur), basi: basi);

    test('Pantau: hari ke-n dari 5', () {
      expect(s(KondisiJenuh.pantau, 0), 'mulai hari ini');
      expect(s(KondisiJenuh.pantau, 2), 'hari ke-2 dari 5');
      expect(s(KondisiJenuh.pantau, 5), 'hari ke-5 dari 5');
    });

    test('Pantau diperbarui', () {
      final h = _hari(10, KondisiJenuh.pantau, umur: 0);
      expect(
        teksSejakJenuh(h, basi: false, diperbarui: true),
        'diperbarui hari ini',
      );
      final dulu = _hari(9, KondisiJenuh.pantau, umur: 0);
      expect(pantauDiperbarui(_hasil([dulu, h])), isTrue);
      expect(pantauDiperbarui(_hasil([_hari(9, null), h])), isFalse);
      expect(pantauDiperbarui(_hasil([h])), isFalse);
      final lama = _hari(10, KondisiJenuh.pantau, umur: 2);
      expect(pantauDiperbarui(_hasil([dulu, lama])), isFalse);
    });

    test('Berbalik dan Batal', () {
      expect(s(KondisiJenuh.berbalik, 0), 'mulai hari ini');
      expect(s(KondisiJenuh.berbalik, 3), 'sejak 3 hari bursa lalu');
      expect(s(KondisiJenuh.batal, 0), 'mulai hari ini');
    });

    test('data basi: tanggal, bukan "hari ini"', () {
      expect(s(KondisiJenuh.pantau, 0, basi: true), 'mulai 11 Jan 2026');
    });

    test('tidak ada kondisi: kosong', () {
      expect(s(null, 0), '');
    });
  });

  test('JB12: kalimat arti', () {
    expect(
      artiKondisiJenuh(KondisiJenuh.pantau),
      'Harga jenuh bawah dan dekat support. Belum ada tanda berbalik.',
    );
    expect(
      artiKondisiJenuh(KondisiJenuh.berbalik),
      'Tekanan jual mereda dan harga menutup di atas high hari sebelumnya.',
    );
    expect(
      artiKondisiJenuh(KondisiJenuh.batal),
      'Harga menutup di bawah support. Hitungan mulai lagi dari awal.',
    );
    expect(
      artiKondisiJenuh(null),
      'Syarat Pantau belum terpenuhi, atau masa berlakunya sudah lewat.',
    );
  });

  group('JB12: riwayat 60 hari bursa', () {
    test('hari berurutan sama digabung, terbaru dulu, dari hari pertama', () {
      final r = riwayatJenuh([
        _hari(0, null),
        _hari(1, KondisiJenuh.pantau, tutup: 101, support: 99),
        _hari(2, KondisiJenuh.pantau, tutup: 102, support: 98),
        _hari(3, null),
        _hari(4, KondisiJenuh.pantau, tutup: 103, support: 97),
        _hari(5, KondisiJenuh.berbalik, tutup: 104, support: 97),
      ]);
      expect(r, [
        (
          mulai: DateTime.utc(2026, 1, 6),
          kondisi: KondisiJenuh.berbalik,
          lama: 1,
          tutup: 104.0,
          support: 97.0,
        ),
        (
          mulai: DateTime.utc(2026, 1, 5),
          kondisi: KondisiJenuh.pantau,
          lama: 1,
          tutup: 103.0,
          support: 97.0,
        ),
        (
          mulai: DateTime.utc(2026, 1, 2),
          kondisi: KondisiJenuh.pantau,
          lama: 2,
          tutup: 101.0,
          support: 99.0,
        ),
      ]);
    });

    test('hanya kelompok yang menyentuh 60 hari terakhir', () {
      final hari = [
        for (var i = 0; i < 100; i++)
          _hari(
            i,
            // Hari 10 sepenuhnya di luar; 38..41 melintasi batas (40).
            i == 10 || (i >= 38 && i <= 41) ? KondisiJenuh.pantau : null,
            tutup: i.toDouble(),
          ),
      ];
      final r = riwayatJenuh(hari);
      expect(r, hasLength(1));
      expect(r.single.lama, 4);
      expect(r.single.tutup, 38, reason: 'diambil dari hari pertama');
    });

    test('tanpa kondisi: daftar kosong', () {
      expect(riwayatJenuh([_hari(0, null)]), isEmpty);
    });
  });

  group('JB12: kelompok syarat', () {
    List<String> teks(KelompokSyarat k) => [
      for (final b in k.baris)
        '${b.terpenuhi ? '✓' : '–'} ${b.judul} | ${b.ambang} | ${b.nilai}',
    ];

    test('Pantau: nilai hari Pantau, "terpenuhi <tanggal>"', () {
      final h = hitungJenuhBawah(barBerakhir('GOTO', KondisiJenuh.pantau))
          .terakhir!;
      final g = kelompokSyaratJenuh('GOTO', h, basi: false);
      expect([for (final k in g) k.judul], ['Pantau', 'Berbalik']);
      expect(g[0].keterangan, startsWith('terpenuhi '));
      expect(g[0].keterangan, 'terpenuhi ${h.tanggalPantau!.day} Des 2026');
      expect(g[0].baris.every((b) => b.terpenuhi), isTrue);
      expect(g[0].baris[0].judul, 'StochRSI %K jenuh bawah');
      expect(g[0].baris[0].ambang, 'di bawah 20');
      expect(g[0].baris[0].nilai, formatDesimal(h.nilaiPantau!.stochK, 1));
      expect(g[0].baris[1].judul, 'Histogram MACD merah dalam');
      expect(g[0].baris[1].nilai, '${formatDesimal(h.nilaiPantau!.hn, 2)}%');
      expect(g[0].baris[2].judul, 'Tutup dekat support');
      expect(g[0].baris[2].ambang, '0 sampai 3% di atasnya');
      expect(g[1].keterangan, 'dihitung hari ini');
      expect(
        [for (final b in g[1].baris) b.judul],
        [
          'Histogram MACD membaik',
          'Tutup menembus high kemarin',
          'Volume di atas biasanya',
        ],
      );
      expect(g[1].baris[0].ambang, 'naik 2 hari berturut-turut');
      expect(g[1].baris[2].ambang, 'lebih dari 1,2 kali rata-rata 20 hari');
      expect(g[1].baris[2].nilai, endsWith(' kali'));
    });

    test('Berbalik: kedua kelompok dibekukan pada harinya, 3 dari 3', () {
      final hasil = hitungJenuhBawah(
        barBerakhir('ADRO', KondisiJenuh.berbalik, umur: 2),
      );
      final h = hasil.terakhir!;
      final g = kelompokSyaratJenuh('ADRO', h, basi: false);
      expect(g[1].keterangan, startsWith('terpenuhi '));
      expect(g[1].baris.every((b) => b.terpenuhi), isTrue);
      expect(g[0].keterangan, startsWith('terpenuhi '));
      final n = h.nilaiBerbalik;
      expect(
        g[1].baris[0].nilai,
        '${formatDesimal(n.hist2, 2)} → ${formatDesimal(n.hist1, 2)} → '
        '${formatDesimal(n.hist, 2)}',
      );
      expect(g[1].baris[1].nilai, formatHarga(n.tutup));
      expect(g[1].baris[1].ambang, 'di atas ${formatHarga(n.highSebelum)}');
      expect(
        g[1].baris[2].nilai,
        '${formatDesimal(n.volume! / n.volumeRata!, 2)} kali',
      );
      expect(n.tutup, isNot(h.tutup), reason: 'nilai hari berbalik');
    });

    test('data basi: "dihitung <tanggal>"', () {
      final h = hitungJenuhBawah(barContoh('BBRI')).terakhir!;
      final g = kelompokSyaratJenuh('BBRI', h, basi: true);
      expect(g[0].keterangan, 'dihitung 10 Des 2025');
      expect(g[1].keterangan, 'dihitung 10 Des 2025');
    });

    test('angka tidak ada: "-" dan belum terpenuhi', () {
      final g = kelompokSyaratJenuh('UJI', _hari(0, null), basi: false);
      expect(teks(g[0]), [
        '– StochRSI %K jenuh bawah | di bawah 20 | -',
        '– Histogram MACD merah dalam | - | -',
        '– Tutup dekat support | 0 sampai 3% di atasnya | -',
      ]);
      expect(teks(g[1]), [
        '– Histogram MACD membaik | naik 2 hari berturut-turut | -',
        '– Tutup menembus high kemarin | - | 100',
        '– Volume di atas biasanya | lebih dari 1,2 kali rata-rata 20 hari | -',
      ]);
    });

    test(
      'ambang histogram: p10 negatif disebut, selain itu "di bawah nol"',
      () {
        NilaiJenuh n(double p10) => NilaiJenuh(
          tutup: 100,
          stochK: 0,
          hist: -1,
          hist1: null,
          hist2: null,
          hn: -1,
          p10: p10,
          supportCalon: 100,
          highSebelum: 101,
          volume: 0,
          volumeRata: 10,
        );
        KelompokSyarat pantau(double p10) => kelompokSyaratJenuh(
          'UJI',
          _hari(0, null, nilai: n(p10)),
          basi: false,
        )[0];
        expect(
          pantau(-0.5).baris[1].ambang,
          'ambang saham ini −0,50% dari harga',
        );
        expect(pantau(0.2).baris[1].ambang, 'di bawah nol');
        // Nol sungguhan ditulis 0, bukan "-".
        expect(pantau(-0.5).baris[0].nilai, '0,0');
        expect(pantau(-0.5).baris[2].nilai, '0,0%');
      },
    );
  });

  group('JB20: status', () {
    final kini = DateTime.utc(2026, 12, 23);

    test('segar, basi, sebagian, kosong, dimatikan', () {
      final adro = hitungJenuhBawah(barContoh('ADRO'));
      expect(statusJenuh(adro, hariBursaTerakhir: kini), FreshnessStatus.segar);
      expect(
        statusJenuh(adro, hariBursaTerakhir: DateTime.utc(2026, 12, 28)),
        FreshnessStatus.basi,
      );
      // 300 bar: riwayat belum 60 hari.
      final pendek = hitungJenuhBawah(barContoh('ADRO').sublist(120));
      expect(pendek.hari.length, lessThan(60));
      expect(
        statusJenuh(pendek, hariBursaTerakhir: kini),
        FreshnessStatus.sebagian,
      );
      // Ada angka syarat yang tidak ada.
      expect(
        statusJenuh(
          _hasil([for (var i = 0; i < 70; i++) _hari(i, null)]),
          hariBursaTerakhir: DateTime.utc(2026, 3, 11),
        ),
        FreshnessStatus.sebagian,
      );
      expect(
        statusJenuh(
          hitungJenuhBawah(barContoh('ADRO').sublist(0, 120)),
          hariBursaTerakhir: kini,
        ),
        FreshnessStatus.kosong,
      );
      expect(
        statusJenuh(adro, hariBursaTerakhir: kini, dimatikan: true),
        FreshnessStatus.dimatikan,
      );
    });

    test('alasan kosong disebut', () {
      expect(
        teksBelumDihitung(hitungJenuhBawah(barContoh('ADRO').sublist(0, 120))),
        'Butuh 286 hari data, baru ada 120.',
      );
      expect(
        teksBelumDihitung(
          const HasilJenuh(
            jumlahBar: 400,
            alasan: AlasanBelumDihitung.lonjakanHarga,
            hari: [],
          ),
        ),
        'Ada perubahan tutup lebih dari 36% (atau tutup 0) dalam 25 hari '
        'bursa terakhir, kemungkinan aksi korporasi.',
      );
    });
  });
}
