import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/config/app_config.dart';
import 'package:zystock/data/analisa_b/deteksi_claude.dart';
import 'package:zystock/data/repositories/providers.dart';

// Tidak ada claude sungguhan: pencarian dan `--version` selalu tiruan.
const _path = r'C:\alat\claude.exe';

DeteksiClaudeLive _deteksi({
  String? path = _path,
  int kode = 0,
  String stdout = '2.1.347 (Claude Code)\n',
  bool lempar = false,
  void Function(String, Map<String, String>)? catat,
}) => DeteksiClaudeLive(
  lingkunganInduk: const {'PATH': 'x', 'ANTHROPIC_UJI': 'y'},
  cari: (_) async => path,
  jalankanVersi: (p, env) async {
    catat?.call(p, env);
    if (lempar) throw StateError('gagal');
    return (kode: kode, stdout: stdout);
  },
);

void main() {
  test('ketemu dan versi terbaca; environment anak disaring (G7)', () async {
    Map<String, String>? env;
    final info = await _deteksi(catat: (_, e) => env = e).deteksi();
    expect(info, const InfoClaude(path: _path, versi: '2.1.347'));
    expect(info.ada, isTrue);
    expect(env, {'PATH': 'x'});
  });

  test('tidak ketemu: tidak ada, --version tidak dijalankan', () async {
    var dipanggil = 0;
    final info = await _deteksi(
      path: null,
      catat: (_, _) => dipanggil++,
    ).deteksi();
    expect(info, InfoClaude.tidakAda);
    expect(dipanggil, 0);
  });

  test('versi gagal (kode keluar, keluaran aneh, galat): tidak ada', () async {
    for (final d in [
      _deteksi(kode: 1),
      _deteksi(stdout: 'bukan versi'),
      _deteksi(lempar: true),
    ]) {
      final info = await d.deteksi();
      expect(info.ada, isFalse);
      expect(info.path, _path);
    }
  });

  test('pencarian melempar: tidak ada', () async {
    final d = DeteksiClaudeLive(
      lingkunganInduk: const {},
      cari: (_) async => throw StateError('x'),
    );
    expect(await d.deteksi(), InfoClaude.tidakAda);
  });

  test('mode live tanpa pemasangan dari main tidak menjalankan claude', () {
    final c = ProviderContainer(
      overrides: [
        appConfigProvider.overrideWithValue(
          const AppConfig(
            supabaseUrl: 'https://contoh.invalid',
            supabasePublishableKey: 'kunci-uji',
            modeMentah: 'live',
          ),
        ),
      ],
    );
    addTearDown(c.dispose);
    final d = c.read(deteksiClaudeProvider);
    expect(d, isA<DeteksiClaudeContoh>());
    expect((d as DeteksiClaudeContoh).hasil, InfoClaude.tidakAda);
  });
}
