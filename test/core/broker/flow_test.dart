import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/broker/flow/label_flow.dart';
import 'package:zystock/core/broker/flow/pilihan_flow.dart';
import 'package:zystock/core/broker/flow/seri_flow.dart';
import 'package:zystock/core/broker/flow/sumbu_flow.dart';
import 'package:zystock/core/broker/top5_kelompok.dart';
import 'package:zystock/core/format/format_ringkas.dart';

const _grup = {
  'AK': KelompokBroker.big,
  'BK': KelompokBroker.big,
  'XL': KelompokBroker.ritel,
};

HariFlow _hari(int tgl, Map<String, double> net, {bool lengkap = true}) =>
    HariFlow(tanggal: DateTime(2026, 11, tgl), lengkap: lengkap, net: net);

SeriBrokerFlow _seri(List<HariFlow> hari) =>
    SeriBrokerFlow(hari: hari, grup: _grup);

/// Lima broker net beli dan tiga net jual.
final _banyak = _seri([
  _hari(2, {
    'AK': 500,
    'BK': 400,
    'CC': 300,
    'DD': 200,
    'EP': 100,
    'XL': -50,
    'YP': -900,
    'ZP': -700,
  }),
]);

void main() {
  group('net harian per broker', () {
    final seri = _seri([
      _hari(2, {'AK': 10, 'XL': -10}),
      _hari(3, {'XL': 5}),
      _hari(4, {'AK': 7}, lengkap: false),
      _hari(5, const {}, lengkap: false),
    ]);

    test('absen pada hari lengkap = 0; pada hari tidak lengkap = null', () {
      // Hari 3 AK absen dan lengkap: 0. Hari 4 AK muncul walau tidak lengkap.
      expect(seri.netBroker('AK'), [10, 0, 7, null]);
      expect(seri.netBroker('XL'), [-10, 5, null, null]);
    });

    test('kelompok pada hari tidak lengkap: anggota yang tertangkap saja', () {
      // Hari 4: AK (big) tertangkap, XL (ritel) tidak. Hari 5: tanpa data.
      expect(seri.netKelompok(KelompokBroker.big), [10, 0, 7, null]);
      expect(seri.netKelompok(KelompokBroker.ritel), [-10, 5, null, null]);
    });

    test('klasifikasi tidak terbaca: kelompok "-" (null), bukan 0', () {
      final tanpa = SeriBrokerFlow(hari: seri.hari);
      expect(tanpa.netKelompok(KelompokBroker.big), everyElement(isNull));
    });

    test('mulai dari hari berdata pertama; bolong sesudahnya tetap', () {
      final s = _seri([
        _hari(2, const {}, lengkap: false),
        _hari(3, const {}, lengkap: false),
        _hari(4, {'AK': 7}, lengkap: false),
        _hari(5, const {}, lengkap: false),
        _hari(6, {'AK': 1}),
      ]).mulaiBerdata();
      expect(s.hari.map((h) => h.tanggal.day), [4, 5, 6]);
      expect(kumulatif(s.netBroker('AK')), [7, null, 8]);
      final kosong = _seri([_hari(2, const {}, lengkap: false)]);
      expect(kosong.mulaiBerdata().hari, hasLength(1));
    });

    test('cakupan dan potong rentang', () {
      expect(seri.cakupan.terisi, 3);
      expect(seri.hariTidakPenuh, 1);
      expect(seri.cakupan.total, 4);
      expect(seri.terakhir(2).hari.map((h) => h.tanggal.day), [4, 5]);
      expect(seri.terakhir(15).hari, hasLength(4));
    });
  });

  group('kumulatif', () {
    test('titik pertama = net hari pertama', () {
      expect(kumulatif([5, 3, -10]), [5, 8, -2]);
    });

    test('hari null memutus garis, jumlah berlanjut sesudahnya', () {
      expect(kumulatif([5, null, 3]), [5, null, 8]);
      expect(kumulatif([null, 4]), [null, 4]);
    });

    test('netRentang: tanpa data = null, nol sungguhan = 0', () {
      expect(netRentang([null, null]), isNull);
      expect(netRentang(const []), isNull);
      expect(netRentang([5, null, -5]), 0);
    });
  });

  group('pilihan bawaan', () {
    test('Big, Ritel, 3 net beli terbesar, 2 net jual terbesar', () {
      final p = PilihanFlow.bawaan(_banyak);
      expect(p.garis.map((g) => g.nama), [
        'Big',
        'Ritel',
        'AK',
        'BK',
        'CC',
        'YP',
        'ZP',
      ]);
      // Kelompok berwarna tetap; broker mengisi palet berurutan.
      expect(p.garis.map((g) => g.warna), [null, null, 0, 1, 2, 3, 4]);
    });

    test('kurang dari 3 beli atau 2 jual: yang ada saja', () {
      final p = PilihanFlow.bawaan(
        _seri([
          _hari(2, {'CC': 100, 'XL': 0}),
        ]),
      );
      expect(p.garis.map((g) => g.nama), ['Big', 'Ritel', 'CC']);
    });

    test('net 0 tidak masuk akumulasi maupun distribusi', () {
      final p = peringkatFlow(
        _seri([
          _hari(2, {'CC': 5, 'DD': 0}),
          _hari(3, {'CC': -5}),
        ]),
      );
      expect(p.akumulasi, isEmpty);
      expect(p.distribusi, isEmpty);
    });

    test('urutan peringkat; angka sama menurut kode', () {
      final p = peringkatFlow(
        _seri([
          _hari(2, {'NI': 10, 'CC': 10, 'PD': 30, 'YP': -1, 'KZ': -9}),
        ]),
      );
      expect(p.akumulasi.map((b) => b.kode), ['PD', 'CC', 'NI']);
      expect(p.distribusi.map((b) => b.kode), ['KZ', 'YP']);
    });

    test('rentang lain menghasilkan bawaan lain', () {
      final seri = _seri([
        _hari(2, {'CC': 100}),
        _hari(3, {'DD': 50}),
      ]);
      expect(PilihanFlow.bawaan(seri).garis.map((g) => g.nama), [
        'Big',
        'Ritel',
        'CC',
        'DD',
      ]);
      expect(PilihanFlow.bawaan(seri.terakhir(1)).garis.map((g) => g.nama), [
        'Big',
        'Ritel',
        'DD',
      ]);
    });
  });

  group('tambah, hapus, penuh, warna', () {
    test('alih menambah lalu menghapus; sampai nol garis boleh', () {
      var p = const PilihanFlow();
      p = p.alih('B:CC').pilihan;
      expect(p.memuat('B:CC'), isTrue);
      p = p.alih('B:CC').pilihan;
      expect(p.garis, isEmpty);
    });

    test('penuh di 8: garis baru ditolak, menghapus tetap bisa', () {
      var p = PilihanFlow.bawaan(_banyak); // 7 garis
      p = p.alih('B:DD').pilihan;
      expect(p.garis, hasLength(maksGaris));
      final ditolak = p.alih('B:EP');
      expect(ditolak.ditolak, isTrue);
      expect(ditolak.pilihan.garis, hasLength(maksGaris));
      expect(p.alih('B:DD').ditolak, isFalse);
    });

    test('warna bebas terkecil dipakai ulang, tidak pernah ganda', () {
      var p = PilihanFlow.bawaan(_banyak);
      p = p.hapus('B:BK'); // warna 1 bebas
      p = p.alih('B:DD').pilihan;
      expect(p.garis.last.warna, 1);
      final warna = [for (final g in p.garis) ?g.warna];
      expect(warna.toSet(), hasLength(warna.length));
    });

    test('delapan broker tanpa kelompok mendapat delapan warna berbeda', () {
      var p = const PilihanFlow();
      for (final k in ['AA', 'BB', 'CC', 'DD', 'EE', 'FF', 'GG', 'HH']) {
        p = p.alih('B:$k').pilihan;
      }
      expect({for (final g in p.garis) g.warna}, {0, 1, 2, 3, 4, 5, 6, 7});
    });

    test('kelompok bisa dihapus dan ditambah lagi', () {
      var p = PilihanFlow.bawaan(_banyak).hapus('G:big');
      p = p.alih('G:big').pilihan;
      expect(p.garis.last.nama, 'Big');
      expect(p.garis.last.warna, isNull);
    });
  });

  group('langkah dan sumbu', () {
    test('langkahBulat: 1, 2, 5, 10 x 10^n', () {
      expect(langkahBulat(0), 1);
      expect(langkahBulat(0.4), 1);
      expect(langkahBulat(1.1), 2);
      expect(langkahBulat(3), 5);
      expect(langkahBulat(7), 10);
      expect(langkahBulat(100), 100);
      expect(langkahBulat(101), 200);
      expect(langkahBulat(37333), 50000);
    });

    test('sumbu kiri memuat nol pada sebuah tanda dan seluruh nilai', () {
      for (final nilai in [
        <double?>[-120000, 310000, null],
        <double?>[5, 900],
        <double?>[-1500000, -20],
        <double?>[3],
      ]) {
        final s = sumbuNet(nilai);
        expect(s.tanda, contains(0), reason: '$nilai $s');
        expect(s.selang, greaterThanOrEqualTo(2));
        for (final v in nilai.nonNulls) {
          expect(v, inInclusiveRange(s.terendah, s.tertinggi), reason: '$s');
        }
      }
    });

    test('tanpa nilai atau semua nol: -1 sampai 1', () {
      for (final nilai in [
        <double?>[],
        <double?>[null],
        <double?>[0, 0],
      ]) {
        final s = sumbuNet(nilai);
        expect(s.tanda, [-1, 0, 1]);
      }
    });

    test('sumbu harga memakai K yang sama dan mencakup rentang', () {
      for (final (lo, hi) in [
        (805.0, 860.0),
        (9000.0, 9000.0),
        (372.0, 373.0),
        (50.0, 51.0),
        (5775.0, 6225.0),
      ]) {
        for (var k = 2; k <= 9; k++) {
          final s = sumbuHarga(hMin: lo, hMax: hi, selang: k);
          expect(s.selang, k);
          expect(s.terendah, lessThanOrEqualTo(lo), reason: '$lo $hi $k $s');
          expect(
            s.tertinggi,
            greaterThanOrEqualTo(hi),
            reason: '$lo $hi $k $s',
          );
          expect(s.terendah % s.langkah, 0, reason: 'angka bulat $s');
        }
      }
    });

    test('tanda kiri dan kanan jatuh pada garis bantu yang sama', () {
      final kiri = sumbuNet([-120000, 310000]);
      final kanan = sumbuHarga(hMin: 805, hMax: 860, selang: kiri.selang);
      final a = kiri.peta(atas: 10, tinggi: 292);
      final b = kanan.peta(atas: 10, tinggi: 292);
      for (var k = 0; k <= kiri.selang; k++) {
        expect(a.y(kiri.tanda[k]), closeTo(b.y(kanan.tanda[k]), 1e-6));
      }
    });
  });

  group('format dan label', () {
    test('format ringkas sumbu', () {
      expect(teksRingkas(150000), '150K');
      expect(teksRingkas(1500000), '1,5M');
      expect(teksRingkas(0), '0');
      expect(teksRingkas(-50000), '−50K');
      expect(teksRingkas(null), '-');
    });

    test('label tanda sumbu tidak kembar', () {
      for (final maks in [7.0, 950.0, 12345.0, 310000.0, 1020000.0, 8.7e6]) {
        final s = sumbuNet([maks, -maks / 7]);
        final teks = s.tanda.map(teksRingkas).toList();
        expect(teks.toSet(), hasLength(teks.length), reason: '$maks $teks');
      }
    });

    test('tanggal tiap 2 hari bursa, hari terakhir selalu berlabel', () {
      expect(indeksTanggalFlow(15), [0, 2, 4, 6, 8, 10, 12, 14]);
      expect(indeksTanggalFlow(7), [0, 2, 4, 6]);
      expect(indeksTanggalFlow(6), [1, 3, 5]);
      expect(indeksTanggalFlow(4), [0, 1, 2, 3]);
      expect(indeksTanggalFlow(1), [0]);
      expect(indeksTanggalFlow(0), isEmpty);
    });

    test('titik dan label ujung', () {
      expect(titikAkhir([1, 2, null]), (indeks: 1, nilai: 2.0));
      expect(titikAkhir([null]), isNull);
      expect(labelUjung('CC', 5), 'CC ▲');
      expect(labelUjung('Ritel', -5), 'RITEL ▼');
      expect(labelUjung('Big', 0), 'BIG');
    });

    test('label bertabrakan didorong ke bawah, urutan masukan tetap', () {
      expect(sebarLabel([100, 50, 102]), [100, 50, 113]);
      expect(sebarLabel([10, 10, 10]), [10, 23, 36]);
      expect(sebarLabel([280, 285, 290], batasBawah: 292), [266, 279, 292]);
    });
  });
}
