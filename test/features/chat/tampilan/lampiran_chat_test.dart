// Lampiran gambar dan chip panel (tahap D5). Papan klip, pilih berkas, dan
// pengolah gambar ditiru; pengolah asli diuji di test/data/chat.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/chat/gambar_chat.dart';
import 'package:zystock/core/chat/panel_chat.dart';
import 'package:zystock/core/chat/pembaca_stream.dart';
import 'package:zystock/features/chat/tambahan_chat.dart';
import 'package:zystock/features/chat/tampilan/keadaan_tampilan_chat.dart';

import 'rakitan_chat.dart';

final _chipGambar = find.byKey(const Key('chip-gambar'));
final _windows = TargetPlatformVariant.only(TargetPlatform.windows);

String _isi(WidgetTester tester) =>
    tester.widget<TextField>(isianChat).controller!.text;

/// Teks di papan klip sistem.
void _papanKlipTeks(WidgetTester tester, String teks) {
  tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
    SystemChannels.platform,
    (call) async => switch (call.method) {
      'Clipboard.getData' => <String, Object?>{'text': teks},
      'Clipboard.hasStrings' => <String, Object?>{'value': true},
      _ => null,
    },
  );
  addTearDown(
    () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      null,
    ),
  );
}

Future<void> _tempel(WidgetTester tester) async {
  await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
  await tester.sendKeyEvent(LogicalKeyboardKey.keyV);
  await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
  await tester.pumpAndSettle();
}

Future<RakitanChat> _buka(WidgetTester tester) async {
  final r = RakitanChat();
  await r.pasang(tester);
  await r.buka(tester);
  return r;
}

