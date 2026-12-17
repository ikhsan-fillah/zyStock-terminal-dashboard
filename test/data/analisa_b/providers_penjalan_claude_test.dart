import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/config/app_config.dart';
import 'package:zystock/data/analisa_b/penjalan_claude_contoh.dart';
import 'package:zystock/data/analisa_b/penjalan_claude_live.dart';
import 'package:zystock/data/analisa_b/providers_penjalan_claude.dart';
import 'package:zystock/data/repositories/providers.dart';

void main() {
  ProviderContainer wadah(String mode) {
    final c = ProviderContainer(
      overrides: [
        appConfigProvider.overrideWithValue(
          AppConfig(
            supabaseUrl: '',
            supabasePublishableKey: '',
            modeMentah: mode,
          ),
        ),
      ],
    );
    addTearDown(c.dispose);
    return c;
  }

  test('mode sample memakai tiruan, bukan claude sungguhan', () {
    final c = wadah('sample');
    expect(c.read(penjalanClaudeProvider), isA<PenjalanClaudeContoh>());
    expect(c.read(peringatanEnvTerlarangProvider), isFalse);
  });

  test('mode live memakai penjalan live', () {
    final c = wadah('live');
    expect(c.read(penjalanClaudeProvider), isA<PenjalanClaudeLive>());
  });

  test('path claude manual: atur dan kosongkan', () {
    final c = wadah('sample');
    expect(c.read(pathClaudeManualProvider), isNull);
    c.read(pathClaudeManualProvider.notifier).atur('  D:/x/claude.exe ');
    expect(c.read(pathClaudeManualProvider), 'D:/x/claude.exe');
    c.read(pathClaudeManualProvider.notifier).atur('  ');
    expect(c.read(pathClaudeManualProvider), isNull);
  });
}
