import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/broker/cakupan_hari.dart';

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

/// Keterangan cakupan untuk rentang selain Latest, mis.
/// `1M · 11 dari 21 hari bursa terisi`. Rentang 7D, 1M, 3M belum punya data di
/// database (K1, 22 Nov 2026), jadi [cakupan] null ditulis `7D · -` dan tidak
/// pernah 0. Latest tidak punya keterangan (null).
String? keteranganRentang(RentangBroker r, {CakupanHari? cakupan}) {
  if (r == RentangBroker.latest) return null;
  return (cakupan ?? const CakupanHari(terisi: 0, total: 0)).keterangan(
    r.label,
  );
}
