import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/broker/kategori_broker.dart';
import 'package:zystock/core/broker/perhatian.dart';
import 'package:zystock/core/pemindai/jenuh_bawah.dart';
import 'package:zystock/core/pemindai/sinyal.dart';
import 'package:zystock/core/saham/bar_saham.dart';
import 'package:zystock/data/models/kondisi_jenuh_harian.dart';

const _a = ArahKategori.akumulasi;
const _d = ArahKategori.distribusi;
const _o = ArahKategori.kosong;

KategoriKelompok _k(ArahKategori d7, ArahKategori m1, ArahKategori m3) =>
    KategoriKelompok(d7: d7, m1: m1, m3: m3);

void main() {
  group('DD41 saham halaman saham', () {
    test('saham terpilih dipakai apa adanya', () {
      expect(
        sahamHalaman(terpilih: 'BBCA', terakhir: 'ADRO', pertama: 'AALI'),
        'BBCA',
      );
    });

    test('IHSG diganti saham terakhir yang dibuka', () {
      expect(
        sahamHalaman(terpilih: '^JKSE', terakhir: 'ADRO', pertama: 'AALI'),
        'ADRO',
      );
    });

    test('tanpa saham terakhir: saham pertama di daftar', () {
      expect(sahamHalaman(terpilih: '^JKSE', pertama: 'AALI'), 'AALI');
    });

    test('tanpa keduanya: null, bukan IHSG', () {
      expect(sahamHalaman(terpilih: '^JKSE'), isNull);
      expect(
        sahamHalaman(terpilih: '^JKSE', terakhir: '^JKSE', pertama: '^JKSE'),
        isNull,
      );
    });
  });

  group('DD33 sel Sinyal', () {
    SinyalSaham s(LabelSinyal l, int skor) =>
        SinyalSaham(label: l, skor: skor, maks: 8);

    test('naik, netral, turun', () {
      final naik = selSinyal(s(LabelSinyal.naik, 5));
      expect(naik.tag, '↗ NAIK +5/8');
      expect(naik.nada, NadaSel.naik);
      final netral = selSinyal(s(LabelSinyal.netral, 0));
      expect(netral.tag, '→ NETRAL 0/8');
      expect(netral.nada, NadaSel.netral);
      final turun = selSinyal(s(LabelSinyal.turun, -4));
      expect(turun.tag, '↘ TURUN −4/8');
      expect(turun.nada, NadaSel.turun);
    });

    test('tidak ada atau belum terhitung: tanpa tag (tampil "-")', () {
      expect(selSinyal(null).tag, isNull);
      expect(selSinyal(const SinyalSaham()).tag, isNull);
    });
  });

  group('DD34 sel Big player dan Ritel', () {
    test('tiga rentang sama', () {
      final s = selKelompok(_k(_a, _a, _a), adaB: true);
      expect(s.tag, '▲ AKUM 7D·1M·3M');
      expect(s.nada, NadaSel.naik);
      expect(s.keterangan, isNull);
      // DD36: 3M dikurangi dulu, lalu 1M.
      expect(s.tagRingkas, ['▲ AKUM 7D·1M', '▲ AKUM 7D']);
    });

    test('distribusi', () {
      final s = selKelompok(_k(_d, _d, _d), adaB: true);
      expect(s.tag, '▼ DIST 7D·1M·3M');
      expect(s.nada, NadaSel.turun);
    });

    test('7D berbeda dari 1M: belum konsisten, warna netral', () {
      final s = selKelompok(_k(_a, _d, _d), adaB: true);
      expect(s.tag, '▲ AKUM 7D | ▼ DIST 1M·3M');
      expect(s.nada, NadaSel.netral);
      expect(s.keterangan, 'belum konsisten');
    });

    test('hanya 3M yang berbeda: tetap konsisten', () {
      final s = selKelompok(_k(_a, _a, _d), adaB: true);
      expect(s.nada, NadaSel.naik);
      expect(s.keterangan, isNull);
    });

    test('bukan saham B', () {
      final s = selKelompok(_k(_a, _a, _a), adaB: false);
      expect(s.tag, isNull);
      expect(s.keterangan, 'bukan saham B');
    });

    test('tanda B tidak diketahui: "-" tanpa keterangan', () {
      final s = selKelompok(null, adaB: null);
      expect(s.tag, isNull);
      expect(s.keterangan, isNull);
    });

    test('saham B tanpa data kategori: "-"', () {
      expect(selKelompok(null, adaB: true).tag, isNull);
      final kosong = selKelompok(KategoriKelompok.kosong, adaB: true);
      expect(kosong.tag, isNull);
      expect(kosong.keterangan, isNull);
    });

    test('pengurangan rentang tidak pernah menghasilkan "-"', () {
      final s = selKelompok(_k(_o, _a, _a), adaB: true);
      expect(s.tag, '▲ AKUM 1M·3M');
      expect(s.tagRingkas, ['▲ AKUM 1M']);
      expect(s.keterangan, 'belum konsisten');
    });
  });

  group('DD34 sel Jenuh bawah', () {
    KondisiJenuhHarian j(KondisiJenuh? k, {int? umur}) => KondisiJenuhHarian(
      kode: 'BBCA',
      terhitung: true,
      tanggal: DateTime(2026, 12, 23),
      kondisi: k,
      umurBar: umur,
    );

    test('empat keadaan', () {
      for (final k in KondisiJenuh.values) {
        final s = selJenuh(j(k, umur: 0));
        expect(s.kondisi, k);
        expect(s.tag, k.kata);
        expect(s.keterangan, 'hari ini');
      }
      final tanpa = selJenuh(j(null));
      expect(tanpa.tag, isNull);
      expect(tanpa.keterangan, 'tidak dalam kondisi ini');
    });

    test('n hari lalu', () {
      expect(
        selJenuh(j(KondisiJenuh.pantau, umur: 3)).keterangan,
        '3 hari lalu',
      );
    });

    test('data basi: tanggalnya, bukan "hari ini"', () {
      final s = selJenuh(
        j(KondisiJenuh.pantau, umur: 0),
        acuan: DateTime(2026, 12, 28),
      );
      expect(s.keterangan, '23 Des');
    });

    test(
      'belum dihitung: "-" tanpa keterangan (bukan "tidak dalam kondisi")',
      () {
        final s = selJenuh(null);
        expect(s.tag, isNull);
        expect(s.keterangan, isNull);
      },
    );

    test('umur tidak diketahui: tanpa keterangan', () {
      expect(selJenuh(j(KondisiJenuh.batal)).keterangan, isNull);
    });
  });

  group('DD34 sel Perhatian', () {
    const big = AlasanPerhatian(JenisAlasan.big, 'BIG ▲');
    const ubah = AlasanPerhatian(JenisAlasan.ubahHarian, 'UBAH ▼ ≥4%');
    const stoch = AlasanPerhatian(JenisAlasan.stochRsi, 'STOCH RSI >95');

    test('tanpa alasan', () {
      final s = selPerhatian(const []);
      expect(s.tag, isNull);
      expect(s.keterangan, 'tidak ada alasan');
    });

    test('satu alasan', () {
      final s = selPerhatian(const [big]);
      expect(s.tag, 'Big ▲');
      expect(s.nada, NadaSel.peringatan);
      expect(s.keterangan, isNull);
    });

    test('tiga alasan: yang pertama lalu "+2 alasan"', () {
      final s = selPerhatian(const [stoch, ubah, big]);
      expect(s.tag, 'Stoch RSI >95');
      expect(s.keterangan, '+2 alasan');
    });

    test('tidak ada data saham: "-" tanpa keterangan', () {
      final s = selPerhatian(null);
      expect(s.tag, isNull);
      expect(s.keterangan, isNull);
    });

    test('alasan ditulis seperti kalimat; token tak dikenal apa adanya', () {
      expect(
        [
          for (final a in const [
            big,
            AlasanPerhatian(JenisAlasan.ritel, 'RITEL ▼'),
            stoch,
            ubah,
            AlasanPerhatian(JenisAlasan.lain, 'token_baru'),
          ])
            teksAlasanKalimat(a),
        ],
        ['Big ▲', 'Ritel ▼', 'Stoch RSI >95', 'Ubah ▼ ≥4%', 'token_baru'],
      );
    });
  });

  group('DD36 lebar sel', () {
    const bobot = [1.0, 2.0, 1.0];

    test('cukup lebar: menurut bobot', () {
      expect(bagiLebarSel(400, bobot, const [10, 10, 10]), [100, 200, 100]);
    });

    test('sel yang tag-nya tidak muat diberi lebar terkecilnya', () {
      final l = bagiLebarSel(400, bobot, const [10, 10, 160]);
      expect(l[2], 160);
      expect(l[0], closeTo(80, 0.001));
      expect(l[1], closeTo(160, 0.001));
      expect(l.reduce((a, b) => a + b), closeTo(400, 0.001));
    });

    test('semua minimum melebihi tempat: dibagi menurut minimum', () {
      final l = bagiLebarSel(100, bobot, const [100, 200, 100]);
      expect(l, [25, 50, 25]);
    });
  });

  group('DD36 susunSel: keterangan habis dulu, baru rentang', () {
    // Enam sel disederhanakan menjadi tiga, bobot sama, tepi 10.
    const bobot = [1.0, 1.0, 1.0];
    const sel = [
      UkuranSel(nama: 40, tag: 100, ringkas: [70, 40], catatan: 80),
      UkuranSel(nama: 40, tag: 60, catatan: 90),
      UkuranSel(nama: 40, tag: 60, catatan: 40, wajib: true),
    ];
    List<(int, bool)> pilihan(double total) => [
      for (final p in susunSel(total, bobot, sel, tepi: 10).pilihan)
        (p.tag, p.catatan),
    ];

    test('semua muat: rentang penuh dan semua keterangan', () {
      expect(pilihan(600), [(0, true), (0, true), (0, true)]);
      expect(susunSel(600, bobot, sel, tepi: 10).lebar, [200, 200, 200]);
    });

    test('keterangan dikurangi hanya sebanyak perlu, kiri didahulukan', () {
      // Penuh: 190 + 160 + 110 = 460.
      expect(pilihan(450), [(0, true), (0, false), (0, true)]);
    });

    test('rentang dipendekkan: keterangan pilihan hilang di semua sel', () {
      // Tag penuh + wajib: 110 + 70 + 110 = 290.
      expect(pilihan(260), [(1, false), (0, false), (0, true)]);
      expect(pilihan(230), [(2, false), (0, false), (0, true)]);
    });

    test('paling sempit: keterangan wajib pun dilepas, tag tetap', () {
      expect(pilihan(180), [(2, false), (0, false), (0, false)]);
      final lebar = susunSel(180, bobot, sel, tepi: 10).lebar;
      expect(lebar.fold<double>(0, (a, b) => a + b), closeTo(180, 0.001));
    });
  });
}
