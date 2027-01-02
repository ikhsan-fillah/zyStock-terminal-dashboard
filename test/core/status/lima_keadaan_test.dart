import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/broker/keadaan_broker.dart';
import 'package:zystock/core/status/freshness_status.dart';

/// N1: lima keadaan (aturan e) harus punya tag teks dan ikon bentuk, supaya
/// Detail, Pemindai, dan Peta panas tidak bergantung pada warna saja
/// (aturan f).
void main() {
  test('tepat lima keadaan, masing-masing punya label teks dan ikon', () {
    expect(FreshnessStatus.values.map((s) => s.name), [
      'segar',
      'sebagian',
      'basi',
      'kosong',
      'dimatikan',
    ]);
    for (final s in FreshnessStatus.values) {
      expect(s.label, isNotEmpty);
      expect(s.ikon, isNotEmpty);
    }
    expect(
      FreshnessStatus.values.map((s) => s.label).toSet().length,
      5,
      reason: 'label tiap keadaan harus berbeda',
    );
  });

  test('setiap keadaan broker terpetakan ke satu status', () {
    final dipetakan = KeadaanBroker.values.map((k) => k.status).toSet();
    expect(dipetakan, FreshnessStatus.values.toSet());
  });
}
