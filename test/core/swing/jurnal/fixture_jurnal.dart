/// Fixture jurnal swing untuk tes: 32 baris buatan tangan. BUKAN data pasar.
library;

import 'package:zystock/core/swing/istilah_swing.dart';
import 'package:zystock/core/swing/jurnal/baris_jurnal.dart';
import 'package:zystock/core/swing/status_sentuh.dart';

/// Hari bursa terakhir untuk seluruh fixture (Rabu).
final DateTime acuanFixture = DateTime.utc(2026, 12, 2);

/// Tanggal November 2026.
DateTime nov(int h) => DateTime.utc(2026, 11, h);

/// Tanggal Desember 2026.
DateTime des(int h) => DateTime.utc(2026, 12, h);

/// Baris dengan level baku: zona 100 sampai 100 (tengah 100), SL 90 (risiko
/// 10), TP1 115 (1,5R), TP2 125 (2,5R).
BarisJurnal barisUji(
  String ticker,
  StatusSentuh? status, {
  DateTime? tanggal,
  ArahSwing? arah,
  int? keyakinan,
  double? zonaBawah = 100,
  double? zonaAtas = 100,
  double? sl = 90,
  double? tp1 = 115,
  double? tp2 = 125,
  String? id,
  String? menggantikanId,
  DateTime? entry,
  DateTime? tp1Tgl,
  DateTime? tp2Tgl,
  DateTime? slTgl,
  DateTime? batalTgl,
  DateTime? barTerakhir,
}) => BarisJurnal.susun(
  ticker: ticker,
  tanggal: tanggal ?? nov(23),
  hariAcuan: acuanFixture,
  id: id ?? 'id-$ticker',
  menggantikanId: menggantikanId,
  arah: arah,
  keyakinan: keyakinan,
  zonaBawah: zonaBawah,
  zonaAtas: zonaAtas,
  sl: sl,
  tp1: tp1,
  tp2: tp2,
  status: status,
  entryTanggal: entry,
  tp1Tanggal: tp1Tgl,
  tp2Tanggal: tp2Tgl,
  slTanggal: slTgl,
  batalTanggal: batalTgl,
  barTerakhir: barTerakhir ?? acuanFixture,
);

BarisJurnal _tp2(String t, DateTime tgl, {double? tp2 = 125, double? sl = 90}) =>
    barisUji(
      t,
      StatusSentuh.tp2Tersentuh,
      arah: ArahSwing.naik,
      keyakinan: 5,
      tp2: tp2,
      sl: sl,
      entry: nov(24),
      tp1Tgl: nov(24),
      tp2Tgl: tgl,
    );

BarisJurnal _tp1(String t, DateTime tgl, double tp1) => barisUji(
  t,
  StatusSentuh.tp1Tersentuh,
  arah: ArahSwing.sideways,
  keyakinan: 4,
  tp1: tp1,
  tp2: tp1 + 20,
  entry: nov(24),
  tp1Tgl: tgl,
);

BarisJurnal _sl(
  String t,
  DateTime tgl, {
  DateTime? tp1Tgl,
  double? tp2 = 125,
}) => barisUji(
  t,
  StatusSentuh.slTersentuh,
  arah: ArahSwing.turun,
  keyakinan: 1,
  tp2: tp2,
  entry: nov(24),
  tp1Tgl: tp1Tgl,
  slTgl: tgl,
);

BarisJurnal _lain(
  String t,
  StatusSentuh? status, {
  ArahSwing? arah,
  int? keyakinan = 2,
  DateTime? tanggal,
  DateTime? entry,
  DateTime? tp1Tgl,
  DateTime? tp2Tgl,
  DateTime? slTgl,
  DateTime? batalTgl,
  DateTime? barTerakhir,
  String? menggantikanId,
}) => barisUji(
  t,
  status,
  arah: arah,
  keyakinan: keyakinan,
  tanggal: tanggal,
  entry: entry,
  tp1Tgl: tp1Tgl,
  tp2Tgl: tp2Tgl,
  slTgl: slTgl,
  batalTgl: batalTgl,
  barTerakhir: barTerakhir,
  menggantikanId: menggantikanId,
);

