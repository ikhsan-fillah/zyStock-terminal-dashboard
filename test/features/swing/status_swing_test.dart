import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/broker/keadaan_broker.dart';
import 'package:zystock/core/config/app_config.dart';
import 'package:zystock/core/swing/istilah_swing.dart';
import 'package:zystock/core/swing/status_sentuh.dart';
import 'package:zystock/data/models/swing_status.dart';
import 'package:zystock/data/repositories/broker_repository_contoh.dart';
import 'package:zystock/data/repositories/ml_repository_contoh.dart';
import 'package:zystock/data/repositories/providers.dart';
import 'package:zystock/data/repositories/swing_repository_contoh.dart';
import 'package:zystock/data/repositories/watchlist_repository_contoh.dart';
import 'package:zystock/bersama/saham_terpilih.dart';
import 'package:zystock/features/swing/daftar_saham_swing.dart';
import 'package:zystock/features/swing/data_swing.dart';
import 'package:zystock/features/swing/format_swing.dart';
import 'package:zystock/features/swing/kartu_level.dart';
import 'package:zystock/features/swing/layar_swing.dart';
import 'package:zystock/features/swing/panel_swing_ringkas.dart';
import 'package:zystock/ui/komponen/zy_panel.dart';

import '../shell/fake_harga.dart';

class _Terpilih extends SahamTerpilihNotifier {
  _Terpilih(this.kode);

  final String kode;

  @override
  String build() => kode;
}

const _sample = AppConfig(
  supabaseUrl: '',
  supabasePublishableKey: '',
  modeMentah: 'sample',
);

const _sembilan = [
  StatusSentuh.menungguEntry,
  StatusSentuh.entryTersentuh,
  StatusSentuh.tp1Tersentuh,
  StatusSentuh.tp2Tersentuh,
  StatusSentuh.slTersentuh,
  StatusSentuh.terlewat,
  StatusSentuh.batalSebelumEntry,
  StatusSentuh.ambigu,
  StatusSentuh.kedaluwarsa,
];

Future<void> _pasang(
  WidgetTester tester, {
  String kode = 'BBCA',
  List<Override> tambahan = const [],
  Widget isi = const LayarSwing(),
}) async {
  tester.view.physicalSize = const Size(1440, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        appConfigProvider.overrideWithValue(_sample),
        hargaRepositoryProvider.overrideWithValue(const HargaTiruan()),
        mlRepositoryProvider.overrideWithValue(const MlRepositoryContoh()),
        watchlistRepositoryProvider.overrideWithValue(
          WatchlistRepositoryContoh(),
        ),
        brokerRepositoryProvider.overrideWithValue(
          const BrokerRepositoryContoh(keadaan: KeadaanBroker.kosong),
        ),
        sahamTerpilihProvider.overrideWith(() => _Terpilih(kode)),
        ...tambahan,
      ],
      child: MaterialApp(home: Scaffold(body: isi)),
    ),
  );
  await tester.pumpAndSettle();
}

String? Function() _clipboardTiruan(WidgetTester tester) {
  String? disalin;
  tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
    SystemChannels.platform,
    (call) async {
      if (call.method == 'Clipboard.setData') {
        disalin = (call.arguments as Map)['text'] as String?;
      }
      return null;
    },
  );
  addTearDown(
    () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      null,
    ),
  );
  return () => disalin;
}

Finder _dalamPanel(String judul, Finder cari) => find.descendant(
  of: find.ancestor(of: find.text(judul), matching: find.byType(ZyPanel)),
  matching: cari,
);

