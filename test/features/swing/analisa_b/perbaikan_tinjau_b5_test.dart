// Regresi cacat hasil tinjauan tahap tampilan B5. Data karangan uji.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/bersama/saham_terpilih.dart';
import 'package:zystock/core/config/app_config.dart';
import 'package:zystock/core/swing/analisa_b/penyebab_gagal.dart';
import 'package:zystock/data/models/broker_models.dart';
import 'package:zystock/data/models/swing_analisa.dart';
import 'package:zystock/data/repositories/analisa_b_repository.dart';
import 'package:zystock/data/repositories/providers.dart';
import 'package:zystock/data/repositories/watchlist_repository_contoh.dart';
import 'package:zystock/features/swing/analisa_b/analisa_b_notifier.dart';
import 'package:zystock/features/swing/analisa_b/keadaan_analisa_b.dart';
import 'package:zystock/features/swing/analisa_b/tampilan_analisa_b.dart';
import 'package:zystock/features/swing/layar_swing.dart';
import 'package:zystock/features/swing/panel_minta_analisa.dart';
import 'package:zystock/features/swing/permintaan_swing.dart';

import 'fake_analisa_b.dart';

const _sample = AppConfig(
  supabaseUrl: '',
  supabasePublishableKey: '',
  modeMentah: 'sample',
);

class _Terpilih extends SahamTerpilihNotifier {
  @override
  String build() => 'BBCA';
}

class _NotifierTetap extends AnalisaBNotifier {
  _NotifierTetap(this.awal);

  final KeadaanAnalisaB awal;

  @override
  KeadaanAnalisaB build() => awal;
}

Future<ProviderContainer> _pasang(
  WidgetTester tester,
  PerlengkapanUji p, {
  KeadaanAnalisaB? keadaan,
}) async {
  tester.view.physicalSize = const Size(1440, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
    SystemChannels.platform,
    (_) async => null,
  );
  addTearDown(
    () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      null,
    ),
  );
  final k = p.kontainer(<Override>[
    appConfigProvider.overrideWithValue(_sample),
    watchlistRepositoryProvider.overrideWithValue(WatchlistRepositoryContoh()),
    sahamTerpilihProvider.overrideWith(_Terpilih.new),
    if (keadaan != null)
      analisaBProvider.overrideWith(() => _NotifierTetap(keadaan)),
  ]);
  addTearDown(k.dispose);
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: k,
      child: const MaterialApp(home: Scaffold(body: LayarSwing())),
    ),
  );
  await tester.pumpAndSettle();
  return k;
}

Future<void> _tekan(WidgetTester tester, Finder f) async {
  await tester.ensureVisible(f);
  await tester.pumpAndSettle();
  await tester.tap(f);
  await tester.pumpAndSettle();
}

BrokerRingkasan _broker(DateTime tanggal) => BrokerRingkasan(
  ticker: 'BBCA',
  tanggal: tanggal,
  beli: const [],
  jual: const [],
  kualitas: const KualitasBroker(brokerTerbaca: 90, brokerTotal: 90),
);

SwingAnalisa _analisa({
  String id = 'baru',
  double bawah = 5475,
  double atas = 5575,
}) => SwingAnalisa(
  ticker: 'BBCA',
  tanggal: tanggalAcuanUji,
  id: id,
  ruleVersion: 'swing-claude-cli-v1',
  zonaBawah: bawah,
  zonaAtas: atas,
  sl: 5275,
  tp1: 6075,
  tp2: 6200,
  keyakinan: 2,
);

