import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zystock/data/analisa_b/pengaturan_claude.dart';
import 'package:zystock/data/analisa_b/providers_penjalan_claude.dart';

const _path = r'C:\alat\claude.exe';

ProviderContainer _wadah(SharedPreferences? preferensi) {
  final c = ProviderContainer(
    overrides: [
      pengaturanClaudeSumberProvider.overrideWithValue(
        PengaturanClaude(preferensi),
      ),
    ],
  );
  addTearDown(c.dispose);
  return c;
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('menyimpan, membaca, dan menghapus path', () async {
    final preferensi = await SharedPreferences.getInstance();
    final pengaturan = PengaturanClaude(preferensi);
    expect(pengaturan.bacaPath(), isNull);

    await pengaturan.simpanPath('  "$_path"  ');
    expect(preferensi.getString(kunciPathClaude), _path);
    expect(pengaturan.bacaPath(), _path);

    await pengaturan.simpanPath('   ');
    expect(preferensi.containsKey(kunciPathClaude), isFalse);
    expect(pengaturan.bacaPath(), isNull);
  });

  test('tanpa SharedPreferences: null dan menulis tidak melempar', () async {
    const pengaturan = PengaturanClaude(null);
    await pengaturan.simpanPath(_path);
    expect(pengaturan.bacaPath(), isNull);
  });

  test('nilai tersimpan bertipe lain dianggap tidak diatur', () async {
    SharedPreferences.setMockInitialValues({kunciPathClaude: 3});
    final preferensi = await SharedPreferences.getInstance();
    expect(PengaturanClaude(preferensi).bacaPath(), isNull);
  });

  test('notifier membaca yang tersimpan, menyimpan, dan menghapus; '
      'pathClaudeDiaturProvider mengikuti', () async {
    SharedPreferences.setMockInitialValues({kunciPathClaude: _path});
    final preferensi = await SharedPreferences.getInstance();
    final c = _wadah(preferensi);
    final dengar = c.listen(pathClaudeDiaturProvider, (_, _) {});
    expect(dengar.read(), _path);

    c.read(pengaturanClaudeProvider.notifier).atur(r'D:\lain\claude.exe');
    await Future<void>.delayed(Duration.zero);
    expect(dengar.read(), r'D:\lain\claude.exe');
    expect(preferensi.getString(kunciPathClaude), r'D:\lain\claude.exe');

    c.read(pengaturanClaudeProvider.notifier).hapus();
    await Future<void>.delayed(Duration.zero);
    expect(dengar.read(), isNull);
    expect(preferensi.containsKey(kunciPathClaude), isFalse);
  });

  test('periksa path: kosong, bukan exe, tidak ada, ada', () {
    bool ada(String p) => p == _path;
    expect(periksaPathClaude('  ', ada), HasilPeriksaPathClaude.kosong);
    expect(
      periksaPathClaude(r'C:\alat\claude.cmd', ada),
      HasilPeriksaPathClaude.bukanExe,
    );
    // K-S15: nama berkas harus claude.exe (huruf besar kecil tidak dibedakan,
    // pemisah Windows atau garis miring sama saja, nama mirip ditolak).
    for (final salah in [
      r'C:\alat\node.exe',
      r'C:\alat\claude-lama.exe',
      r'C:\alat\xclaude.exe',
      r'C:\claude.exe\evil.exe',
      'claude.exe.exe',
    ]) {
      expect(
        periksaPathClaude(salah, ada),
        HasilPeriksaPathClaude.bukanClaudeExe,
        reason: salah,
      );
    }
    expect(
      periksaPathClaude(r'C:\x\CLAUDE.EXE', ada),
      HasilPeriksaPathClaude.tidakAda,
    );
    expect(
      periksaPathClaude('C:/x/claude.exe', ada),
      HasilPeriksaPathClaude.tidakAda,
    );
    expect(
      periksaPathClaude(r'C:\x\claude.exe', ada),
      HasilPeriksaPathClaude.tidakAda,
    );
    expect(periksaPathClaude('"$_path"', ada), HasilPeriksaPathClaude.ada);
  });
}
