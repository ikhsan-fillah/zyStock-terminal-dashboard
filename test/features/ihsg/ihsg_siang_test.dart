// H1: harga siang di tab IHSG (LS1 sampai LS7).
import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/buy_sell/siang.dart';
import 'package:zystock/core/buy_sell/teks_siang.dart';
import 'package:zystock/core/pemindai/pemindai.dart';
import 'package:zystock/core/pemindai/pemindai_siang.dart';
import 'package:zystock/core/status/freshness_status.dart';
import 'package:zystock/data/models/harga_siang.dart';
import 'package:zystock/data/models/price_bar.dart';

final _hariIni = DateTime.utc(2026, 12, 29);
final _ref = DateTime.utc(2026, 12, 28);
final _sekarang = DateTime.utc(2026, 12, 29, 6, 50);
final _jam = DateTime.utc(2026, 12, 29, 6, 38);

HargaSiang _harga(String kode, double harga, {double? persen = 1}) =>
    HargaSiang(
      kode: kode,
      tanggal: _hariIni,
      waktuHarga: _jam,
      buka: harga,
      tinggi: harga,
      rendah: harga,
      harga: harga,
      volume: 1000,
      janggal: false,
      diambil: _jam,
      tutupKemarin: 100,
      persen: persen,
    );

const _semua = [
  BarisPemindai(kode: 'AAAA', tutup: 100, ubahPct: 5, stochK: 2),
  BarisPemindai(kode: 'BBBB', tutup: 200, ubahPct: -1),
];

PemindaiSiang _gabung(
  Map<String, HargaSiang> harga, {
  FreshnessStatus status = FreshnessStatus.segar,
  DateTime? refDate,
}) => gabungPemindai(
  semua: _semua,
  harga: harga,
  putaran: const [],
  status: status,
  refDate: refDate ?? _ref,
  hariIni: _hariIni,
  sekarang: _sekarang,
);

void main() {
  test('LS1, LS3: harga dan Ubah berganti, yang belum transaksi "-"', () {
    final g = _gabung({'AAAA': _harga('AAAA', 110, persen: 10)});
    expect(g.siang, isTrue);
    expect(g.baris[0].tutup, 110);
    expect(g.baris[0].ubahPct, 10);
    expect(g.baris[0].stochK, 2);
    expect(g.baris[1].tutup, isNull);
    expect(g.baris[1].ubahPct, isNull);
    expect(g.tanpaTransaksi, {'BBBB'});
  });

  test('LS1: label Perhatian tetap dari penutupan', () {
    final g = _gabung({'AAAA': _harga('AAAA', 100, persen: 0)});
    expect(
      [for (final a in g.baris[0].alasan) a.teks],
      [for (final a in _semua[0].alasan) a.teks],
    );
  });

  test('LS5: urutan Ubah dengan "-" paling bawah di kedua arah', () {
    final g = _gabung({'BBBB': _harga('BBBB', 90, persen: -10)});
    for (final naik in [true, false]) {
      final urut = saringDanUrut(
        g.baris,
        urutan: UrutanPemindai(KolomPemindai.ubah, naik: naik),
      );
      expect(urut.last.kode, 'AAAA');
    }
  });

  test('lima status: kosong, dimatikan, dan sesudah tutup memakai penutupan', () {
    final harga = {'AAAA': _harga('AAAA', 110)};
    for (final s in [FreshnessStatus.kosong, FreshnessStatus.dimatikan]) {
      expect(_gabung(harga, status: s).siang, isFalse, reason: s.name);
    }
    for (final s in [
      FreshnessStatus.segar,
      FreshnessStatus.sebagian,
      FreshnessStatus.basi,
    ]) {
      expect(_gabung(harga, status: s).siang, isTrue, reason: s.name);
    }
    expect(_gabung(harga, refDate: _hariIni).siang, isFalse);
  });

  test('LS2: IHSG saja tidak membuat saham memakai harga siang', () {
    expect(_gabung({'^JKSE': _harga('^JKSE', 5000)}).siang, isFalse);
  });

  test('LS2: candle IHSG hari ini tanpa volume', () {
    final g = gabungBarSiang(
      bar: [
        PriceBar(
          ticker: '^JKSE',
          tradeDate: _ref,
          open: 1,
          high: 1,
          low: 1,
          close: 1,
          volume: 5,
        ),
      ],
      refDate: _ref,
      harga: _harga('^JKSE', 5000),
      hariIni: _hariIni,
    );
    expect(g.adaHariIni, isTrue);
    expect(g.semua.last.volume, isNull);
  });

  test('LS7: baris Harga siang per status', () {
    String ket(FreshnessStatus s) => statusHargaSiang(
      status: s,
      harga: {'AAAA': _harga('AAAA', 110)},
      putaran: const [],
      hariIni: _hariIni,
      refDate: _ref,
    ).keterangan;
    expect(ket(FreshnessStatus.segar), 'harga 13.38');
    expect(ket(FreshnessStatus.basi), 'harga 13.38, belum bertambah');
    expect(ket(FreshnessStatus.kosong), 'belum ada harga hari ini');
    expect(ket(FreshnessStatus.dimatikan), 'memakai penutupan 28 Des');
  });
}
