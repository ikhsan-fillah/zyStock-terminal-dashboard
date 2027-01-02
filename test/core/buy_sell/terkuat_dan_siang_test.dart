// Tahap T2: Saham terkuat dan tanda siang (ST1, ST3 sampai ST8, SG4 sampai
// SG9, HS10 sampai HS13). Contoh ada di test/fixtures/buy_sell/ (salinan
// docs/2026-12-29/buy-sell/contoh).
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/buy_sell/saham_terkuat.dart';
import 'package:zystock/core/buy_sell/siang.dart';
import 'package:zystock/core/buy_sell/status_siang.dart';
import 'package:zystock/core/status/freshness_status.dart';
import 'package:zystock/data/models/harga_siang.dart';
import 'package:zystock/data/models/price_bar.dart';

const _folder = 'test/fixtures/buy_sell';
const _toleransi = 0.0001;

Map<String, dynamic> _baca(String nama) =>
    jsonDecode(File('$_folder/$nama').readAsStringSync())
        as Map<String, dynamic>;

List<String> _berkas(String folder) => [
  for (final f in Directory(folder).listSync())
    if (f.path.endsWith('.json') && !f.path.endsWith('tabel_peluang.json'))
      f.uri.pathSegments.last,
]..sort();

List<PriceBar> _bar(Map<String, dynamic> contoh) => [
  for (final b in contoh['bar'] as List)
    PriceBar(
      ticker: contoh['kode'] as String,
      tradeDate: DateTime.parse((b as List)[0] as String),
      open: (b[1] as num).toDouble(),
      high: (b[2] as num).toDouble(),
      low: (b[3] as num).toDouble(),
      close: (b[4] as num).toDouble(),
      volume: (b[5] as num).toInt(),
    ),
];

/// Peringkat contoh sejajar dengan bar sesudah dipotong.
Map<DateTime, double> _peringkat(Map<String, dynamic> contoh) {
  final bar = _bar(contoh).sublist(contoh['dibuang'] as int);
  final rk = contoh['peringkat'] as List;
  return {
    for (var i = 0; i < bar.length; i++)
      if (rk[i] != null) bar[i].tradeDate: (rk[i] as num).toDouble(),
  };
}

List<int> _ya(List<bool> x) => [
  for (var i = 0; i < x.length; i++)
    if (x[i]) i,
];

Map<String, List<int>> _label(Map<LabelTerkuat, List<bool>> x) => {
  for (final e in x.entries) e.key.kode: _ya(e.value),
};

// ---- Siang -----------------------------------------------------------------

final _refDate = DateTime.utc(2026, 12, 28);
final _hariIni = DateTime.utc(2026, 12, 29);

HargaSiang _harga({
  double tinggi = 110,
  double rendah = 100,
  double harga = 105,
  double? tutupKemarin = 104,
  bool janggal = false,
  DateTime? tanggal,
  DateTime? waktu,
  DateTime? diambil,
}) => HargaSiang(
  kode: 'UJI',
  tanggal: tanggal ?? _hariIni,
  waktuHarga: waktu ?? _wib(13, 38),
  buka: 104,
  tinggi: tinggi,
  rendah: rendah,
  harga: harga,
  volume: 1000,
  tutupKemarin: tutupKemarin,
  persen: 0.96,
  janggal: janggal,
  diambil: diambil ?? _wib(13, 41),
);

/// 70 bar menurun ke 131; bar terakhir (28 Des) menjadi BUY sementara di 130.
List<PriceBar> _menurun({int tambah = 0}) => [
  for (var i = 0; i < 70 + tambah; i++)
    PriceBar(
      ticker: 'UJI',
      tradeDate: DateTime.utc(2026, 12, 28).subtract(Duration(days: 69 - i)),
      open: (200 - i).toDouble(),
      high: (201 - i).toDouble(),
      low: (199 - i).toDouble(),
      close: (200 - i).toDouble(),
      volume: 1000000,
    ),
];

/// Jam WIB pada 29 Des 2026 (Selasa).
DateTime _wib(int jam, int menit, {int hari = 29}) =>
    DateTime.utc(2026, 12, hari, jam - 7, menit);