void main() {
  group('dialog: data yang benar-benar dikirim', () {
    testWidgets('Latest lengkap tetapi 7D tidak ada: tidak mengaku dipakai', (
      tester,
    ) async {
      final p = PerlengkapanUji(
        broker: BrokerUji(latest: _broker(tanggalAcuanUji)),
        ml: [mlUji(DateTime.utc(2026, 12, 11))],
      );
      await _pasang(tester, p);
      await _tekan(tester, find.byType(TombolAnalisaClaude));
      expect(
        find.text(
          'Broker summary 7D (Stockbit): tidak ada 7D sampai 14 Des 2026 · '
          'tidak dikirim',
        ),
        findsOneWidget,
      );
      expect(
        find.textContaining('lengkap · dipakai'),
        findsOneWidget,
        reason: 'hanya chip panel (cara manual), bukan dialog',
      );
      expect(
        find.text(
          'Skor ML model aktif: tidak ada untuk 14 Des 2026 · tidak dikirim',
        ),
        findsOneWidget,
      );
    });

    testWidgets('7D dan ML untuk tanggal acuan: ditulis dikirim', (
      tester,
    ) async {
      final p = PerlengkapanUji(
        broker: BrokerUji(semua: _broker(tanggalAcuanUji)),
      );
      await _pasang(tester, p);
      await _tekan(tester, find.byType(TombolAnalisaClaude));
      expect(
        find.text('Broker summary 7D (Stockbit): sampai 14 Des 2026 · dikirim'),
        findsOneWidget,
      );
      expect(
        find.text('Skor ML model aktif: 14 Des 2026 · dikirim'),
        findsOneWidget,
      );
    });
  });

  group('jumlah hari ini dibaca ulang tanpa menunggu alur', () {
    testWidgets('lewat tengah malam WIB: tombol hidup lagi', (tester) async {
      final p = PerlengkapanUji(toko: TokoAnalisaUji(terpakai: 10));
      final k = await _pasang(tester, p);
      expect(find.text('10 dari 10'), findsOneWidget);
      p.toko.terpakai = 0;
      p.jam.maju(24 * 60 * 60);
      await tester.pumpAndSettle();
      // DD79: tanpa permintaan hari ini panelnya tidak tampil.
      expect(find.text('10 dari 10'), findsNothing);
      expect(find.text('Permintaan hari ini'), findsNothing);
      expect(find.text('KUOTA PENUH'), findsNothing);
      await _tekan(tester, find.byType(TombolAnalisaClaude));
      expect(k.read(analisaBProvider), isA<AnalisaBKonfirmasi>());
    });

    testWidgets('gagal dibaca: dicoba lagi', (tester) async {
      final p = PerlengkapanUji(toko: TokoAnalisaUji()..gagalJumlah = true);
      await _pasang(tester, p);
      expect(find.text('GAGAL DIBACA'), findsOneWidget);
      p.toko.gagalJumlah = false;
      p.jam.maju(60);
      await tester.pumpAndSettle();
      expect(find.text('GAGAL DIBACA'), findsNothing);
      // DD79: terbaca 0, panelnya tidak tampil.
      expect(find.text('Permintaan hari ini'), findsNothing);
    });

    // Pencacah hidup bersama app (footer juga memakai hitungan ini), bukan
    // bersama layar; harus lepas saat container dibuang.
    testWidgets('pencacah dilepas bersama container', (tester) async {
      final p = PerlengkapanUji();
      final k = await _pasang(tester, p);
      await tester.pumpWidget(const SizedBox());
      k.dispose();
      expect(p.jam.pencacahAktif, 0);
    });
  });

  group('Salin permintaan tetap memberi hasil di keadaan analisa', () {
    final keadaan = <String, KeadaanAnalisaB>{
      'berjalan': const AnalisaBBerjalan(
        ticker: 'BBCA',
        tahap: TahapAnalisaB.analisa,
        detik: 3,
      ),
      'gagal': const AnalisaBGagal(
        ticker: 'BBCA',
        penyebab: PenyebabGagal.waktu,
        rincian: 'uji',
      ),
      'selesai': AnalisaBSelesai(ticker: 'BBCA', baru: _analisa()),
      'ditolak': AnalisaBDitolak(
        ticker: 'BBCA',
        alasan: AlasanDitolakAnalisaB.sudahAda,
        tanggalAcuan: tanggalAcuanUji,
        analisaAda: _analisa(),
      ),
    };
    for (final e in keadaan.entries) {
      testWidgets(e.key, (tester) async {
        final ada = e.key == 'selesai' || e.key == 'ditolak';
        final k = await _pasang(
          tester,
          PerlengkapanUji(toko: TokoAnalisaUji(awal: [if (ada) _analisa()])),
          keadaan: e.value,
        );
        expect(find.byType(KartuMenunggu), findsNothing);
        // Tombol header kini "Analisa naik tinggi"; permintaan disalin lewat
        // jalur yang sama dengan tombol "cara lama" (notifier permintaan).
        await k
            .read(permintaanSwingProvider.notifier)
            .salin('BBCA', tanggalAcuanUji);
        await tester.pumpAndSettle();
        expect(find.byType(KartuMenunggu), findsOneWidget);
        expect(find.text(pesanTersalin), findsOneWidget);
        // Tag "menunggu" hanya bila memang masih menunggu hasil.
        expect(
          find.descendant(
            of: find.byType(KartuMenunggu),
            matching: find.textContaining('MENUNGGU'),
          ),
          ada ? findsNothing : findsOneWidget,
        );
      });
    }
  });

  testWidgets('zona entry: perubahan batas atas tidak ditulis "tetap"', (
    tester,
  ) async {
    final lama = _analisa(id: 'lama');
    final baru = _analisa(atas: 5900);
    await _pasang(
      tester,
      PerlengkapanUji(toko: TokoAnalisaUji(awal: [lama, baru])),
      keadaan: AnalisaBSelesai(ticker: 'BBCA', baru: baru, lama: lama),
    );
    expect(find.text('bawah ◆ 0\natas ▲ +325'), findsOneWidget);
  });

  group('belum pasti tersimpan tidak disebut gagal (G16)', () {
    final kasus = <String, AnalisaBGagal>{
      'sudah dikirim': const AnalisaBGagal(
        ticker: 'CBRE',
        penyebab: PenyebabGagal.periksa,
        rincian: 'uji',
        sudahDikirim: true,
      ),
      'galat simpan umum': const AnalisaBGagal(
        ticker: 'CBRE',
        penyebab: PenyebabGagal.periksa,
        rincian: 'uji',
        galatSimpan: GalatUmumAnalisaB('uji'),
      ),
    };
    for (final e in kasus.entries) {
      testWidgets(e.key, (tester) async {
        await _pasang(tester, PerlengkapanUji(), keadaan: e.value);
        expect(find.text('Analisa CBRE gagal.'), findsNothing);
        expect(find.text('✕ GAGAL'), findsNothing);
        expect(find.textContaining('belum pasti tersimpan'), findsOneWidget);
        expect(find.text('PERLU DICEK'), findsNWidgets(2));
      });
    }
  });

  group('gagal sebelum Claude dipanggil', () {
    testWidgets('bar kurang dari 60: bukan "coba lagi"', (tester) async {
      final p = PerlengkapanUji(bar: barUji(jumlah: 30));
      await _pasang(tester, p);
      await _tekan(tester, find.byType(TombolAnalisaClaude));
      await _tekan(tester, find.text('Jalankan analisa'));
      expect(p.penjalan.permintaanDiterima, isEmpty);
      expect(find.text('Data harga belum cukup'), findsOneWidget);
      expect(find.textContaining('kurang dari 60'), findsWidgets);
      expect(find.textContaining('Hasil tiap jalan'), findsNothing);
      expect(find.text('Coba lagi'), findsNothing);
    });

    testWidgets('gagal membaca jumlah: bukan "tidak lolos pemeriksaan"', (
      tester,
    ) async {
      final p = PerlengkapanUji(toko: TokoAnalisaUji()..gagalJumlah = true);
      await _pasang(tester, p);
      await _tekan(tester, find.byType(TombolAnalisaClaude));
      await _tekan(tester, find.text('Jalankan analisa'));
      expect(p.penjalan.permintaanDiterima, isEmpty);
      expect(find.text('Analisa tidak bisa dijalankan'), findsOneWidget);
      expect(find.text('Tidak lolos pemeriksaan'), findsNothing);
      expect(find.text('Coba lagi'), findsOneWidget);
    });
  });
}