void main() {
  group('tag status sentuhan', () {
    testWidgets('tiap varian punya teks dan tampilan berbeda', (tester) async {
      final pasangan = <String>{};
      for (final s in _sembilan) {
        await tester.pumpWidget(
          MaterialApp(home: Scaffold(body: TagStatusSentuh(s))),
        );
        expect(find.text(s.tag), findsOneWidget, reason: s.name);
        // Semantics memuat nama status (bukan hanya warna).
        expect(
          find.bySemanticsLabel('Status sentuhan: ${s.nama}'),
          findsOneWidget,
          reason: s.name,
        );
        pasangan.add('${varianStatusSentuh(s).name}|${s.tag}');
      }
      expect(pasangan.length, 9, reason: 'varian + teks tidak ada yang sama');
    });

    testWidgets('tidak dikenal tampil "-", bukan 0 dan bukan status lain', (
      tester,
    ) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(body: TagStatusSentuh(StatusSentuh.tidakDikenal)),
        ),
      );
      expect(find.text('-'), findsOneWidget);
      expect(find.text('0'), findsNothing);
      for (final s in _sembilan) {
        expect(find.text(s.tag), findsNothing, reason: s.name);
      }
    });

    testWidgets('empat keadaan: memuat, galat, belum, ada', (tester) async {
      Future<void> pasangTag(LihatStatusSwing l) => tester.pumpWidget(
        MaterialApp(home: Scaffold(body: TagStatusSwing(l))),
      );
      await pasangTag(const StatusSwingBelum());
      expect(find.text('Belum dievaluasi'), findsOneWidget);
      await pasangTag(const StatusSwingGalat());
      expect(find.text('GAGAL DIBACA'), findsOneWidget);
      expect(find.text('Belum dievaluasi'), findsNothing);
      await pasangTag(const StatusSwingMemuat());
      expect(find.textContaining('MEMUAT'), findsOneWidget);
    });

    testWidgets('tag arah: simbol, teks, dan "-" bila null', (tester) async {
      for (final (arah, teks) in [
        (ArahSwing.naik, '▲ UP TREND'),
        (ArahSwing.sideways, '◆ SIDEWAYS'),
        (ArahSwing.turun, '▼ DOWN TREND'),
      ]) {
        await tester.pumpWidget(
          MaterialApp(home: Scaffold(body: TagArahSwing(arah))),
        );
        expect(find.text(teks), findsOneWidget);
      }
      await tester.pumpWidget(
        const MaterialApp(home: Scaffold(body: TagArahSwing(null))),
      );
      expect(find.text('ARAH: -'), findsOneWidget);
    });
  });

  group('tag BATAL membedakan sebab', () {
    final tanggal = DateTime.utc(2026, 11, 30);
    SwingStatus batal({DateTime? sl, DateTime? tutup}) => SwingStatus(
      swingId: 'a',
      ticker: 'CBRE',
      tanggalAcuan: DateTime.utc(2026, 11, 26),
      status: StatusSentuh.batalSebelumEntry,
      slTanggal: sl,
      batalTanggal: tutup,
    );

    testWidgets('kena SL dan tutup di bawah level tampil berbeda', (
      tester,
    ) async {
      Future<void> pasangTag(SwingStatus s, double? level) => tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: TagStatusSwing(StatusSwingAda(s), levelBatal: level),
          ),
        ),
      );
      await pasangTag(batal(sl: tanggal), 350);
      expect(find.text('BATAL · KENA SL'), findsOneWidget);
      await pasangTag(batal(tutup: tanggal), 350);
      expect(find.text('BATAL · < 350'), findsOneWidget);
      expect(
        find.bySemanticsLabel(RegExp('tutup di bawah 350')),
        findsOneWidget,
      );
    });

    testWidgets('level atau tanggal tidak tercatat: "BATAL" saja', (
      tester,
    ) async {
      for (final (s, level) in [
        (batal(tutup: tanggal), null),
        (batal(), 350.0),
      ]) {
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: TagStatusSwing(StatusSwingAda(s), levelBatal: level),
            ),
          ),
        );
        expect(find.text('BATAL'), findsOneWidget);
      }
    });
  });

  group('judul keputusan memakai arah', () {
    testWidgets('tiga arah dengan teks dan tanda; null ditulis "-"', (
      tester,
    ) async {
      Future<void> pasangKolom(ArahSwing? arah) => tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: KolomKeputusan(arah: arah, keyakinan: 3)),
        ),
      );
      await pasangKolom(ArahSwing.naik);
      expect(find.text('▲ UP TREND'), findsOneWidget);
      await pasangKolom(ArahSwing.sideways);
      expect(find.text('◆ SIDEWAYS'), findsOneWidget);
      await pasangKolom(ArahSwing.turun);
      expect(find.text('▼ DOWN TREND'), findsOneWidget);
      await pasangKolom(null);
      expect(find.text('-'), findsOneWidget);
      expect(find.textContaining('BIAS'), findsNothing);
    });
  });

  group('daftar saham dan Riwayat (data contoh)', () {
    testWidgets(
      'daftar memakai tag status; tanpa baris status "Belum dievaluasi"',
      (tester) async {
        await _pasang(tester);
        Finder tagDaftar(String t) => _dalamPanel('SAHAM', find.text(t));
        expect(tagDaftar('TERLEWAT'), findsOneWidget, reason: 'BBCA');
        expect(tagDaftar('BATAL · KENA SL'), findsOneWidget, reason: 'CUAN');
        expect(tagDaftar('TP1'), findsOneWidget, reason: 'MMIX');
        expect(tagDaftar('Belum dievaluasi'), findsOneWidget, reason: 'DOOH');
        // Tag "N HARI" digantikan; teks bawahnya tetap.
        expect(
          _dalamPanel('SAHAM', find.textContaining(' HARI')),
          findsNothing,
        );
        expect(
          _dalamPanel('SAHAM', find.textContaining('hari bursa lalu')),
          findsWidgets,
        );
      },
    );

    testWidgets('Riwayat memakai tag yang sama dengan daftar', (tester) async {
      await _pasang(tester);
      for (final s in _sembilan) {
        // Data contoh: BATAL-nya karena SL tersentuh sebelum entry.
        final teks = s == StatusSentuh.batalSebelumEntry
            ? 'BATAL · KENA SL'
            : s.tag;
        expect(
          _dalamPanel('RIWAYAT', find.text(teks)),
          findsWidgets,
          reason: 'Riwayat memuat ${s.tag}',
        );
      }
      expect(
        _dalamPanel('RIWAYAT', find.text('Belum dievaluasi')),
        findsWidgets,
      );
      // Daftar dan Riwayat: tag yang sama untuk analisa terbaru BBCA.
      expect(_dalamPanel('SAHAM', find.text('TERLEWAT')), findsOneWidget);
      expect(_dalamPanel('RIWAYAT', find.text('TERLEWAT')), findsWidgets);
    });

    testWidgets('status gagal dibaca: tag galat, bukan "Belum dievaluasi"', (
      tester,
    ) async {
      await _pasang(
        tester,
        tambahan: [
          swingStatusDasarProvider.overrideWith(
            (ref) async => throw StateError('putus'),
          ),
        ],
      );
      expect(_dalamPanel('SAHAM', find.text('GAGAL DIBACA')), findsWidgets);
      expect(find.text('Belum dievaluasi'), findsNothing);
      expect(find.text('Status swing gagal dibaca'), findsOneWidget);
    });
  });

  group('baris status di panel analisa', () {
    testWidgets('BBCA TERLEWAT: banner kuning dengan rincian dan harga', (
      tester,
    ) async {
      await _pasang(tester);
      expect(
        find.bySemanticsLabel(RegExp(r'^Perlu keputusan\. Status Terlewat')),
        findsOneWidget,
      );
      expect(
        find.textContaining(RegExp(r'TP1 tersentuh \d+ \w+\. Zona entry')),
        findsOneWidget,
      );
      expect(
        find.textContaining('sejak analisa (2 hari bursa).'),
        findsOneWidget,
      );
    });

    testWidgets('ENTRY memakai banner netral (bukan perlu keputusan)', (
      tester,
    ) async {
      final id = SwingRepositoryContoh.buat('BBCA').first.id!;
      await _pasang(
        tester,
        tambahan: [
          swingStatusDasarProvider.overrideWith(
            (ref) async => [
              SwingStatus(
                swingId: id,
                ticker: 'BBCA',
                tanggalAcuan: DateTime.utc(2026, 11, 13),
                status: StatusSentuh.entryTersentuh,
                entryTanggal: DateTime.utc(2026, 11, 16),
              ),
            ],
          ),
        ],
      );
      expect(
        find.bySemanticsLabel(RegExp(r'^Status Entry tersentuh')),
        findsOneWidget,
      );
      expect(
        find.bySemanticsLabel(RegExp(r'^Perlu keputusan\. ')),
        findsNothing,
      );
      expect(
        find.textContaining('Zona entry tersentuh 16 Nov.'),
        findsOneWidget,
      );
    });

    testWidgets('tanpa baris status: banner umur lama tidak berubah', (
      tester,
    ) async {
      await _pasang(tester, kode: 'DOOH');
      expect(find.textContaining('Cek ulang level'), findsOneWidget);
      expect(
        find.bySemanticsLabel(RegExp(r'^Perlu keputusan\. ')),
        findsNothing,
      );
    });

    testWidgets('status gagal dibaca: baris galat di panel analisa', (
      tester,
    ) async {
      await _pasang(
        tester,
        tambahan: [
          swingStatusDasarProvider.overrideWith(
            (ref) async => throw StateError('putus'),
          ),
        ],
      );
      expect(
        find.text('Status sentuhan tidak bisa dibaca saat ini.'),
        findsOneWidget,
      );
    });
  });

  group('antrean perlu keputusan', () {
    testWidgets(
      'baris antrean, tombol menyalin satu kalimat berisi semua kode',
      (tester) async {
        final disalin = _clipboardTiruan(tester);
        await _pasang(tester);
        expect(find.textContaining('Perlu keputusan:'), findsOneWidget);
        expect(find.textContaining(' saham'), findsWidgets);
        // Header panel Analisa juga punya tombol "Salin permintaan".
        await tester.tap(
          find.descendant(
            of: find.byType(DaftarSahamSwing),
            matching: find.text('Salin permintaan'),
          ),
        );
        await tester.pumpAndSettle();
        final t = disalin()!;
        for (final k in ['BBCA', 'CUAN', 'DOOH', 'MMIX']) {
          expect(t, contains(k), reason: k);
        }
        expect(t, contains('per penutupan 17 Nov 2026'));
        expect(t, contains('tanggal baru, jangan menimpa yang lama'));
        expect(find.textContaining('tersalin ✓'), findsOneWidget);
      },
    );

    test(
      'analisa yang sudah punya pengganti tidak masuk antrean contoh',
      () async {
        final c = ProviderContainer(
          overrides: [appConfigProvider.overrideWithValue(_sample)],
        );
        addTearDown(c.dispose);
        await c.read(swingDasarProvider.future);
        await c.read(swingStatusDasarProvider.future);
        final semua = c.read(swingSemuaProvider).value!;
        final digantikan = {for (final a in semua) ?a.menggantikanId};
        expect(digantikan, isNotEmpty, reason: 'data contoh punya pengganti');
        final antrean = c.read(antreanSwingProvider);
        expect(antrean, isNotEmpty);
        for (final a in antrean) {
          expect(digantikan, isNot(contains(a.id)));
        }
        // Yang digantikan memang berstatus menuntut keputusan: tanpa aturan
        // pengganti ia akan masuk.
        final status = petaStatusPerId(c.read(swingStatusDasarProvider).value!);
        expect(
          digantikan.any((id) => status[id]?.status.menuntutKeputusan ?? false),
          isTrue,
        );
      },
    );
  });

  group('donat tidak berubah oleh status sentuhan', () {
    test(
      'terlewat, batal, kedaluwarsa, ambigu tidak dihitung ke persen',
      () async {
        Future<(int, int, int)> ringkas(List<Override> o) async {
          final c = ProviderContainer(
            overrides: [appConfigProvider.overrideWithValue(_sample), ...o],
          );
          addTearDown(c.dispose);
          await c.read(swingDasarProvider.future);
          final r = c.read(ringkasanHasilProvider).value!;
          return (r.selesai, r.berjalan, r.total);
        }

        final dasar = await ringkas(const []);
        final semuaTerlewat = await ringkas([
          swingStatusDasarProvider.overrideWith((ref) async {
            final analisa = [
              for (final k in sahamSwingContoh)
                ...SwingRepositoryContoh.buat(k),
            ];
            return [
              for (final (i, a) in analisa.indexed)
                SwingStatus(
                  swingId: a.id!,
                  ticker: a.ticker,
                  tanggalAcuan: a.tanggal,
                  status: const [
                    StatusSentuh.terlewat,
                    StatusSentuh.batalSebelumEntry,
                    StatusSentuh.kedaluwarsa,
                    StatusSentuh.ambigu,
                  ][i % 4],
                ),
            ];
          }),
        ]);
        expect(semuaTerlewat, dasar);
        expect(dasar.$1 + dasar.$2, dasar.$3, reason: 'hanya hasil analisa');
      },
    );
  });

  group('panel ringkas swing di Detail memakai tag arah', () {
    testWidgets('analisa ber-arah: tag arah, bukan tag bias', (tester) async {
      final a = SwingRepositoryContoh.buat('BBCA').first;
      expect(a.arah, isNotNull);
      await _pasang(
        tester,
        isi: const SingleChildScrollView(child: PanelSwingRingkas()),
      );
      expect(find.text('${a.arah!.simbol} ${a.arah!.label}'), findsOneWidget);
      expect(find.textContaining('BIAS'), findsNothing);
      expect(find.textContaining('MENUNGGU KONFIRMASI'), findsNothing);
    });
  });
}
