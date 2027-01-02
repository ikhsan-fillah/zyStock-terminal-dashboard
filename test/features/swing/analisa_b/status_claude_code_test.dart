import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/status/freshness_status.dart';
import 'package:zystock/data/analisa_b/deteksi_claude.dart';
import 'package:zystock/features/swing/analisa_b/keadaan_analisa_b.dart';
import 'package:zystock/features/swing/analisa_b/status_claude_code.dart';

const _ada = InfoClaude(path: r'C:\alat\claude.exe', versi: '2.1.347');

StatusClaudeCode _peta({
  InfoClaude info = _ada,
  bool env = false,
  KeadaanAnalisaB keadaan = const AnalisaBSiap(),
  int? terpakai = 1,
}) => petaStatusClaudeCode(
  info: info,
  peringatanEnv: env,
  keadaan: keadaan,
  terpakaiHariIni: terpakai,
);

void main() {
  test('siap: segar, pemakaian hari ini, versi di rincian', () {
    final s = _peta();
    expect(s.status, FreshnessStatus.segar);
    expect(s.label, 'SIAP');
    expect(s.keterangan, '1/10 hari ini');
    expect(s.rincian, contains('v2.1.347'));
  });

  test('jumlah belum terbaca ditulis "-", bukan 0; nol ditulis 0', () {
    expect(_peta(terpakai: null).keterangan, '-/10 hari ini');
    expect(_peta(terpakai: 0).keterangan, '0/10 hari ini');
  });

  test('kuota penuh: dimatikan', () {
    final s = _peta(terpakai: 10);
    expect(s.status, FreshnessStatus.dimatikan);
    expect(s.label, 'KUOTA HABIS');
  });

  test('berjalan: sebagian, saham dan tahap; juga saat membatalkan', () {
    const jalan = AnalisaBBerjalan(
      ticker: 'BBCA',
      tahap: TahapAnalisaB.analisa,
      detik: 9,
    );
    final s = _peta(keadaan: jalan, terpakai: 10);
    expect(s.status, FreshnessStatus.sebagian);
    expect(s.label, 'BERJALAN');
    expect(s.keterangan, 'BBCA · tahap 2/4');
    expect(
      _peta(keadaan: jalan.salin(membatalkan: true)).keterangan,
      'BBCA · membatalkan',
    );
  });

  test('variabel ANTHROPIC_ di Windows (G7): dimatikan dengan peringatan', () {
    final s = _peta(env: true);
    expect(s.status, FreshnessStatus.dimatikan);
    expect(s.label, 'PERINGATAN');
    expect(s.rincian, contains('ANTHROPIC_'));
  });

  test('tidak ketemu atau versi tidak terbaca: kosong', () {
    final a = _peta(info: InfoClaude.tidakAda, env: true);
    expect(a.status, FreshnessStatus.kosong);
    expect(a.label, 'TIDAK ADA');
    expect(a.keterangan, 'claude.exe tidak ditemukan');
    expect(a.rincian, contains('ANTHROPIC_'));
    final b = _peta(info: const InfoClaude(path: r'C:\alat\claude.exe'));
    expect(b.status, FreshnessStatus.kosong);
    expect(b.keterangan, 'versi tidak terbaca');
  });

  test('lain dari berjalan tidak mengubah status siap', () {
    expect(_peta(keadaan: const AnalisaBKonfirmasi('BBCA')).label, 'SIAP');
  });
}
