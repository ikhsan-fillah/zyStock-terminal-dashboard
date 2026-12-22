// Uji sambungan: data Teknikal saham dan berita masuk prompt hanya bila
// saklarnya menyala; baris pemeriksaan desktop. Semua data karangan uji.
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/idx/kode_saham.dart';
import 'package:zystock/core/status/freshness_status.dart';
import 'package:zystock/core/swing/analisa_b/penjalan_claude.dart';
import 'package:zystock/data/models/news_item.dart';
import 'package:zystock/data/repositories/berita_repository.dart';
import 'package:zystock/data/repositories/log_berita_repository.dart';
import 'package:zystock/data/repositories/providers.dart';
import 'package:zystock/features/berita/data_berita.dart';
import 'package:zystock/features/swing/analisa_b/analisa_b_notifier.dart';
import 'package:zystock/features/swing/analisa_b/pemeriksaan_analisa_b.dart';
import 'package:zystock/features/swing/pemeriksaan.dart';

import 'fake_analisa_b.dart';

const _bagianTeknikal = '## Level dan pola dari tab Teknikal saham';
const _bagianBerita = '## Berita 7 hari sampai tanggal acuan';
const _barisBeritaMati = '- Berita: dimatikan, tidak dipakai.';

class _Berita implements BeritaRepository {
  @override
  Future<List<NewsItem>> berita({String? kodeSaham, int batas = 50}) async => [
    NewsItem(
      id: kodeSaham == kodeIhsgYahoo ? 'ihsg' : 'saham',
      url: 'https://contoh.invalid/a',
      title: kodeSaham == kodeIhsgYahoo ? 'Judul pasar' : 'Judul saham uji',
      source: 'CNBC Indonesia',
      publishedAt: DateTime.utc(2026, 12, 14, 3),
      fetchedAt: DateTime.utc(2026, 12, 14, 4),
      label: SentimenLabel.positif,
    ),
  ];
}

class _Log implements LogBeritaRepository {
  @override
  Future<Set<DateTime>> hariDiambil(String kode, {int hari = 21}) async => {
    for (final d in [9, 10, 11, 14, 15]) DateTime.utc(2026, 12, d),
  };
}

/// [saklar] null = keadaan bawaan app (tanpa override).
List<Override> _tambahan({bool? saklar}) => [
  beritaAktifProvider.overrideWithValue(true),
  beritaRepositoryProvider.overrideWithValue(_Berita()),
  logBeritaRepositoryProvider.overrideWithValue(_Log()),
  if (saklar != null) ...[
    sertakanTeknikalAnalisaBProvider.overrideWithValue(saklar),
    sertakanBeritaAnalisaBProvider.overrideWithValue(saklar),
    sertakanGapAnalisaBProvider.overrideWithValue(saklar),
  ],
];

Future<PermintaanClaude> _permintaan({bool? saklar}) async {
  final p = PerlengkapanUji();
  final k = p.kontainer(_tambahan(saklar: saklar));
  addTearDown(k.dispose);
  final n = k.read(analisaBProvider.notifier);
  k.listen(analisaBProvider, (_, _) {});
  await n.mulai('BBCA');
  expect(p.penjalan.permintaanDiterima, hasLength(1));
  return p.penjalan.permintaanDiterima.single;
}

Future<Map<String, BarisPeriksa>> _periksa({bool? saklar}) async {
  final p = PerlengkapanUji();
  final k = p.kontainer(_tambahan(saklar: saklar));
  addTearDown(k.dispose);
  final sub = k.listen(pemeriksaanAnalisaBProvider('BBCA'), (_, _) {});
  for (var i = 0; i < 200; i++) {
    await Future<void>.delayed(const Duration(milliseconds: 1));
    final baris = sub.read().baris;
    if (baris.every((b) => b.status != null)) break;
  }
  return {for (final b in sub.read().baris) b.label: b};
}

void _duaBagianMasuk(String prompt) {
  final teknikal = prompt.indexOf(_bagianTeknikal);
  final berita = prompt.indexOf(_bagianBerita);
  expect(teknikal, greaterThan(prompt.indexOf('## Harga harian')));
  expect(berita, greaterThan(teknikal));
  expect(prompt, contains('Judul saham uji'));
  expect(prompt, isNot(contains(_barisBeritaMati)));
  expect(prompt, contains('- Fundamental: tidak dipakai.'));
}

void main() {
  test('saklar dimatikan: prompt tanpa bagian baru (isi v1)', () async {
    final prompt = (await _permintaan(saklar: false)).prompt;
    expect(prompt, isNot(contains(_bagianTeknikal)));
    expect(prompt, isNot(contains(_bagianBerita)));
    expect(prompt, isNot(contains('## Gap harga yang belum tertutup')));
    expect(prompt, contains(_barisBeritaMati));
  });

  test('saklar menyala: kedua bagian masuk, berurutan', () async {
    _duaBagianMasuk((await _permintaan(saklar: true)).prompt);
  });

  test(
    'bawaan: ketiga bagian masuk dan prompt sistem memakai aset v3',
    () async {
      final minta = await _permintaan();
      _duaBagianMasuk(minta.prompt);
      expect(minta.prompt, contains('## Gap harga yang belum tertutup'));
      // Penyedia aset uji mengembalikan 'isi-<jalur>'.
      expect(minta.teksSistem, 'isi-assets/analisa_b/sistem_swing.v3.txt');
      expect(minta.teksSkema, 'isi-assets/analisa_b/skema_swing.v1.json');
    },
  );

  test('pemeriksaan desktop saklar mati: Berita dari data, ada baris Teknikal '
      'saham, keduanya ditandai belum dipakai', () async {
    final baris = await _periksa(saklar: false);
    final berita = baris['Berita']!;
    final teknikal = baris['Teknikal saham']!;
    expect(berita.status, isNot(FreshnessStatus.dimatikan));
    expect(berita.keterangan, contains('1 positif'));
    expect(berita.keterangan, endsWith(keteranganBelumDipakaiB));
    expect(teknikal.status, isNotNull);
    expect(teknikal.keterangan, contains('S/R'));
    expect(teknikal.keterangan, endsWith(keteranganBelumDipakaiB));
  });

  test('pemeriksaan desktop bawaan: tidak ada tanda belum dipakai', () async {
    final baris = await _periksa();
    final berita = baris['Berita']!;
    final teknikal = baris['Teknikal saham']!;
    expect(berita.keterangan, contains('1 positif'));
    expect(berita.keterangan, isNot(contains(keteranganBelumDipakaiB)));
    expect(teknikal.keterangan, contains('S/R'));
    expect(teknikal.keterangan, isNot(contains(keteranganBelumDipakaiB)));
  });
}