PutaranSiang _putaran(
  int jam,
  int menit, {
  int diminta = 147,
  int hariIni = 146,
  int gagal = 0,
  List<String> belum = const [],
  String lingkup = 'semua',
  bool diolah = true,
}) => PutaranSiang(
  id: jam * 100 + menit,
  dikirim: _wib(jam, menit),
  diolah: diolah ? _wib(jam, menit + 1) : null,
  diminta: diminta,
  berhasil: diolah ? diminta - gagal : null,
  hariIni: diolah ? hariIni : null,
  gagal: diolah ? gagal : null,
  belum: belum,
  lingkup: lingkup,
);

FreshnessStatus _status(
  List<PutaranSiang> putaran,
  DateTime sekarang, {
  bool tabelAda = true,
}) => statusSiang(tabelAda: tabelAda, putaran: putaran, sekarang: sekarang);

void main() {
  group('Saham terkuat sama dengan acuan', () {
    final berkas = _berkas(_folder);

    test('ada sebelas berkas', () => expect(berkas, hasLength(11)));

    for (final nama in berkas) {
      test(nama, () {
        final contoh = _baca(nama);
        final hasil = hitungSahamTerkuat(_bar(contoh), _peringkat(contoh));
        final harapan = contoh['saham_terkuat'] as Map<String, dynamic>?;
        if (harapan == null) {
          expect(hasil, isNull);
          return;
        }
        expect(_label(hasil!.aktif), harapan['aktif'], reason: 'aktif');
        expect(_label(hasil.mulai), harapan['mulai'], reason: 'mulai');
        expect(
          [
            for (final b in hasil.buy) {'i': b.indeks, 'sebab': b.sebab.name},
          ],
          harapan['buy'],
          reason: 'buy',
        );
        expect(hasil.sell, harapan['sell'], reason: 'sell');
        expect(hasil.trenPatah, harapan['tren_patah'], reason: 'tren_patah');
        expect(hasil.buka, harapan['buka'], reason: 'buka');
      });
    }

    test('tanpa peringkat: tidak ada BUY, label dan SELL tetap ada', () {
      final contoh = _baca('WIFI.json');
      final penuh = hitungSahamTerkuat(_bar(contoh), _peringkat(contoh))!;
      final kosong = hitungSahamTerkuat(_bar(contoh), const {})!;
      expect(kosong.peringkatAda, isFalse);
      expect(kosong.buy, isEmpty);
      expect(kosong.trenPatah, isEmpty);
      expect(kosong.sell, isNotEmpty);
      expect(penuh.sell, containsAll(kosong.sell));
      expect(_label(kosong.mulai), _label(penuh.mulai));
    });

    test('peringkat tanggal lain tidak dipakai', () {
      final contoh = _baca('WIFI.json');
      final lain = {
        for (final e in _peringkat(contoh).entries)
          DateTime(e.key.year + 20, e.key.month, e.key.day): e.value,
      };
      expect(hitungSahamTerkuat(_bar(contoh), lain)!.buy, isEmpty);
    });

    test('volume 0 di dalam 25 bar mengosongkan label, BUY, dan SELL', () {
      final contoh = _baca('ELSA.json');
      final bar = _bar(contoh);
      const nol = 320;
      final b = bar[nol];
      bar[nol] = PriceBar(
        ticker: b.ticker,
        tradeDate: b.tradeDate,
        open: b.open,
        high: b.high,
        low: b.low,
        close: b.close,
        volume: 0,
      );
      final hasil = hitungSahamTerkuat(bar, _peringkat(contoh))!;
      for (final label in hasil.aktif.values) {
        expect(label.sublist(nol, nol + 25), everyElement(isFalse));
      }
      bool kena(int i) => i >= nol && i < nol + 25;
      expect(hasil.sell.where(kena), isEmpty);
      expect([for (final x in hasil.buy) x.indeks].where(kena), isEmpty);
    });
  });

  group('contoh siang sama dengan acuan', () {
    final berkas = _berkas('$_folder/siang');

    test('ada sepuluh berkas', () => expect(berkas, hasLength(10)));

    for (final nama in berkas) {
      test(nama, () {
        final contoh = _baca('siang/$nama');
        // MMIX belum bertransaksi: tidak ada baris harga siang.
        final baris = contoh['harga_siang'] as Map<String, dynamic>?;
        final harga = baris == null ? null : HargaSiang.fromJson(baris);
        final hariIni = harga?.tanggal ?? _hariIni;
        final potret = [
          for (final p in contoh['potret'] as List)
            PotretSiang.fromJson(p as Map<String, dynamic>),
        ];
        final bar = _bar(contoh);
        final ref = bar.last.tradeDate;
        final harapan = contoh['harapan'] as Map<String, dynamic>;

        if (harapan['tanda'] != null) {
          final tanda = tandaSiang(
            bar: bar,
            refDate: ref,
            harga: harga,
            potret: potret,
            hariIni: hariIni,
          );
          final h = harapan['tanda'] as List;
          expect(tanda, hasLength(h.length), reason: 'jumlah tanda');
          for (var n = 0; n < h.length; n++) {
            final x = h[n] as Map<String, dynamic>;
            final t = tanda[n];
            final r = 'tanda ke-$n';
            expect(t.sisi.name.toUpperCase(), x['sisi'], reason: r);
            expect(
              t.tanggalTitik.toIso8601String().substring(0, 10),
              x['tanggal_titik'],
              reason: r,
            );
            expect(t.hargaTitik, x['harga_titik'], reason: r);
            expect(t.baru, x['baru'], reason: r);
            expect(t.gugur, x['gugur'], reason: r);
            expect(t.jamGugur, x['jam_gugur'], reason: r);
            expect(
              t.jarak,
              closeTo(x['jarak_gerak_wajar'] as num, _toleransi),
              reason: r,
            );
            expect(
              t.atr,
              closeTo(x['atr_penutupan'] as num, _toleransi),
              reason: r,
            );
            expect(
              [t.cek.stoch, ?t.cek.candle, t.cek.macd],
              x['cek'],
              reason: r,
            );
            expect(t.titik, x['titik'], reason: r);
            expect(t.bertahan, x['bertahan'], reason: r);
          }
        }

        final gabung = gabungBarSiang(
          bar: bar,
          refDate: ref,
          harga: harga,
          hariIni: hariIni,
        );
        expect(gabung.adaHariIni, harga != null);
        expect(
          sellTerkuatSementara(
            bar: bar,
            refDate: ref,
            harga: harga,
            peringkat: const {},
            hariIni: hariIni,
          ),
          harapan['sell_terkuat_sementara'],
        );
        if (harapan['indikator'] == null) return;
        final i = indikatorSiang(gabung.semua);
        final dapat = {
          'rsi14': i.rsi14,
          'ma20': i.ma20,
          'ma50': i.ma50,
          'stoch_k': i.stochK,
          'stoch_d': i.stochD,
          'macd': i.macd,
          'sinyal': i.sinyal,
          'histogram': i.histogram,
          'bollinger_atas': i.bollingerAtas,
          'bollinger_bawah': i.bollingerBawah,
          'atr14': i.atr14,
        };
        final indikator = harapan['indikator'] as Map<String, dynamic>;
        expect(dapat.keys, unorderedEquals(indikator.keys));
        for (final e in indikator.entries) {
          expect(
            dapat[e.key],
            closeTo(e.value as num, _toleransi),
            reason: e.key,
          );
        }
      });
    }
  });

  group('bar hari ini (SG4, SG9, SG5)', () {
    test('bar belum selesai di price_history diganti, bukan digandakan', () {
      final bar = _menurun();
      final belum = PriceBar(
        ticker: 'UJI',
        tradeDate: _hariIni,
        open: 1,
        high: 1,
        low: 1,
        close: 1,
        volume: 1,
      );
      final g = gabungBarSiang(
        bar: [...bar, belum],
        refDate: _refDate,
        harga: _harga(harga: 105),
        hariIni: _hariIni,
      );
      expect(g.penutupan, hasLength(70));
      expect(g.semua, hasLength(71));
      expect(g.semua.last.close, 105);
    });

    test('ref_date = hari ini: tanpa bar hari ini dan tanpa tanda', () {
      final bar = _menurun();
      final g = gabungBarSiang(
        bar: bar,
        refDate: _hariIni,
        harga: _harga(),
        hariIni: _hariIni,
      );
      expect(g.adaHariIni, isFalse);
      expect(
        tandaSiang(
          bar: bar,
          refDate: _hariIni,
          harga: _harga(),
          potret: const [],
          hariIni: _hariIni,
        ),
        isEmpty,
      );
    });

    test('harga kemarin, kosong, dimatikan, dan janggal tidak dipakai', () {
      bool ada({HargaSiang? harga, FreshnessStatus? status}) => gabungBarSiang(
        bar: _menurun(),
        refDate: _refDate,
        harga: harga ?? _harga(),
        hariIni: _hariIni,
        status: status,
      ).adaHariIni;
      expect(ada(), isTrue);
      expect(ada(status: FreshnessStatus.basi), isTrue);
      expect(ada(harga: _harga(tanggal: _refDate)), isFalse);
      expect(ada(status: FreshnessStatus.kosong), isFalse);
      expect(ada(status: FreshnessStatus.dimatikan), isFalse);
      expect(ada(harga: _harga(janggal: true)), isFalse);
    });

    test('Ubah "-" bila tutup_kemarin tidak ada', () {
      expect(ubahSiang(_harga()), 0.96);
      expect(ubahSiang(_harga(tutupKemarin: null)), isNull);
    });
  });

  group('tanda sementara (HS10, HS11)', () {
    List<TandaSiang> tanda(double rendah, {List<PotretSiang>? potret}) =>
        tandaSiang(
          bar: _menurun(),
          refDate: _refDate,
          harga: _harga(rendah: rendah, harga: 135, tinggi: 140),
          potret: potret ?? const [],
          hariIni: _hariIni,
        );

    PotretSiang potret(int menit, double rendah) => PotretSiang(
      kode: 'UJI',
      waktuHarga: _wib(10, menit),
      tinggi: 140,
      rendah: rendah,
      harga: 135,
      volume: 1,
    );

    test('harga tepat di titik tidak gugur', () {
      final t = tanda(130).single;
      expect((t.hargaTitik, t.baru, t.gugur), (130.0, true, false));
      expect(t.semalam, isNull);
    });

    test('gugur lalu harga balik tetap gugur, jam dari potret pertama', () {
      final t = tanda(
        129,
        potret: [potret(0, 131), potret(5, 129), potret(10, 129)],
      ).single;
      expect((t.gugur, t.jamGugur), (true, '10.05'));
    });

    test('tanpa potret jam gugur tidak diketahui', () {
      final t = tanda(129).single;
      expect((t.gugur, t.jamGugur), (true, null));
    });

    test('tanda baru yang ditembus sejak harga pertama tidak tampil', () {
      expect(tanda(129, potret: [potret(0, 129)]), isEmpty);
    });
  });

  group('lima status (SG6)', () {
    test('tabel belum ada: dimatikan', () {
      expect(
        _status(const [], _wib(10, 0), tabelAda: false),
        FreshnessStatus.dimatikan,
      );
    });

    test('belum ada putaran hari ini dengan harga: kosong', () {
      expect(_status(const [], _wib(9, 0)), FreshnessStatus.kosong);
      expect(
        _status([_putaran(9, 10, hariIni: 0)], _wib(9, 12)),
        FreshnessStatus.kosong,
      );
      // Sabtu 2 Jan 2027: putaran Selasa bukan "hari ini".
      expect(
        _status([_putaran(16, 35)], DateTime.utc(2027, 1, 2, 3)),
        FreshnessStatus.kosong,
      );
    });

    test('lebih dari 30 menit jadwal: basi', () {
      final p = [_putaran(10, 0)];
      expect(_status(p, _wib(10, 31)), FreshnessStatus.segar);
      expect(_status(p, _wib(10, 32)), FreshnessStatus.basi);
    });

    test('istirahat tidak dihitung: 12.20 dan 13.35 tetap segar', () {
      final p = [_putaran(12, 15)];
      expect(_status(p, _wib(12, 20)), FreshnessStatus.segar);
      expect(_status(p, _wib(13, 35)), FreshnessStatus.segar);
      expect(_status(p, _wib(14, 15)), FreshnessStatus.basi);
    });

    test('sesudah 16.36 tidak bertambah: 16.40 dan 19.00 segar', () {
      final p = [_putaran(16, 35)];
      expect(_status(p, _wib(16, 40)), FreshnessStatus.segar);
      expect(_status(p, _wib(19, 0)), FreshnessStatus.segar);
    });

    test('gagal lebih dari 10% pada putaran terakhir: sebagian', () {
      expect(
        _status([_putaran(10, 0, diminta: 100, gagal: 10)], _wib(10, 2)),
        FreshnessStatus.segar,
      );
      expect(
        _status([_putaran(10, 0, diminta: 100, gagal: 11)], _wib(10, 2)),
        FreshnessStatus.sebagian,
      );
    });

    test('putaran watchlist dan semua; yang belum diolah diabaikan', () {
      final p = [
        _putaran(10, 0),
        _putaran(10, 5, diminta: 39, hariIni: 39, lingkup: 'watchlist'),
        _putaran(10, 10, diolah: false),
      ];
      expect(_status(p, _wib(10, 12)), FreshnessStatus.segar);
    });

    test('galat baca: data lama dipertahankan dan menua menjadi basi', () {
      final p = [_putaran(10, 0)];
      expect(_status(p, _wib(10, 10)), FreshnessStatus.segar);
      expect(_status(p, _wib(11, 0)), FreshnessStatus.basi);
    });
  });

  group('umur dan keadaan saham (SG7, SG8)', () {
    test('teks umur', () {
      String umur(DateTime sekarang) => teksUmurHarga(_wib(10, 0), sekarang);
      expect(umur(_wib(10, 12)), 'telat 12 menit');
      expect(umur(_wib(10, 59)), 'telat 59 menit');
      expect(umur(_wib(12, 38)), 'telat 2 jam 38 menit');
      expect(umur(_wib(16, 36)), 'sesi selesai');
      expect(umur(_wib(19, 0)), 'sesi selesai');
    });

    KeadaanSaham keadaan({
      HargaSiang? harga,
      List<PutaranSiang>? putaran,
      FreshnessStatus status = FreshnessStatus.segar,
      DateTime? sekarang,
      bool pilihan = false,
    }) => keadaanSaham(
      kode: 'UJI',
      pilihan: pilihan,
      harga: harga,
      putaran: putaran ?? [_putaran(14, 30)],
      status: status,
      sekarang: sekarang ?? _wib(14, 32),
    );

    test('belum bertransaksi hari ini', () {
      expect(keadaan().jenis, JenisKeadaan.belumTransaksi);
      expect(
        keadaan(harga: _harga(tanggal: _refDate)).jenis,
        JenisKeadaan.belumTransaksi,
      );
    });

    test('saham sepi: transaksi terakhir, bukan data terlambat', () {
      final k = keadaan(
        harga: _harga(waktu: _wib(11, 55), diambil: _wib(14, 31)),
      );
      expect((k.jenis, k.jam), (JenisKeadaan.sepi, '11.55'));
      final ada = keadaan(
        harga: _harga(waktu: _wib(11, 55), diambil: _wib(14, 31)),
        putaran: [
          _putaran(14, 30, belum: ['UJI']),
        ],
      );
      expect(ada.jenis, JenisKeadaan.biasa);
    });

    test('status sebagian dan saham tidak diperbarui putaran terakhirnya', () {
      final lama = _harga(waktu: _wib(11, 58), diambil: _wib(14, 21));
      final k = keadaan(harga: lama, status: FreshnessStatus.sebagian);
      expect((k.jenis, k.jam), (JenisKeadaan.belumTerambil, '11.58'));
    });

    test('putaran watchlist hanya memuat saham pilihan', () {
      final harga = _harga(waktu: _wib(14, 20), diambil: _wib(14, 21));
      final putaran = [
        _putaran(14, 20),
        _putaran(14, 25, lingkup: 'watchlist'),
      ];
      JenisKeadaan jenis({required bool pilihan}) => keadaan(
        harga: harga,
        putaran: putaran,
        status: FreshnessStatus.sebagian,
        pilihan: pilihan,
      ).jenis;
      expect(jenis(pilihan: false), JenisKeadaan.biasa);
      expect(jenis(pilihan: true), JenisKeadaan.belumTerambil);
    });
  });
}
