/// Chat terpasang di app desktop penuh: ShellPage, "/" di kolom chat, dan
/// keluar app (CH5, CH17).
library;

import 'dart:async';
import 'dart:ui' show AppExitResponse;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/features/shell/bar_status.dart';
import 'package:zystock/app.dart';
import 'package:zystock/core/chat/model_chat.dart';
import 'package:zystock/core/chat/pembaca_stream.dart';
import 'package:zystock/core/chat/penjalan_chat.dart';
import 'package:zystock/core/config/app_config.dart';
import 'package:zystock/data/chat/providers_chat.dart';
import 'package:zystock/data/repositories/providers.dart';
import 'package:zystock/features/chat/chat_notifier.dart';
import 'package:zystock/features/shell/router.dart';
import 'package:zystock/features/shell/rute.dart';
import 'package:zystock/features/swing/analisa_b/analisa_b_notifier.dart';
import 'package:zystock/features/swing/analisa_b/keadaan_analisa_b.dart';

import '../../shell/fake_auth.dart';
import '../../shell/fake_harga.dart';

class _Penjalan implements PenjalanChat {
  StreamController<KejadianChat>? aktif;
  int dihentikanSemua = 0;

  @override
  Stream<KejadianChat> jalankan(PermintaanChat p, {TokenBatalClaude? batal}) {
    final keluar = aktif = StreamController<KejadianChat>();
    unawaited(batal?.saatBatal.then((_) => keluar.close()));
    return keluar.stream;
  }

  @override
  Future<void> hentikanSemua() async => dihentikanSemua++;
}

class _Alur extends AnalisaBNotifier {
  _Alur(this.awal);

  final KeadaanAnalisaB awal;

  @override
  KeadaanAnalisaB build() => awal;

  @override
  Future<void> hentikanSemua() async {}
}

final _tombol = find.byKey(const Key('tombol-chat'));
final _isian = find.byKey(const Key('isian-chat'));

Future<ProviderContainer> _buka(
  WidgetTester tester,
  _Penjalan penjalan, {
  KeadaanAnalisaB analisa = const AnalisaBSiap(),
}) async {
  // Orbit beranimasi terus; mulai dari tab lain.
  final ruteLama = rutAwalUji;
  rutAwalUji = rutSwing;
  addTearDown(() => rutAwalUji = ruteLama);
  tester.view.physicalSize = const Size(1440, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        appConfigProvider.overrideWithValue(
          const AppConfig(
            supabaseUrl: '',
            supabasePublishableKey: '',
            modeMentah: 'sample',
          ),
        ),
        hargaRepositoryProvider.overrideWithValue(const HargaTiruan()),
        analisaBProvider.overrideWith(() => _Alur(analisa)),
        penjalanChatProvider.overrideWithValue(penjalan),
        teksSistemChatProvider.overrideWith((ref) async => 'sistem'),
      ],
      child: const ZyStockApp(),
    ),
  );
  await tester.pumpAndSettle();
  return ProviderScope.containerOf(tester.element(_tombol));
}

/// Memulai satu jawaban yang belum selesai.
Future<void> _tanya(WidgetTester tester, ProviderContainer wadah) async {
  unawaited(wadah.read(chatProvider.notifier).kirim('BBCA', 'harga?'));
  await tester.pumpAndSettle();
  expect(wadah.read(chatProvider).kodeMenjawab, 'BBCA');
}

void main() {
  testWidgets('tombol chat ada di halaman app', (tester) async {
    await _buka(tester, _Penjalan());
    expect(_tombol, findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('tidak tampil di layar login', (tester) async {
    await tester.pumpWidget(bungkusLive(AuthTiruan(), const ZyStockApp()));
    await tester.pumpAndSettle();
    expect(find.byType(BarStatus), findsNothing);
    expect(_tombol, findsNothing);
  });

  testWidgets('"/" di kolom chat tidak memindah fokus ke bar perintah', (
    tester,
  ) async {
    await _buka(tester, _Penjalan());
    await tester.tap(_tombol);
    await tester.pumpAndSettle();
    expect(_isian, findsOneWidget);
    final sebelum = FocusManager.instance.primaryFocus;
    expect(sebelum?.debugLabel, 'isian chat');
    await tester.sendKeyEvent(LogicalKeyboardKey.slash);
    await tester.pumpAndSettle();
    expect(FocusManager.instance.primaryFocus, same(sebelum));
  });

  testWidgets('CH5: keluar saat menjawab menghentikan proses dan menyimpan '
      'potongannya, tanpa dialog', (tester) async {
    final penjalan = _Penjalan();
    final wadah = await _buka(tester, penjalan);
    await _tanya(tester, wadah);
    penjalan.aktif!.add(const ChatPotongan('separuh'));
    await tester.pumpAndSettle();

    final jawab = tester.binding.handleRequestAppExit();
    await tester.pumpAndSettle();
    expect(await jawab, AppExitResponse.exit);
    expect(find.byType(Dialog), findsNothing);
    expect(penjalan.dihentikanSemua, 1);
    final chat = wadah.read(chatProvider).chatUntuk('BBCA')!;
    expect(chat.pesan.last.teks, 'separuh');
    expect(chat.pesan.last.status, StatusPesanChat.dihentikan);
    expect((await wadah.read(riwayatChatProvider).baca(chat.id)), isNotNull);
  });

  testWidgets('CH5: batal keluar di dialog analisa: jawaban chat tetap '
      'berjalan', (tester) async {
    final penjalan = _Penjalan();
    final wadah = await _buka(
      tester,
      penjalan,
      analisa: const AnalisaBBerjalan(
        ticker: 'BBCA',
        tahap: TahapAnalisaB.analisa,
        detik: 3,
      ),
    );
    await _tanya(tester, wadah);

    final jawab = tester.binding.handleRequestAppExit();
    await tester.pumpAndSettle();
    expect(penjalan.dihentikanSemua, 0, reason: 'dialog masih terbuka');
    expect(wadah.read(chatProvider).kodeMenjawab, 'BBCA');
    await tester.tap(find.text('Tetap buka'));
    await tester.pumpAndSettle();
    expect(await jawab, AppExitResponse.cancel);
    expect(penjalan.dihentikanSemua, 0);
    expect(wadah.read(chatProvider).kodeMenjawab, 'BBCA');
    expect(penjalan.aktif!.isClosed, isFalse);
  });

  testWidgets('CH5: "Keluar" di dialog analisa juga menghentikan chat', (
    tester,
  ) async {
    final penjalan = _Penjalan();
    final wadah = await _buka(
      tester,
      penjalan,
      analisa: const AnalisaBBerjalan(
        ticker: 'BBCA',
        tahap: TahapAnalisaB.analisa,
        detik: 3,
      ),
    );
    await _tanya(tester, wadah);

    final jawab = tester.binding.handleRequestAppExit();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Keluar'));
    await tester.pumpAndSettle();
    expect(await jawab, AppExitResponse.exit);
    expect(penjalan.dihentikanSemua, 1);
    expect(wadah.read(chatProvider).kodeMenjawab, isNull);
  });
}
