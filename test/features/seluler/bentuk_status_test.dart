import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/status/freshness_status.dart';
import 'package:zystock/ui/tema_seluler/komponen_seluler.dart';

const _warna = Color(0xFFFFFFFF);

Future<void> _gambar(WidgetTester tester, FreshnessStatus status) =>
    tester.pumpWidget(Center(child: BentukStatus(status, warna: _warna)));

void main() {
  testWidgets('dimatikan digambar ⊘: lingkaran dengan garis miring "/"', (
    tester,
  ) async {
    await _gambar(tester, FreshnessStatus.dimatikan);
    // Koordinat pada kanvas 16 x 16, sebelum diperkecil ke ukuran widget.
    const d = 5.6 * 0.7071067811865476;
    expect(
      find.byType(BentukStatus),
      paints
        ..circle(radius: 5.6, style: PaintingStyle.stroke)
        ..line(
          p1: const Offset(8 - d, 8 + d),
          p2: const Offset(8 + d, 8 - d),
          color: _warna,
        ),
    );
  });

  testWidgets('hanya dimatikan yang bergaris; kosong tetap ○ polos', (
    tester,
  ) async {
    for (final s in FreshnessStatus.values) {
      await _gambar(tester, s);
      expect(
        find.byType(BentukStatus),
        s == FreshnessStatus.dimatikan
            ? (paints..line())
            : isNot(paints..line()),
        reason: s.name,
      );
    }
  });

  test('glif desktop tidak ikut berubah: dimatikan tetap ○', () {
    expect(FreshnessStatus.dimatikan.ikon, '○');
    expect(FreshnessStatus.kosong.ikon, '○');
  });
}
