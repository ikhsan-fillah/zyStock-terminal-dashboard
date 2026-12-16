// Uji pembacaan berita analisa B. Repositori tiruan; semua data karangan uji.
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/config/app_config.dart';
import 'package:zystock/core/idx/kode_saham.dart';
import 'package:zystock/core/status/freshness_status.dart';
import 'package:zystock/core/swing/analisa_b/bagian_berita.dart';
import 'package:zystock/data/models/news_item.dart';
import 'package:zystock/data/repositories/berita_repository.dart';
import 'package:zystock/data/repositories/log_berita_repository.dart';
import 'package:zystock/data/repositories/providers.dart';
import 'package:zystock/features/berita/data_berita.dart';
import 'package:zystock/features/swing/analisa_b/data_berita_b.dart';
import 'package:zystock/features/swing/analisa_b/jam_analisa_b.dart';

const _live = AppConfig(
  supabaseUrl: 'https://contoh.invalid',
  supabasePublishableKey: 'bukan-kunci',
  modeMentah: 'live',
);
const _sample = AppConfig(
  supabaseUrl: '',
  supabasePublishableKey: '',
  modeMentah: 'sample',
);

/// Selasa 15 Des 2026.
final DateTime _acuan = DateTime.utc(2026, 12, 15);

final Set<DateTime> _hariBursa = {
  for (final d in [9, 10, 11, 14, 15]) DateTime.utc(2026, 12, d),
};

class _Jam implements JamAnalisaB {
  const _Jam(this.saat);

  final DateTime saat;

  @override
  DateTime sekarang() => saat;

  @override
  void Function() ulangi(Duration selang, void Function() saatTik) => () {};
}

class _Repo implements BeritaRepository {
  _Repo({this.saham = const [], this.ihsg = const []});

  /// Null = melempar.
  final List<NewsItem>? saham;
  final List<NewsItem>? ihsg;
  final List<String?> diminta = [];

  @override
  Future<List<NewsItem>> berita({String? kodeSaham, int batas = 50}) async {
    diminta.add(kodeSaham);
    final isi = kodeSaham == kodeIhsgYahoo ? ihsg : saham;
    if (isi == null) throw StateError('gagal baca berita');
    return isi.length > batas ? isi.sublist(0, batas) : isi;
  }
}

class _Log implements LogBeritaRepository {
  _Log(this.isi);

  /// Null = melempar.
  final Set<DateTime>? isi;
  final List<int> hariDiminta = [];

  @override
  Future<Set<DateTime>> hariDiambil(String kode, {int hari = 21}) async {
    hariDiminta.add(hari);
    final data = isi;
    if (data == null) throw StateError('gagal baca log');
    return data;
  }
}

/// Tidak pernah selesai (sambungan macet).
class _RepoMacet implements BeritaRepository {
  @override
  Future<List<NewsItem>> berita({String? kodeSaham, int batas = 50}) =>
      Completer<List<NewsItem>>().future;
}

class _LogMacet implements LogBeritaRepository {
  @override
  Future<Set<DateTime>> hariDiambil(String kode, {int hari = 21}) =>
      Completer<Set<DateTime>>().future;
}

NewsItem _berita(String id, DateTime terbit, [SentimenLabel? label]) =>
    NewsItem(
      id: id,
      url: 'https://contoh.invalid/$id',
      title: 'Judul $id',
      source: 'CNBC Indonesia',
      publishedAt: terbit,
      fetchedAt: terbit.add(const Duration(minutes: 20)),
      label: label,
    );

final _uji = FutureProvider.family<BeritaPromptB, DateTime>(
  (ref, acuan) => bacaBeritaAnalisaB(ref, 'bbca', acuan),
);

Future<BeritaPromptB> _baca({
  required BeritaRepository repo,
  required LogBeritaRepository log,
  AppConfig config = _live,
  DateTime? sekarang,
  DateTime? acuan,
  List<Override> tambahan = const [],
}) {
  final wadah = ProviderContainer(
    overrides: [
      appConfigProvider.overrideWithValue(config),
      beritaRepositoryProvider.overrideWithValue(repo),
      logBeritaRepositoryProvider.overrideWithValue(log),
      jamAnalisaBProvider.overrideWithValue(
        // 15 Des 2026 21.00 WIB.
        _Jam(sekarang ?? DateTime.utc(2026, 12, 15, 14)),
      ),
      ...tambahan,
    ],
  );
  addTearDown(wadah.dispose);
  return wadah.read(_uji(acuan ?? _acuan).future);
}