void main() {
  testWidgets('Ctrl+V tanpa gambar menempel teks seperti biasa', (
    tester,
  ) async {
    _papanKlipTeks(tester, 'halo dari papan klip');
    await _buka(tester);
    await _tempel(tester);
    expect(_isi(tester), 'halo dari papan klip');
    expect(_chipGambar, findsNothing);
  }, variant: _windows);

  testWidgets('Ctrl+V gambar: chip dengan peringatan, teks tidak ditempel', (
    tester,
  ) async {
    _papanKlipTeks(tester, 'jangan ditempel');
    final r = await _buka(tester);
    r.sumberGambar.diPapanKlip = pngUji;
    await _tempel(tester);
    expect(_chipGambar, findsOneWidget);
    expect(find.text(peringatanKirimGambar), findsOneWidget);
    expect(_isi(tester), isEmpty);
  }, variant: _windows);

  testWidgets('Ctrl+V berkas gambar yang disalin dari Explorer', (
    tester,
  ) async {
    _papanKlipTeks(tester, '');
    final r = await _buka(tester);
    r.sumberGambar
      ..berkasDiPapanKlip = [r'C:\a.png']
      ..isi[r'C:\a.png'] = pngUji;
    await _tempel(tester);
    expect(_chipGambar, findsOneWidget);
  }, variant: _windows);

  testWidgets('berkas bukan gambar ditolak dengan pesan', (tester) async {
    final r = await _buka(tester);
    r.sumberGambar
      ..pilihan = r'C:\a.pdf'
      ..isi[r'C:\a.pdf'] = Uint8List.fromList('%PDF'.codeUnits);
    await tester.tap(aksiChat('Lampirkan gambar (atau tempel dengan Ctrl+V)'));
    await tester.pumpAndSettle();
    expect(find.text(pesanBukanGambar), findsOneWidget);
    expect(_chipGambar, findsNothing);
  });

  testWidgets('gambar terlalu besar ditolak dengan pesan', (tester) async {
    final r = await _buka(tester);
    r
      ..tolakGambar = pesanGambarTerlaluBesar
      ..sumberGambar.pilihan = 'a.png'
      ..sumberGambar.isi['a.png'] = pngUji;
    await tester.tap(aksiChat('Lampirkan gambar (atau tempel dengan Ctrl+V)'));
    await tester.pumpAndSettle();
    expect(find.text(pesanGambarTerlaluBesar), findsOneWidget);
    expect(_chipGambar, findsNothing);
  });

  testWidgets('lepas gambar', (tester) async {
    final r = await _buka(tester);
    r.sumberGambar
      ..pilihan = 'a.png'
      ..isi['a.png'] = pngUji;
    await tester.tap(aksiChat('Lampirkan gambar (atau tempel dengan Ctrl+V)'));
    await tester.pumpAndSettle();
    await tester.tap(aksiChat('Lepas gambar'));
    await tester.pumpAndSettle();
    expect(_chipGambar, findsNothing);
  });

  testWidgets('kirim hanya gambar: DARI GAMBAR, tanpa cek angka, data tidak '
      'ikut', (tester) async {
    final r = await _buka(tester);
    r.sumberGambar
      ..pilihan = 'a.png'
      ..isi['a.png'] = pngUji;
    await tester.tap(aksiChat('Lampirkan gambar (atau tempel dengan Ctrl+V)'));
    await tester.pumpAndSettle();
    await tester.tap(aksiChat('Kirim (Enter)'));
    await tester.pumpAndSettle();
    expect(_chipGambar, findsNothing);
    final p = r.penjalan.permintaan.single;
    expect(p.gambarPng, pngUji);
    expect(p.teks, isNot(contains('data BBCA')));
    await r.jawab(tester, 'Dari gambar: harga 9.999.');
    expect(find.text('DARI GAMBAR'), findsOneWidget);
    expect(find.text('Tidak dicek dengan data app'), findsOneWidget);
    expect(memuat('9.999 ?'), findsNothing);
    expect(find.byKey(const Key('gambar-pesan')), findsOneWidget);
    expect(
      find.text('Angka dari gambar bisa meleset. Cek chart aslinya.'),
      findsOneWidget,
    );
  });

  testWidgets('sertakan data dicentang: data ikut', (tester) async {
    final r = await _buka(tester);
    r.sumberGambar
      ..pilihan = 'a.png'
      ..isi['a.png'] = pngUji;
    await tester.tap(aksiChat('Lampirkan gambar (atau tempel dengan Ctrl+V)'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sertakan data BBCA'));
    await tester.pumpAndSettle();
    await r.tulis(tester, 'ini?');
    expect(r.penjalan.permintaan.single.teks, contains('data BBCA'));
    await r.kirim(tester, const ChatGagal(rincian: 'x'));
  });

  testWidgets('dari panel: chip, 3 saran, nama panel ikut terkirim', (
    tester,
  ) async {
    final r = RakitanChat();
    await r.pasang(tester);
    r.wadah
        .read(tampilanChatProvider.notifier)
        .bukaPanel('^JKSE', PanelChat.statusData);
    await tester.pumpAndSettle();
    expect(find.text('Panel Status data hari ini'), findsOneWidget);
    expect(find.text('Mau tanya apa soal panel ini?'), findsOneWidget);
    for (final s in PanelChat.statusData.saran('^JKSE')) {
      expect(find.text(s), findsOneWidget);
    }
    await tester.tap(find.text(PanelChat.statusData.saran('^JKSE').first));
    await tester.pumpAndSettle();
    expect(
      r.penjalan.permintaan.single.teks,
      contains('Pertanyaan tentang panel: Status data hari ini'),
    );
    // Chip habis dipakai; namanya tampil di atas pertanyaan.
    expect(aksiChat('Lepas panel'), findsNothing);
    expect(find.text('Panel Status data hari ini'), findsOneWidget);
    await r.jawab(tester, 'ok');
  });

  testWidgets('lepas chip panel', (tester) async {
    final r = RakitanChat();
    await r.pasang(tester);
    r.wadah
        .read(tampilanChatProvider.notifier)
        .bukaPanel('^JKSE', PanelChat.statusData);
    await tester.pumpAndSettle();
    await tester.tap(aksiChat('Lepas panel'));
    await tester.pumpAndSettle();
    expect(find.text('Panel Status data hari ini'), findsNothing);
    expect(find.text('Mau tanya apa soal IHSG?'), findsOneWidget);
  });

  testWidgets('pertanyaan menulis data apa yang ikut dikirim', (tester) async {
    final r = RakitanChat()
      ..tambahan = const [
        TambahanChat('MMIX', 'data mmix'),
        TambahanChat('Watchlist', 'ringkasan'),
      ];
    await r.pasang(tester);
    await r.buka(tester);
    expect(find.textContaining('Sebut kode saham lain'), findsOneWidget);
    await r.tulis(tester, 'MMIX gimana?');
    await r.jawab(tester, 'ok');
    expect(find.text('Data ikut: MMIX, Watchlist'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