/// 32 baris. Cacah: TP2 5 (satu tanpa SL), TP1 3, SL 7 (satu sesudah TP1,
/// satu tanpa TP2), menunggu 2, entry 3, terlewat 3, batal 3, ambigu 1,
/// kedaluwarsa 2, belum dievaluasi 2, tidak dikenal 1.
List<BarisJurnal> fixtureJurnal() => [
  // TP2: R 2,5 / 2,5 / 3,0 / 3,5 dan satu tanpa SL (R kosong).
  _tp2('AAAA', nov(25)),
  _tp2('BBBB', nov(26)),
  _tp2('CCCC', nov(27), tp2: 130),
  _tp2('DDDD', nov(30), tp2: 135),
  _tp2('EEEE', des(1), sl: null),
  // TP1: R 1,5 / 0,5 / 2,0.
  _tp1('FFFF', nov(26), 115),
  _tp1('GGGG', nov(27), 105),
  _tp1('HHHH', nov(30), 120),
  // SL: enam ber-R, satu tanpa TP2 (R kosong).
  _sl('IIII', nov(25)),
  _sl('JJJJ', nov(26)),
  _sl('KKKK', nov(27), tp1Tgl: nov(25)), // TP1 lalu SL
  _sl('LLLL', nov(30)),
  _sl('MMMM', des(1)),
  _sl('NNNN', des(2)),
  _sl('OOOO', des(2), tp2: null),
  // Menunggu.
  _lain('PPPP', StatusSentuh.menungguEntry, arah: ArahSwing.naik),
  _lain('QQQQ', StatusSentuh.menungguEntry, arah: ArahSwing.naik),
  // Entry: satu sudah jauh lebih dari 10 hari bursa, tetap berjalan.
  _lain(
    'RRRR',
    StatusSentuh.entryTersentuh,
    arah: ArahSwing.sideways,
    tanggal: nov(2),
    entry: nov(3),
  ),
  _lain(
    'SSSS',
    StatusSentuh.entryTersentuh,
    arah: ArahSwing.sideways,
    entry: nov(24),
  ),
  _lain(
    'TTTT',
    StatusSentuh.entryTersentuh,
    arah: ArahSwing.sideways,
    entry: nov(26),
  ),
  // Terlewat: satu hanya bertanggal TP2.
  _lain(
    'UUUU',
    StatusSentuh.terlewat,
    arah: ArahSwing.turun,
    tp1Tgl: nov(26),
  ),
  _lain(
    'VVVV',
    StatusSentuh.terlewat,
    arah: ArahSwing.turun,
    tp1Tgl: nov(25),
    tp2Tgl: nov(27),
  ),
  _lain(
    'WWWW',
    StatusSentuh.terlewat,
    arah: ArahSwing.turun,
    tp2Tgl: nov(27),
  ),
  // Batal: kena SL, tutup di bawah level, dan tanpa tanggal.
  _lain(
    'XXXX',
    StatusSentuh.batalSebelumEntry,
    arah: ArahSwing.turun,
    slTgl: nov(24),
  ),
  _lain(
    'YYYY',
    StatusSentuh.batalSebelumEntry,
    arah: ArahSwing.turun,
    batalTgl: nov(25),
  ),
  _lain('ZZZZ', StatusSentuh.batalSebelumEntry, arah: ArahSwing.turun),
  _lain(
    'ABCD',
    StatusSentuh.ambigu,
    arah: ArahSwing.turun,
    barTerakhir: nov(27),
  ),
  // Kedaluwarsa (hanya sebelum entry): 10 hari bursa.
  _lain(
    'BCDE',
    StatusSentuh.kedaluwarsa,
    arah: ArahSwing.turun,
    tanggal: nov(9),
    barTerakhir: nov(23),
  ),
  _lain(
    'CDEF',
    StatusSentuh.kedaluwarsa,
    arah: ArahSwing.turun,
    tanggal: nov(10),
    barTerakhir: nov(24),
  ),
  // Belum dievaluasi (salah satunya menggantikan analisa AAAA).
  _lain('DEFG', null, keyakinan: null, menggantikanId: 'id-AAAA'),
  _lain('EFGH', null, keyakinan: null),
  // Status tidak dikenal.
  _lain('FGHI', StatusSentuh.tidakDikenal, keyakinan: null),
];
