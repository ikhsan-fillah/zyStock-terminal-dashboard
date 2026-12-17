/// Cacah, win rate, dan R rata-rata jurnal swing. Murni Dart.
///
/// Definisi win rate dan R adalah USULAN D1 sampai D4 (belum disetujui
/// Ikhsan), kecuali "TP1 lalu SL = SL" (keputusan Ikhsan 4 Des 2026, sudah
/// terpenuhi karena status yang dibaca adalah status terakhir).
library;

import '../istilah_swing.dart';
import '../ringkasan_hasil.dart';
import '../status_sentuh.dart';
import '../wilson.dart';
import 'baris_jurnal.dart';

/// Cacah satu kumpulan baris jurnal.
class RingkasanJurnal {
  const RingkasanJurnal._(this._cacah, this.total, this.nR, this._jumlahR);

  /// Menghitung ringkasan dari [baris].
  factory RingkasanJurnal.dari(Iterable<BarisJurnal> baris) {
    final cacah = <StatusSentuh?, int>{};
    var total = 0;
    var nR = 0;
    var jumlahR = 0.0;
    for (final b in baris) {
      total++;
      cacah[b.status] = (cacah[b.status] ?? 0) + 1;
      final r = b.r;
      if (r != null) {
        nR++;
        jumlahR += r;
      }
    }
    return RingkasanJurnal._(cacah, total, nR, jumlahR);
  }

  final Map<StatusSentuh?, int> _cacah;

  /// Jumlah semua baris (kolom "Analisa" / "n").
  final int total;

  /// Jumlah baris yang punya R.
  final int nR;

  final double _jumlahR;

  int _n(StatusSentuh? s) => _cacah[s] ?? 0;

  /// Menunggu entry.
  int get menunggu => _n(StatusSentuh.menungguEntry);

  /// Entry tersentuh, belum ada TP atau SL.
  int get entry => _n(StatusSentuh.entryTersentuh);

  /// TP1 tersentuh (belum final).
  int get tp1 => _n(StatusSentuh.tp1Tersentuh);

  /// TP2 tersentuh.
  int get tp2 => _n(StatusSentuh.tp2Tersentuh);

  /// Kena SL.
  int get sl => _n(StatusSentuh.slTersentuh);

  /// Terlewat.
  int get terlewat => _n(StatusSentuh.terlewat);

  /// Batal sebelum entry.
  int get batal => _n(StatusSentuh.batalSebelumEntry);

  /// Ambigu.
  int get ambigu => _n(StatusSentuh.ambigu);

  /// Kedaluwarsa.
  int get kedaluwarsa => _n(StatusSentuh.kedaluwarsa);

  /// Analisa tanpa baris status.
  int get belumDievaluasi => _n(null);

  /// Status yang teksnya tidak dikenal (tidak masuk kelompok mana pun).
  int get tidakDikenal => _n(StatusSentuh.tidakDikenal);

  /// Baris yang statusnya diketahui.
  int get dievaluasi => total - belumDievaluasi - tidakDikenal;

  /// Tile "Berjalan": menunggu + entry (TP1 punya tile sendiri).
  int get berjalan => menunggu + entry;

  /// Tile "Lainnya": batal + ambigu + kedaluwarsa.
  int get lainnya => batal + ambigu + kedaluwarsa;

  /// Kolom "Entry": pernah masuk zona.
  int get pernahEntry => entry + tp1 + tp2 + sl;

  /// TP1 + TP2.
  int get menang => tp1 + tp2;

  /// Penyebut win rate: TP1 + TP2 + SL.
  int get penyebut => menang + sl;

  /// Win rate 0 sampai 1, atau null bila penyebut nol.
  double? get winRate => penyebut == 0 ? null : menang / penyebut;

  /// Selang Wilson 95% untuk win rate, atau null bila penyebut nol.
  IntervalWilson? get selang => wilsonInterval(menang, penyebut);

  /// Rata-rata R, atau null bila tidak ada baris ber-R.
  double? get rataR => nR == 0 ? null : _jumlahR / nR;

  /// Penyebut win rate di bawah [ambangNKecilSwing] (USULAN D4).
  bool get nKecilWinRate => penyebut < ambangNKecilSwing;

  /// Jumlah R di bawah [ambangNKecilSwing] (USULAN D4).
  bool get nKecilR => nR < ambangNKecilSwing;
}

/// Ringkasan per arah. Selalu berisi ketiga arah (n boleh 0). Baris tanpa
/// arah tidak masuk baris mana pun.
Map<ArahSwing, RingkasanJurnal> ringkasanPerArah(
  Iterable<BarisJurnal> baris,
) => {
  for (final a in ArahSwing.values)
    a: RingkasanJurnal.dari(baris.where((b) => b.arah == a)),
};

/// Ringkasan per keyakinan 1 sampai [jumlahTingkatKeyakinan]. Baris tanpa
/// keyakinan tidak masuk baris mana pun.
Map<int, RingkasanJurnal> ringkasanPerKeyakinan(Iterable<BarisJurnal> baris) =>
    {
      for (var k = 1; k <= jumlahTingkatKeyakinan; k++)
        k: RingkasanJurnal.dari(baris.where((b) => b.keyakinan == k)),
    };
