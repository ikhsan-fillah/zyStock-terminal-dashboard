import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/chat/uuid.dart';

void main() {
  // `--session-id` menolak yang bukan UUID, dan hapus hanya menerima UUID.
  test('bentuk UUID versi 4 dan tidak berulang', () {
    final semua = {for (var i = 0; i < 500; i++) uuidV4()};
    expect(semua, hasLength(500));
    final pola = RegExp(
      r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$',
    );
    expect(semua.where((u) => !pola.hasMatch(u)), isEmpty);
  });
}
