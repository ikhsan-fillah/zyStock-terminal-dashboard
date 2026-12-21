import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/features/shell/bingkai_jendela.dart';
import 'package:zystock/features/shell/logo_zystock.dart';

void main() {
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

  testWidgets('logo zyStock tergambar dengan sisi yang diminta', (tester) async {
    await tester.pumpWidget(
      const Directionality(
        textDirection: TextDirection.ltr,
        child: Center(child: LogoZyStock(ukuran: 22)),
      ),
    );
    expect(tester.getSize(find.byType(LogoZyStock)), const Size(22, 22));
  });
}