void main() {
  test('membaca saham dan IHSG, status segar', () async {
    final repo = _Repo(
      saham: [
        _berita('s', DateTime.utc(2026, 12, 14, 3), SentimenLabel.positif),
      ],
      ihsg: [
        _berita('i', DateTime.utc(2026, 12, 15, 3), SentimenLabel.negatif),
      ],
    );
    final log = _Log(_hariBursa);
    final data = await _baca(repo: repo, log: log);
    expect(repo.diminta, ['BBCA', kodeIhsgYahoo]);
    expect(log.hariDiminta, [21, 21]);
    expect(data.status, FreshnessStatus.segar);
    expect(data.kode, 'BBCA');
    expect(data.saham!.positif, 1);
    expect(data.ihsg!.negatif, 1);
    expect(data.judul.single.judul, 'Judul s');
  });

  test('dimatikan: tidak membaca apa pun', () async {
    final repo = _Repo();
    final log = _Log(_hariBursa);
    final data = await _baca(
      repo: repo,
      log: log,
      tambahan: [beritaDinyalakanProvider.overrideWithValue(false)],
    );
    expect(data.status, FreshnessStatus.dimatikan);
    expect(repo.diminta, isEmpty);
    expect(log.hariDiminta, isEmpty);
  });

  test('mode sample tetap membaca walau konstanta dimatikan', () async {
    final repo = _Repo();
    await _baca(
      repo: repo,
      log: _Log(const {}),
      config: _sample,
      tambahan: [beritaDinyalakanProvider.overrideWithValue(false)],
    );
    expect(repo.diminta, isNotEmpty);
  });

  testWidgets('pembacaan macet: selesai "-" sesudah batas waktu', (
    tester,
  ) async {
    BeritaPromptB? data;
    unawaited(
      _baca(repo: _RepoMacet(), log: _LogMacet()).then((d) => data = d),
    );
    await tester.pump(batasWaktuBacaBeritaB - const Duration(seconds: 1));
    expect(data, isNull);
    await tester.pump(const Duration(seconds: 2));
    expect(data, isNotNull);
    expect(data!.status, FreshnessStatus.kosong);
    expect(ringkasanBeritaB(data!), '-');
  });

  test('gagal baca berita: "-" tanpa melempar', () async {
    final data = await _baca(
      repo: _Repo(saham: null, ihsg: null),
      log: _Log(_hariBursa),
    );
    expect(data.status, FreshnessStatus.kosong);
    expect(ringkasanBeritaB(data), '-');
  });

  test('gagal baca IHSG saja: saham tetap ada, status sebagian', () async {
    final data = await _baca(
      repo: _Repo(
        saham: [_berita('s', DateTime.utc(2026, 12, 14, 3))],
        ihsg: null,
      ),
      log: _Log(_hariBursa),
    );
    expect(data.status, FreshnessStatus.sebagian);
    expect(data.saham!.belumDinilai, 1);
    expect(data.ihsg, isNull);
  });

  test('gagal baca log: tidak pernah menulis 0', () async {
    final data = await _baca(
      repo: _Repo(ihsg: [_berita('i', DateTime.utc(2026, 12, 15, 3))]),
      log: _Log(null),
    );
    expect(data.saham, isNull);
    expect(data.ihsg!.total, 1);
    expect(data.status, FreshnessStatus.sebagian);
  });

  test(
    'berita sesudah acuan menggeser masa simpan: awal jendela "-"',
    () async {
      // Berita 16 Des: server menyimpan 10-16 Des, jadi 9 Des tidak pasti.
      final data = await _baca(
        repo: _Repo(ihsg: [_berita('i', DateTime.utc(2026, 12, 16, 1))]),
        log: _Log(_hariBursa),
        sekarang: DateTime.utc(2026, 12, 16, 2),
      );
      expect(data.saham, isNull);
      expect(data.ihsg, isNull);
      expect(data.status, FreshnessStatus.kosong);
    },
  );

  test('acuan lama tanpa berita: "-" dan log dijangkau sampai awal', () async {
    final log = _Log(_hariBursa);
    final data = await _baca(
      repo: _Repo(),
      log: log,
      sekarang: DateTime.utc(2027, 1, 20, 2),
    );
    expect(log.hariDiminta.first, greaterThan(40));
    expect(data.saham, isNull);
    expect(data.status, FreshnessStatus.kosong);
  });

  test('daftar terpotong di batas: hari tertua tidak lengkap', () async {
    final data = await _baca(
      repo: _Repo(
        saham: [
          for (var i = 0; i < batasBeritaDimuat; i++)
            _berita('s$i', DateTime.utc(2026, 12, 14, 3)),
        ],
      ),
      log: _Log(_hariBursa),
    );
    expect(data.sahamLengkap, isFalse);
    expect(data.saham!.total, batasBeritaDimuat);
    expect(data.status, FreshnessStatus.sebagian);
  });
}
