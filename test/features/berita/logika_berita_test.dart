import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/status/freshness_status.dart';
import 'package:zystock/data/models/news_item.dart';
import 'package:zystock/data/repositories/berita_repository_contoh.dart';
import 'package:zystock/features/berita/logika_berita.dart';

NewsItem _b(
  String id, {
  DateTime? terbit,
  String? kode,
  SentimenLabel? label,
  String? source = 'Kontan',
  DateTime? ambil,
  List<String> tag = const [],
}) => NewsItem(
  id: id,
  url: 'https://contoh.invalid/$id',
  title: 'Judul $id',
  source: source,
  publishedAt: terbit,
  fetchedAt: ambil,
  kodeSaham: kode,
  kodeTag: tag,
  label: label,
);

// Acuan: Selasa 17 Nov 2026. Terbit 05:00 UTC = 12:00 WIB.
final _acuan = DateTime.utc(2026, 11, 17);
DateTime _t(int hari) => DateTime.utc(2026, 11, hari, 5);

void main() {
  group('label dan kode', () {
    test('tanpa label = belum dinilai, bukan netral', () {
      expect(labelEfektif(_b('a')), SentimenLabel.belumDinilai);
      expect(
        labelEfektif(_b('a', label: SentimenLabel.netral)),
        SentimenLabel.netral,
      );
    });

    test('kolom saham: "-" bila tanpa kode, IHSG untuk indeks', () {
      expect(kodeTampil(_b('a')), '-');
      expect(kodeTampil(_b('a', kode: '^JKSE')), 'IHSG');
      expect(kodeTampil(_b('a', kode: 'BBCA')), 'BBCA');
    });
  });

  group('SumberBerita (pemetaan lima penerbit)', () {
    test('lima penerbit dikenali dari nama persis di news_item.source', () {
      expect(SumberBerita.dariNama('CNBC Indonesia'), SumberBerita.cnbc);
      expect(SumberBerita.dariNama('Bloomberg Technoz'), SumberBerita.technoz);
      expect(SumberBerita.dariNama('IDX Channel'), SumberBerita.idxChannel);
      expect(
        SumberBerita.dariNama('IDN Financials'),
        SumberBerita.idnFinancials,
      );
      expect(SumberBerita.dariNama('Investor.id'), SumberBerita.investorId);
    });

    test('huruf besar-kecil dan spasi berlebih diabaikan', () {
      expect(SumberBerita.dariNama('  cnbc   INDONESIA '), SumberBerita.cnbc);
      expect(SumberBerita.dariNama('investor.ID'), SumberBerita.investorId);
    });

    test('sumber lain tidak salah kategori', () {
      for (final nama in [
        'Google News',
        'Kontan',
        'CNBC',
        'CNBC Indonesia Awards',
        'Bloomberg',
        'Technoz',
        'IDX',
        'investor daily',
        '',
        null,
      ]) {
        expect(SumberBerita.dariNama(nama), isNull, reason: '$nama');
        for (final s in SumberBerita.values.where(
          (s) => s != SumberBerita.semua,
        )) {
          expect(s.cocok(nama), isFalse, reason: '$nama vs ${s.label}');
        }
        expect(SumberBerita.semua.cocok(nama), isTrue, reason: '$nama');
      }
    });

    test('tiap penerbit hanya cocok dengan dirinya sendiri', () {
      const nama = {
        SumberBerita.cnbc: 'CNBC Indonesia',
        SumberBerita.technoz: 'Bloomberg Technoz',
        SumberBerita.idxChannel: 'IDX Channel',
        SumberBerita.idnFinancials: 'IDN Financials',
        SumberBerita.investorId: 'Investor.id',
      };
      nama.forEach((s, n) {
        for (final t in nama.keys) {
          expect(t.cocok(n), t == s, reason: '${t.label} vs $n');
        }
      });
    });
  });

  group('berita dengan beberapa tag', () {
    final semua = [
      _b('1', terbit: _t(17), kode: 'BBCA', tag: ['BBCA', '^JKSE']),
      _b('2', terbit: _t(17), kode: '^JKSE', tag: ['^JKSE']),
      _b('3', terbit: _t(17), kode: 'TLKM', tag: ['TLKM']),
    ];
    List<String> ids(FilterBerita f) => [
      for (final b in saringBerita(
        semua,
        f,
        acuan: _acuan,
        watchlist: const {'BBCA'},
      ))
        b.id,
    ];

    test('filter IHSG mencakup berita bertag saham dan IHSG', () {
      expect(ids(const FilterBerita(saham: FilterSaham.ihsg)), ['1', '2']);
    });

    test('filter saham memakai semua tag; kode tampilan tetap saham', () {
      expect(ids(const FilterBerita(saham: FilterSaham.untuk('BBCA'))), ['1']);
      expect(ids(const FilterBerita(saham: FilterSaham.untuk('^JKSE'))), [
        '1',
        '2',
      ]);
      expect(kodeTampil(semua[0]), 'BBCA');
      expect(kodeTampil(semua[1]), 'IHSG');
    });

    test('kode lain: ada tag di luar IHSG dan watchlist', () {
      expect(ids(const FilterBerita(saham: FilterSaham.kodeLain)), ['3']);
    });

    test('beritaPanel menyertakan berita yang menyebut kode lewat tag', () {
      expect(beritaPanel(semua, '^JKSE', acuan: _acuan).map((b) => b.id), [
        '1',
        '2',
      ]);
    });
  });

  group('saringBerita', () {
    final semua = [
      _b('1', terbit: _t(17), kode: '^JKSE', label: SentimenLabel.positif),
      _b(
        '2',
        terbit: _t(17),
        kode: 'BBCA',
        label: SentimenLabel.negatif,
        source: 'CNBC Indonesia',
      ),
      _b('3', terbit: _t(16), kode: 'TLKM'),
      _b('4', terbit: _t(16)),
      _b('5', terbit: _t(6), kode: 'BBCA', label: SentimenLabel.netral),
      _b('6'),
    ];
    List<String> ids(FilterBerita f) => [
      for (final b in saringBerita(
        semua,
        f,
        acuan: _acuan,
        watchlist: const {'BBCA'},
      ))
        b.id,
    ];

    test('periode dalam hari bursa; berita tanpa waktu terbit tidak lolos', () {
      expect(ids(const FilterBerita(periode: PeriodeBerita.h1)), ['1', '2']);
      expect(ids(const FilterBerita(periode: PeriodeBerita.h3)), [
        '1',
        '2',
        '3',
        '4',
      ]);
      // 5 hari bursa (= masa simpan di database) sampai Rabu 11 Nov: berita
      // 6 Nov keluar. Bawaan filter = periode terpanjang.
      expect(ids(const FilterBerita()), ['1', '2', '3', '4']);
      expect(ids(const FilterBerita(periode: PeriodeBerita.h5)), [
        '1',
        '2',
        '3',
        '4',
      ]);
    });

    test(
      'periode tidak melebihi masa simpan berita di database (5 hari bursa)',
      () {
        expect(hariBursaSimpanBerita, 5);
        expect(PeriodeBerita.values, [
          PeriodeBerita.h1,
          PeriodeBerita.h3,
          PeriodeBerita.h5,
        ]);
        expect(
          PeriodeBerita.values.every((p) => p.hari <= hariBursaSimpanBerita),
          isTrue,
        );
        expect(const FilterBerita().periode, PeriodeBerita.h5);
      },
    );

    test('saham: IHSG, satu kode, kode lain', () {
      expect(ids(const FilterBerita(saham: FilterSaham.ihsg)), ['1']);
      expect(ids(const FilterBerita(saham: FilterSaham.untuk('BBCA'))), ['2']);
      expect(ids(const FilterBerita(saham: FilterSaham.kodeLain)), ['3']);
    });

    test('sentimen "belum dinilai" mencakup berita tanpa label', () {
      expect(ids(const FilterBerita(sentimen: SentimenLabel.belumDinilai)), [
        '3',
        '4',
      ]);
      expect(ids(const FilterBerita(sentimen: SentimenLabel.netral)), isEmpty);
    });

    test('sumber: satu penerbit; "Semua" termasuk sumber tak dikenal', () {
      expect(ids(const FilterBerita(sumber: SumberBerita.cnbc)), ['2']);
      expect(ids(const FilterBerita(sumber: SumberBerita.technoz)), isEmpty);
      expect(ids(const FilterBerita()), ['1', '2', '3', '4']);
    });

    test('salin dapat mengatur sentimen kembali ke semua', () {
      const f = FilterBerita(sentimen: SentimenLabel.positif);
      expect(f.salin(sentimen: (nilai: null)).sentimen, isNull);
      expect(
        f.salin(periode: PeriodeBerita.h3).sentimen,
        SentimenLabel.positif,
      );
    });
  });

  group('hitungSentimen', () {
    test('hitungan, SEDIKIT bila kurang dari 5, KOSONG bila 0', () {
      expect(hitungSentimen(const []).kosong, isTrue);
      expect(hitungSentimen(const []).sedikit, isFalse);
      final r = hitungSentimen([
        _b('1', label: SentimenLabel.positif),
        _b('2'),
        _b('3', label: SentimenLabel.netral),
      ]);
      expect((r.positif, r.negatif, r.netral, r.belumDinilai), (1, 0, 1, 1));
      expect(r.total, 3);
      expect(r.sedikit, isTrue);
      final lima = hitungSentimen([for (var i = 0; i < 5; i++) _b('$i')]);
      expect(lima.sedikit, isFalse);
    });
  });

  group('beritaPerHari', () {
    test('hari tanpa berita null (kosong), bukan 0', () {
      final hari = beritaPerHari(
        [
          _b('1', terbit: _t(17)),
          _b('2', terbit: _t(17)),
          _b('3', terbit: _t(13)),
        ],
        _acuan,
        hari: 3,
      );
      expect([for (final h in hari) h.tanggal.day], [13, 16, 17]);
      expect([for (final h in hari) h.jumlah], [1, null, 2]);
    });

    test('data contoh: tepat satu hari bursa kosong dalam 5 hari', () {
      final hari = beritaPerHari(BeritaRepositoryContoh.buat(), _acuan);
      expect(hari, hasLength(5));
      expect(hari.where((h) => h.jumlah == null), hasLength(1));
      expect(hari.where((h) => h.jumlah == 0), isEmpty);
    });
  });

  group('statusBerita', () {
    final segar = [
      _b('1', terbit: _t(17), ambil: DateTime.utc(2026, 11, 17, 6)),
    ];

    test('dimatikan menang atas data', () {
      expect(
        statusBerita(dinyalakan: false, semua: segar, acuan: _acuan),
        FreshnessStatus.dimatikan,
      );
    });

    test('menyala: kosong, segar, basi', () {
      expect(
        statusBerita(dinyalakan: true, semua: const [], acuan: _acuan),
        FreshnessStatus.kosong,
      );
      expect(
        statusBerita(dinyalakan: true, semua: segar, acuan: _acuan),
        FreshnessStatus.segar,
      );
      final lama = [
        _b('1', terbit: _t(10), ambil: DateTime.utc(2026, 11, 10, 6)),
      ];
      expect(
        statusBerita(dinyalakan: true, semua: lama, acuan: _acuan),
        FreshnessStatus.basi,
      );
      expect(
        statusBerita(dinyalakan: true, semua: [_b('1')], acuan: _acuan),
        FreshnessStatus.basi,
      );
    });
  });

  group('beritaPanel', () {
    test('5 terbaru untuk kode dalam 5 hari bursa', () {
      final semua = [
        for (var i = 0; i < 8; i++)
          _b('$i', terbit: DateTime.utc(2026, 11, 17, i), kode: 'BBCA'),
        _b('lain', terbit: _t(17), kode: 'TLKM'),
        _b('lama', terbit: _t(2), kode: 'BBCA'),
      ];
      final hasil = beritaPanel(semua, 'BBCA', acuan: _acuan);
      expect(hasil, hasLength(5));
      expect(hasil.first.id, '7');
      expect(beritaPanel(semua, 'ASII', acuan: _acuan), isEmpty);
    });

    test('data contoh: IHSG punya 5 berita', () {
      expect(
        beritaPanel(BeritaRepositoryContoh.buat(), '^JKSE', acuan: _acuan),
        hasLength(5),
      );
    });
  });

  group('format dan parameter', () {
    test('waktu terbit WIB', () {
      expect(formatTerbit(DateTime.utc(2026, 11, 17, 7, 5)), '17 Nov 14:05');
      expect(formatTerbit(null), '-');
      expect(
        formatTerbitLengkap(DateTime.utc(2026, 11, 17, 7, 5)),
        'Sel 17 Nov 2026 · 14:05 WIB',
      );
    });

    test('jam dan tanggal terbit WIB untuk kolom feed', () {
      final t = DateTime.utc(2026, 11, 17, 11, 39);
      expect(jamTerbit(t), '18:39');
      expect(tanggalTerbitSingkat(t), '17 Nov');
      expect(formatTerbitPratinjau(t), '17 Nov 2026 · 18:39 WIB');
      expect(jamTerbit(null), '-');
      expect(tanggalTerbitSingkat(null), '-');
    });

    test('bersihkanCuplikan: tag HTML dibuang, entitas diurai', () {
      expect(
        bersihkanCuplikan(
          '<a href="https://x.id/a?b=1" target="_blank">IHSG '
          'Rebound &amp; Naik</a>&nbsp;&nbsp;<font color="#6f6f6f">investor.id'
          '</font>',
        ),
        'IHSG Rebound & Naik investor.id',
      );
      expect(bersihkanCuplikan('Harga &#39;naik&#39;'), "Harga 'naik'");
      expect(bersihkanCuplikan('<br>  '), isNull);
      expect(bersihkanCuplikan(null), isNull);
    });

    test('filterDariParameter', () {
      expect(filterDariParameter(null), FilterSaham.semua);
      expect(filterDariParameter('  '), FilterSaham.semua);
      expect(filterDariParameter('bbca'), const FilterSaham.untuk('BBCA'));
      expect(filterDariParameter('^JKSE'), FilterSaham.ihsg);
      expect(filterDariParameter('ihsg'), FilterSaham.ihsg);
      expect(filterDariParameter('<script>'), FilterSaham.semua);
    });
  });

  group('hargaSekitarBerita', () {
    final bar = [
      for (var i = 0; i < 12; i++)
        (tanggal: DateTime.utc(2026, 11, 2 + i), tutup: 100.0 + i),
    ];

    test('tutup hari berita, perubahan sebelum dan 3 hari sesudahnya', () {
      final h = hargaSekitarBerita(bar, DateTime.utc(2026, 11, 6))!;
      expect(h.tanggalHariBursa, DateTime.utc(2026, 11, 6));
      expect(h.tutup[h.indeksBerita], 104);
      expect(h.perubahanHariBerita, closeTo(1 / 103 * 100, 1e-9));
      expect(h.perubahanSesudah, closeTo(3 / 104 * 100, 1e-9));
    });

    test('belum ada data sesudahnya: null, bukan 0', () {
      final h = hargaSekitarBerita(bar, DateTime.utc(2026, 11, 13))!;
      expect(h.perubahanSesudah, isNull);
    });

    test('sebelum bar pertama: null', () {
      expect(hargaSekitarBerita(bar, DateTime.utc(2026, 10, 1)), isNull);
    });
  });

  group('N7: nol vs tidak ada data, dinilai, CUAN', () {
    test(
      'hari tanpa berita: "-" bila tak diketahui, 0 bila tercatat diambil',
      () {
        final semua = [_b('a', terbit: _t(17), kode: 'BBCA')];
        // Bawaan: 5 hari bursa, sama dengan masa simpan.
        expect(beritaPerHariBedaNol(semua, _acuan), hasLength(5));
        final tanpaLog = beritaPerHariBedaNol(semua, _acuan, hari: 7);
        expect(tanpaLog, hasLength(7));
        expect(tanpaLog.last.jumlah, 1);
        expect(tanpaLog.first.jumlah, isNull);

        final hariAmbil = {for (final h in tanpaLog) h.tanggal};
        final denganLog = beritaPerHariBedaNol(
          semua,
          _acuan,
          hari: 7,
          hariDiambil: hariAmbil,
        );
        expect(denganLog.last.jumlah, 1);
        // Masa simpan 5 hari bursa: dua hari tertua sudah dihapus server, jadi
        // tetap "-" walau log mencatat pengambilan.
        expect(
          [for (final h in denganLog) h.jumlah],
          [null, null, 0, 0, 0, 0, 1],
        );
      },
    );

    test('n dari N dinilai; tanpa berita "-"', () {
      final r = hitungSentimen([
        _b('1', label: SentimenLabel.positif),
        _b('2', label: SentimenLabel.negatif),
        _b('3'),
      ]);
      expect(jumlahDinilai(r), 2);
      expect(teksDinilai(r), '2 dari 3 dinilai');
      expect(teksDinilai(hitungSentimen(const [])), '-');
    });

    test('CUAN: "cuan" huruf kecil bukan saham; "CUAN" utuh cocok', () {
      expect(judulMenyebutKode('Investor raup cuan besar', 'CUAN'), isFalse);
      expect(judulMenyebutKode('Cuan lagi di pasar', 'CUAN'), isFalse);
      expect(judulMenyebutKode('Saham CUAN naik 5%', 'CUAN'), isTrue);
      expect(judulMenyebutKode('CUANTUM rilis', 'CUAN'), isFalse);
    });

    test('CUAN: nama perusahaan cocok, huruf besar kecil dan Tbk. bebas', () {
      expect(
        judulMenyebutKode('Petrindo Jaya Kreasi Tbk. bagi dividen', 'CUAN'),
        isTrue,
      );
      expect(
        judulMenyebutKode('petrindo   jaya kreasi umumkan laba', 'CUAN'),
        isTrue,
      );
      expect(
        judulMenyebutKode('PETRINDO JAYA KREASI (CUAN) ekspansi', 'CUAN'),
        isTrue,
      );
    });

    test(
      'CUAN: nama sebagian atau kata gaul bersama nama lain tidak cocok',
      () {
        expect(judulMenyebutKode('Petrindo naik tipis', 'CUAN'), isFalse);
        expect(judulMenyebutKode('Jaya Kreasi Mandiri rilis', 'CUAN'), isFalse);
        expect(judulMenyebutKode('Cuan besar dari batu bara', 'CUAN'), isFalse);
      },
    );

    test('kode lain tidak ikut pencocokan nama', () {
      expect(judulMenyebutKode('Petrindo Jaya Kreasi naik', 'BBCA'), isFalse);
    });

    test('beritaPanel CUAN menyaring judul gaul dan batas 12', () {
      NewsItem c(String id, String judul) => NewsItem(
        id: id,
        url: 'https://contoh.invalid/$id',
        title: judul,
        publishedAt: DateTime.utc(2026, 11, 17, int.parse(id)),
        kodeSaham: 'CUAN',
      );
      final semua = [c('1', 'raup cuan'), c('2', 'CUAN umumkan dividen')];
      final hasil = beritaPanel(semua, 'CUAN', acuan: _acuan);
      expect(hasil.map((e) => e.id), ['2']);
      final banyak = [
        for (var i = 0; i < 15; i++)
          _b('$i', terbit: DateTime.utc(2026, 11, 17, i), kode: 'BBCA'),
      ];
      expect(
        beritaPanel(banyak, 'BBCA', acuan: _acuan, batas: 12),
        hasLength(12),
      );
    });
  });
}
