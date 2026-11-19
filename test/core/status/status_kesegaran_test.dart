import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/status/status_kesegaran.dart';

void main() {
  test('lima status sesuai CLAUDE.md aturan e, masing-masing punya tag teks',
      () {
    expect(StatusKesegaran.values.map((s) => s.name),
        ['segar', 'sebagian', 'basi', 'kosong', 'dimatikan']);
    expect(StatusKesegaran.values.map((s) => s.tag).toSet().length, 5);
  });
}
