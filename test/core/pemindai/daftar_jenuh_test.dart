import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/pemindai/daftar_jenuh.dart';
import 'package:zystock/core/pemindai/jenuh_bawah.dart';
import 'package:zystock/core/pemindai/pemindai.dart';
import 'package:zystock/core/status/freshness_status.dart';
import 'package:zystock/data/models/kondisi_jenuh_harian.dart';

final _hari = DateTime.utc(2026, 12, 23);

KondisiJenuhHarian _jenuh(
  String kode, {
  KondisiJenuh? kondisi,
  int? umur,
  double? support,
  SyaratBerbalik? syarat,
  double? nilaiRata20 = 9e9,
  DateTime? tanggal,
}) => KondisiJenuhHarian(
  kode: kode,
  tanggal: tanggal ?? _hari,
  terhitung: true,
  kondisi: kondisi,
  umurBar: umur,
  support: support,
  syaratBerbalik: syarat,
  nilaiRata20: nilaiRata20,
);

SyaratBerbalik _syarat(bool m, bool h, bool v) =>
    SyaratBerbalik(momentum: m, harga: h, volume: v);

BarisPemindai _baris(
  String kode, {
  KondisiJenuhHarian? jenuh,
  double? tutup = 1000,
  double? ubah = 1,
  double? stoch = 10,
  bool adaB = false,
}) => BarisPemindai(
  kode: kode,
  tanggal: _hari,
  tutup: tutup,
  ubahPct: ubah,
  stochK: stoch,
  adaB: adaB,
  jenuh: jenuh,
);

List<String> _kode(Iterable<BarisPemindai> x) => [for (final b in x) b.kode];

/// AAAA pantau (umur 3), BBBB berbalik (umur 2), CCCC batal (umur 0),
/// DDDD berbalik (umur 0), EEEE pantau (umur 0), FFFF tanpa kondisi,
/// GGGG belum dihitung.
final _data = <BarisPemindai>[
  _baris(
    'AAAA',
    tutup: 1010,
    ubah: -2,
    stoch: 5,
    jenuh: _jenuh(
      'AAAA',
      kondisi: KondisiJenuh.pantau,
      umur: 3,
      support: 1000,
      syarat: _syarat(true, false, false),
      nilaiRata20: 1e9,
    ),
  ),
  _baris(
    'BBBB',
    tutup: 90,
    ubah: 4,
    stoch: 40,
    adaB: true,
    jenuh: _jenuh(
      'BBBB',
      kondisi: KondisiJenuh.berbalik,
      umur: 2,
      support: 80,
      syarat: _syarat(true, true, true),
    ),
  ),
  _baris(
    'CCCC',
    tutup: null,
    ubah: null,
    stoch: null,
    jenuh: _jenuh(
      'CCCC',
      kondisi: KondisiJenuh.batal,
      umur: 0,
      support: 500,
      syarat: _syarat(false, false, false),
    ),
  ),
  _baris(
    'DDDD',
    tutup: 2000,
    ubah: 0,
    stoch: 20,
    jenuh: _jenuh(
      'DDDD',
      kondisi: KondisiJenuh.berbalik,
      umur: 0,
      support: 1900,
      syarat: _syarat(true, true, true),
    ),
  ),
  _baris(
    'EEEE',
    tutup: 300,
    ubah: 1,
    stoch: 12,
    jenuh: _jenuh(
      'EEEE',
      kondisi: KondisiJenuh.pantau,
      umur: 0,
      support: 300,
      syarat: _syarat(true, true, false),
    ),
  ),
  _baris('FFFF', jenuh: _jenuh('FFFF')),
  _baris('GGGG'),
];

