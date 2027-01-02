import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:window_manager/window_manager.dart';
import 'package:zystock/features/shell/bingkai_jendela.dart';
import 'package:zystock/features/shell/logo_zystock.dart';

class _JendelaTiruan extends Fake implements Window {
  @override
  bool isVisible = false;

  @override
  TitleBarStyle titleBarStyle = TitleBarStyle.normal;
}

void main() {
  test('bilah bawaan: jendela yang belum tampil tidak diubah', () {
    // Mengubah bilah sebelum runner menampilkan jendela membuat jendelanya
    // tidak pernah tampil atau tinggal putih.
    final jendela = _JendelaTiruan();
    expect(sembunyikanBilah(jendela), isFalse);
    expect(jendela.titleBarStyle, TitleBarStyle.normal);

    jendela.isVisible = true;
    expect(sembunyikanBilah(jendela), isTrue);
    expect(jendela.titleBarStyle, TitleBarStyle.hidden);
  });

  test('bilah bawaan: jendela belum ditemukan, coba lagi', () {
    expect(sembunyikanBilah(null), isFalse);
  });

  testWidgets('tanpa bingkai, penanda tidak ada (tes dan HP)', (tester) async {
    BingkaiJendelaScope? ditemukan = BingkaiJendelaScope(
      barShellAda: ValueNotifier(false),
      child: const SizedBox(),
    );
    await tester.pumpWidget(
      Builder(
        builder: (context) {
          ditemukan = BingkaiJendelaScope.maybeOf(context);
          return const SizedBox();
        },
      ),
    );
    expect(ditemukan, isNull);
  });

  testWidgets('dengan penanda, bar shell bisa mengubah status', (tester) async {
    final barShellAda = ValueNotifier<bool>(false);
    BingkaiJendelaScope? ditemukan;
    await tester.pumpWidget(
      BingkaiJendelaScope(
        barShellAda: barShellAda,
        child: Builder(
          builder: (context) {
            ditemukan = BingkaiJendelaScope.maybeOf(context);
            return const SizedBox();
          },
        ),
      ),
    );
    expect(ditemukan, isNotNull);
    ditemukan!.barShellAda.value = true;
    expect(barShellAda.value, isTrue);
  });

  testWidgets('bilah bawaan: diulang sampai jendelanya ketemu', (tester) async {
    var panggilan = 0;
    // Jendela baru ketemu pada percobaan ketiga.
    final timer = ulangiSampaiBerhasil(() => ++panggilan == 3);
    expect(panggilan, 1);

    await tester.pump(jedaCobaBilah);
    await tester.pump(jedaCobaBilah);
    expect(panggilan, 3);

    await tester.pump(jedaCobaBilah * 5);
    expect(panggilan, 3, reason: 'berhenti setelah berhasil');
    expect(timer?.isActive, isFalse);
  });

  testWidgets('bilah bawaan: langsung berhasil, tanpa timer', (tester) async {
    expect(ulangiSampaiBerhasil(() => true), isNull);
  });

  testWidgets('logo zyStock tergambar dengan sisi yang diminta', (
    tester,
  ) async {
    await tester.pumpWidget(
      const Directionality(
        textDirection: TextDirection.ltr,
        child: Center(child: LogoZyStock(ukuran: 22)),
      ),
    );
    expect(tester.getSize(find.byType(LogoZyStock)), const Size(22, 22));
  });
}
