import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/broker/cakupan_hari.dart';
import '../../../core/format/format_tanggal.dart';

/// Rentang panel broker Detail: Latest, 7D, 1M, 3M (PUTUSAN 22 Nov).
enum RentangBroker {
  /// Hari terbaru.
  latest('Latest'),

  /// 7 hari.
  d7('7D'),

  /// 1 bulan.
  m1('1M'),

  /// 3 bulan.
  m3('3M');

  const RentangBroker(this.label);

  /// Label tampilan.
  final String label;
}

/// Satu state rentang yang dipakai bersama panel Broker summary dan Big
/// player vs ritel.
class RentangBrokerNotifier extends Notifier<RentangBroker> {
  @override
  RentangBroker build() => RentangBroker.latest;

  /// Mengganti rentang.
  void pilih(RentangBroker r) => state = r;
}

/// Rentang broker terpilih (bersama).
final rentangBrokerProvider =
    NotifierProvider<RentangBrokerNotifier, RentangBroker>(
      RentangBrokerNotifier.new,
    );

/// Keterangan rentang di bawah pemilih: tanggal batch bila ada
/// (`7D · 14 Nov 2026 – 20 Nov 2026`), "gagal dibaca" bila [galat], selain itu
/// `7D · -`. Null untuk Latest. Dipakai Broker summary dan Big player vs ritel.
String? teksKetRentang(
  RentangBroker r, {
  DateTime? mulai,
  DateTime? akhir,
  bool galat = false,
}) {
  if (r == RentangBroker.latest) return null;
  if (galat) return '${r.label} · gagal dibaca';
  if (mulai != null) {
    return '${r.label} · ${formatTanggal(mulai)} – ${formatTanggal(akhir)}';
  }
  return keteranganRentang(r);
}

/// Keterangan cakupan untuk rentang selain Latest, mis.
/// `1M · 11 dari 21 hari bursa terisi`. Tanpa [cakupan] ditulis `7D · -` dan
/// tidak pernah 0. Latest tidak punya keterangan (null).
String? keteranganRentang(RentangBroker r, {CakupanHari? cakupan}) {
  if (r == RentangBroker.latest) return null;
  return (cakupan ?? const CakupanHari(terisi: 0, total: 0)).keterangan(
    r.label,
  );
}