void main() {
  group('JB17 data server hanya dipakai bila tanggalnya sama', () {
    final j = _jenuh('AAAA');

    test('tanggal sama (jam diabaikan) dipakai', () {
      expect(j.berlakuPada(DateTime.utc(2026, 12, 23)), isTrue);
      expect(j.berlakuPada(DateTime(2026, 12, 23, 17)), isTrue);
    });

    test(
      'tanggal beda, tanggal kosong, atau terhitung false tidak dipakai',
      () {
        expect(j.berlakuPada(DateTime.utc(2026, 12, 22)), isFalse);
        expect(j.berlakuPada(null), isFalse);
        expect(
          KondisiJenuhHarian(
            kode: 'AAAA',
            tanggal: _hari,
            terhitung: false,
          ).berlakuPada(_hari),
          isFalse,
        );
        expect(
          const KondisiJenuhHarian(
            kode: 'A',
            terhitung: true,
          ).berlakuPada(_hari),
          isFalse,
        );
      },
    );
  });

  group('JB18 filter dan jumlah', () {
    test('chip Jenuh bawah ada di antara Broker dan Perhatian', () {
      expect([for (final f in FilterPemindai.values) f.label].take(5), [
        'Semua',
        'Watchlist',
        'Broker',
        'Jenuh bawah',
        'Perhatian',
      ]);
    });

    test('filter jenuh = Pantau, Berbalik, dan Batal saja', () {
      expect(
        _kode(
          saringDanUrut(
            _data,
            filter: FilterPemindai.jenuh,
            urutan: const UrutanPemindai(KolomPemindai.kode, naik: true),
          ),
        ),
        ['AAAA', 'BBBB', 'CCCC', 'DDDD', 'EEEE'],
      );
    });

    test('ringkas: per kondisi, dihitung, dan belum dihitung', () {
      final r = ringkasJenuh(_data);
      expect(
        (r.berbalik, r.pantau, r.batal, r.dihitung, r.belum),
        (2, 2, 1, 6, 1),
      );
      expect(r.jumlah, 5);
      expect(r.ada, isTrue);
    });

    test('tanpa satu pun yang dihitung: tidak ada data (bukan 0)', () {
      expect(ringkasJenuh([_baris('GGGG')]).ada, isFalse);
      expect(ringkasJenuh(const []).ada, isFalse);
    });

    test('0 saham dalam kondisi tetap ada data (0 sungguhan)', () {
      final r = ringkasJenuh([_baris('FFFF', jenuh: _jenuh('FFFF'))]);
      expect((r.ada, r.jumlah), (true, 0));
    });
  });

  group('JB18 jarak dan catatan', () {
    test('jarak = (tutup / support - 1) x 100', () {
      expect(jarakSupport(_data[0]), closeTo(1, 1e-9));
      expect(jarakSupport(_data[4]), 0);
      expect(jarakSupport(_data[2]), isNull); // tutup tidak ada
      expect(jarakSupport(_data[6]), isNull);
    });

    test('catatan JB8 dari tutup angka harian dan nilai_rata20', () {
      expect(catatanBarisJenuh(_data[0]), 'Sepi transaksi');
      expect(catatanBarisJenuh(_data[1]), 'Harga di bawah 100');
      expect(catatanBarisJenuh(_data[3]), isNull);
      expect(catatanBarisJenuh(_data[2]), isNull);
    });
  });

  group('JB18 urutan', () {
    List<String> urut(KolomJenuh k, {bool naik = true, String cari = ''}) =>
        _kode(
          urutJenuh(
            _data,
            cari: cari,
            urutan: UrutanJenuh(k, naik: naik),
          ),
        );

    test('bawaan: Berbalik, Pantau, Batal; terbaru dulu, lalu kode', () {
      expect(_kode(urutJenuh(_data)), ['DDDD', 'BBBB', 'EEEE', 'AAAA', 'CCCC']);
    });

    test('kode', () {
      expect(urut(KolomJenuh.kode), ['AAAA', 'BBBB', 'CCCC', 'DDDD', 'EEEE']);
      expect(urut(KolomJenuh.kode, naik: false).first, 'EEEE');
    });

    test('kondisi dibalik tetap terbaru dulu di dalam kondisi', () {
      expect(urut(KolomJenuh.kondisi, naik: false), [
        'CCCC',
        'EEEE',
        'AAAA',
        'DDDD',
        'BBBB',
      ]);
    });

    test('sejak', () {
      expect(urut(KolomJenuh.sejak), ['CCCC', 'DDDD', 'EEEE', 'BBBB', 'AAAA']);
      expect(urut(KolomJenuh.sejak, naik: false).first, 'AAAA');
    });

    test('tutup, ubah, dan stoch: kosong selalu di bawah', () {
      expect(urut(KolomJenuh.tutup), ['BBBB', 'EEEE', 'AAAA', 'DDDD', 'CCCC']);
      expect(urut(KolomJenuh.tutup, naik: false), [
        'DDDD',
        'AAAA',
        'EEEE',
        'BBBB',
        'CCCC',
      ]);
      expect(urut(KolomJenuh.ubah), ['AAAA', 'DDDD', 'EEEE', 'BBBB', 'CCCC']);
      expect(urut(KolomJenuh.stoch, naik: false), [
        'BBBB',
        'DDDD',
        'EEEE',
        'AAAA',
        'CCCC',
      ]);
    });

    test('support dan jarak', () {
      expect(urut(KolomJenuh.support), [
        'BBBB',
        'EEEE',
        'CCCC',
        'AAAA',
        'DDDD',
      ]);
      expect(urut(KolomJenuh.jarak), ['EEEE', 'AAAA', 'DDDD', 'BBBB', 'CCCC']);
      expect(urut(KolomJenuh.jarak, naik: false).last, 'CCCC');
    });

    test('syarat berbalik: Batal ("-") selalu di bawah', () {
      expect(urut(KolomJenuh.syarat), ['AAAA', 'EEEE', 'BBBB', 'DDDD', 'CCCC']);
      expect(urut(KolomJenuh.syarat, naik: false), [
        'BBBB',
        'DDDD',
        'EEEE',
        'AAAA',
        'CCCC',
      ]);
    });

    test('catatan: tanpa catatan selalu di bawah', () {
      expect(urut(KolomJenuh.catatan).take(2), ['BBBB', 'AAAA']);
      expect(urut(KolomJenuh.catatan, naik: false).take(2), ['AAAA', 'BBBB']);
    });

    test('cari menyaring daftar jenuh saja', () {
      expect(urut(KolomJenuh.kode, cari: 'aa'), ['AAAA']);
      expect(urut(KolomJenuh.kode, cari: 'ffff'), isEmpty);
    });

    test('klik judul: kolom sama membalik, kolom lain mulai menaik', () {
      const awal = UrutanJenuh.bawaan;
      expect((awal.kolom, awal.naik), (KolomJenuh.kondisi, true));
      expect(awal.klik(KolomJenuh.kondisi).naik, isFalse);
      final lain = awal.klik(KolomJenuh.jarak);
      expect((lain.kolom, lain.naik), (KolomJenuh.jarak, true));
    });

    test('kolom B tidak bisa diurutkan', () {
      expect(KolomJenuh.b.bisaDiurut, isFalse);
      expect(KolomJenuh.values.where((k) => !k.bisaDiurut), [KolomJenuh.b]);
      expect(UrutanJenuh.bawaan.klik(KolomJenuh.b), UrutanJenuh.bawaan);
    });
  });

  group('JB20 status daftar', () {
    test('kosong bila tak satu pun dihitung', () {
      expect(statusJenuh([_baris('GGGG')]), FreshnessStatus.kosong);
      expect(statusJenuh(const []), FreshnessStatus.kosong);
    });

    test('sebagian bila ada yang belum dihitung', () {
      expect(statusJenuh(_data), FreshnessStatus.sebagian);
    });

    test('segar bila semua dihitung dan tidak tertinggal', () {
      final semua = _data.sublist(0, 6);
      expect(statusJenuh(semua, acuan: _hari), FreshnessStatus.segar);
      expect(statusJenuh(semua), FreshnessStatus.segar);
    });

    test('basi bila tanggal kondisi tertinggal dari acuan', () {
      expect(
        statusJenuh(_data, acuan: DateTime.utc(2026, 12, 28)),
        FreshnessStatus.basi,
      );
      expect(tanggalJenuh(_data), _hari);
      expect(tanggalJenuh(const []), isNull);
    });
  });
}
