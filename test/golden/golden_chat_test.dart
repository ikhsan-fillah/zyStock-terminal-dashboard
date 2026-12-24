// Golden kotak chat untuk enam keadaan artboard 8b (tahap D4).
//
// Fonta IBM Plex dimuat oleh flutter_test_config; ikon tampil sebagai kotak.
// Perbarui HANYA dengan sengaja lewat `flutter test --update-goldens
// test/golden`, lalu tinjau gambarnya.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/chat/pembaca_stream.dart';
import 'package:zystock/core/swing/analisa_b/penyebab_gagal.dart';

import '../features/chat/tampilan/rakitan_chat.dart';

const _ukuran = Size(460, 640);

Future<void> _cocokkan(String nama) => expectLater(
  find.byType(MaterialApp),
  matchesGoldenFile('goldens/chat_$nama.png'),
);

void main() {
  Future<RakitanChat> buka(WidgetTester tester, {bool claudeAda = true}) async {
    final r = RakitanChat(claudeAda: claudeAda);
    await r.pasang(tester, ukuran: _ukuran);
    await r.buka(tester);
    return r;
  }

  testWidgets('golden chat baru', (tester) async {
    await buka(tester);
    await _cocokkan('baru');
  });

  testWidgets('golden chat umum', (tester) async {
    final r = RakitanChat()..watchlist = const ['BBCA', 'BBRI', 'MMIX'];
    await r.pasang(tester, ukuran: _ukuran);
    await r.ketukTombol(tester);
    await _cocokkan('umum');
  });

  testWidgets('golden chat menjawab', (tester) async {
    final r = await buka(tester);
    await r.tulis(tester, 'Ringkas kondisi teknikal BBCA');
    await r.kirim(tester, const ChatPotongan('BBCA ditutup **8.000**.'));
    await _cocokkan('menjawab');
  });

  testWidgets('golden chat selesai', (tester) async {
    final r = await buka(tester);
    await r.tulis(tester, 'Ringkas kondisi teknikal BBCA');
    await r.jawab(
      tester,
      'BBCA ditutup **8.000**.\n\n- MACD masih negatif.\n\n'
      'Area berikutnya sekitar 7.650.',
    );
    await _cocokkan('selesai');
  });

  testWidgets('golden chat riwayat', (tester) async {
    final r = await buka(tester);
    await r.tulis(tester, 'Ringkas kondisi teknikal BBCA');
    await r.jawab(tester, 'Baik.');
    await tester.tap(aksiChat('Riwayat chat'));
    await tester.pumpAndSettle();
    await _cocokkan('riwayat');
  });

  testWidgets('golden chat gagal', (tester) async {
    final r = await buka(tester);
    await r.tulis(tester, 'Ringkas kondisi teknikal BBCA');
    await r.kirim(
      tester,
      const ChatGagal(rincian: 'Not logged in', penyebab: PenyebabGagal.login),
    );
    await _cocokkan('gagal');
  });

  testWidgets('golden chat dimatikan', (tester) async {
    await buka(tester, claudeAda: false);
    await _cocokkan('dimatikan');
  });
}
