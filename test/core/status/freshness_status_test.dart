import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/status/freshness_status.dart';

void main() {
  test('lima status sesuai CLAUDE.md aturan e', () {
    expect(FreshnessStatus.values.map((s) => s.name),
        ['segar', 'sebagian', 'basi', 'kosong', 'dimatikan']);
  });

  test('tiap status punya label teks unik dan ikon bentuk', () {
    expect(FreshnessStatus.values.map((s) => s.label).toSet().length, 5);
    expect(FreshnessStatus.segar.ikon, '●');
    expect(FreshnessStatus.sebagian.ikon, '◐');
    expect(FreshnessStatus.basi.ikon, '◐');
    expect(FreshnessStatus.kosong.ikon, '○');
    expect(FreshnessStatus.dimatikan.ikon, '○');
  });
}
