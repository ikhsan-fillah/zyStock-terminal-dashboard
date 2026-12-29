// Tahap T4: teks kepala dan bar saham (LB1, LB2, SG7 sampai SG9).
// Dijalankan di Z1.
import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/buy_sell/teks_siang.dart';
import 'package:zystock/core/saham/arti_label.dart';
import 'package:zystock/core/status/freshness_status.dart';
import 'package:zystock/data/models/harga_siang.dart';

DateTime _wib(int jam, int menit) => DateTime.utc(2026, 12, 29, jam - 7, menit);
final _hariIni = DateTime.utc(2026, 12, 29);
final _kemarin = DateTime.utc(2026, 12, 28);

HargaSiang _harga(DateTime waktu, {bool janggal = false}) => HargaSiang(
  kode: 'UNVR',
  tanggal: _hariIni,
  waktuHarga: waktu,
  buka: 1400,
  tinggi: 1440,
  rendah: 1390,
  harga: 1430,
  volume: 100,
  persen: 3.25,
  janggal: janggal,
  diambil: waktu,
);

HargaTampil _tampil(
  FreshnessStatus status, {
  HargaSiang? harga,
  DateTime? refDate,
  DateTime? sekarang,
  List<PutaranSiang> putaran = const [],
}) => hargaTampil(
  kode: 'UNVR',
  pilihan: true,
  tutup: 1385,
  ubah: 0.36,
  refDate: refDate ?? _kemarin,
  harga: harga,
  putaran: putaran,
  status: status,
  hariIni: _hariIni,
  sekarang: sekarang ?? _wib(13, 50),
  formatHarga: (h) => h.toStringAsFixed(0),
);

PutaranSiang _putaran({List<String> belum = const [], int gagal = 0}) =>
    PutaranSiang(
      id: 1,
      dikirim: _wib(13, 45),
      diolah: _wib(13, 46),
      diminta: 100,
      berhasil: 100 - gagal,
      hariIni: 100 - gagal,
      gagal: gagal,
      belum: belum,
      lingkup: 'semua',
    );

KepalaSiang _kepala(FreshnessStatus status, {DateTime? sekarang}) =>
    kepalaSiang(
      status: status,
      harga: [_harga(_wib(13, 38))],
      putaran: [_putaran(belum: List.filled(19, 'AAAA'), gagal: 19)],
      hariIni: _hariIni,
      sekarang: sekarang ?? _wib(13, 50),
    );

void main() {
  test('SG4a: ^JKSE tidak dihitung sebagai saham', () {
    final k = kepalaSiang(
      status: FreshnessStatus.sebagian,
      harga: [_harga(_wib(13, 38))],
      putaran: [_putaran(belum: ['^JKSE', 'AAAA'], gagal: 2)],
      hariIni: _hariIni,
      sekarang: _wib(13, 50),
    );
    expect(k.keterangan, '1 saham belum terambil');
  });

  test('kepala: lima status', () {
    expect(_kepala(FreshnessStatus.segar).keterangan, 'telat 12 menit');
    expect(_kepala(FreshnessStatus.segar).jam, '13.38');
    expect(
      _kepala(FreshnessStatus.sebagian).keterangan,
      '19 saham belum terambil',
    );
    expect(
      _kepala(FreshnessStatus.basi, sekarang: _wib(16, 16)).keterangan,
      'telat 2 jam 38 menit',
    );
    expect(
      _kepala(FreshnessStatus.kosong).keterangan,
      'Harga hari ini belum ada',
    );
    expect(
      _kepala(FreshnessStatus.dimatikan).keterangan,
      'Harga siang dimatikan',
    );
  });

  test('kepala: sesudah 16.36 sesi selesai', () {
    expect(
      _kepala(FreshnessStatus.segar, sekarang: _wib(16, 40)).keterangan,
      'sesi selesai',
    );
  });

  test('bar saham: segar', () {
    final t = _tampil(FreshnessStatus.segar, harga: _harga(_wib(13, 38)));
    expect((t.harga, t.ubah), (1430, 3.25));
    expect(t.baris, '13.38 WIB, telat 12 menit');
    expect(t.redup, isFalse);
  });

  test('bar saham: basi diredupkan', () {
    final t = _tampil(FreshnessStatus.basi, harga: _harga(_wib(11, 12)));
    expect(t.redup, isTrue);
    expect(t.baris, startsWith('◔ 11.12 WIB, telat'));
  });

  test('bar saham: kosong dan dimatikan memakai penutupan', () {
    for (final s in [FreshnessStatus.kosong, FreshnessStatus.dimatikan]) {
      final t = _tampil(s, harga: _harga(_wib(13, 38)));
      expect((t.siang, t.harga, t.baris), (false, 1385, 'Penutupan 28 Des'));
    }
  });

  test('bar saham: belum bertransaksi', () {
    final t = _tampil(FreshnessStatus.segar);
    expect((t.harga, t.ubah), (null, null));
    expect(t.baris, 'Belum ada transaksi. Tutup 1385');
  });

  test('bar saham: sepi', () {
    final t = _tampil(
      FreshnessStatus.segar,
      harga: _harga(_wib(11, 55)),
      putaran: [_putaran()],
      sekarang: _wib(14, 30),
    );
    expect(t.baris, 'Transaksi terakhir 11.55 WIB');
  });

  test('bar saham: janggal', () {
    final t = _tampil(
      FreshnessStatus.segar,
      harga: _harga(_wib(13, 38), janggal: true),
    );
    expect((t.harga, t.baris), (1430, 'harga janggal, menunggu penutupan'));
  });

  test('bar saham: kembali ke penutupan sesudah ref_date maju', () {
    final t = _tampil(
      FreshnessStatus.segar,
      harga: _harga(_wib(13, 38)),
      refDate: _hariIni,
    );
    expect((t.siang, t.baris), (false, 'Penutupan 29 Des'));
  });

  test('Arti label: entri LB11 ada di tempatnya', () {
    expect(entriArti[TabArti.label]!.first.id, 'sementara');
    expect(entriArti[TabArti.label]!.last.id, 'buysell');
    expect(entriArti[TabArti.status]!.first.id, 'harga-siang');
    expect(entriArti[TabArti.label]!.map((e) => e.id), [
      'sementara',
      'sinyal',
      'big',
      'ritel',
      'jenuh',
      'perhatian',
      'swing',
      'buysell',
    ]);
  });
}
