/// "Keputusan Claude" (23 Des 2026): saham "perlu keputusan" ditampilkan dulu,
/// pengguna memilih mana yang dibuatkan analisa baru, lalu mana yang disimpan
/// dan menggantikan rencana lama. Alurnya sama dengan analisa naik tinggi.
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/bersama/saham_terpilih.dart';
import 'package:zystock/core/config/app_config.dart';
import 'package:zystock/core/pemindai/pemindai.dart';
import 'package:zystock/core/pemindai/sinyal.dart';
import 'package:zystock/core/swing/analisa_b/konstanta_analisa_b.dart';
import 'package:zystock/data/analisa_b/penjalan_claude_contoh.dart';
import 'package:zystock/data/models/swing_analisa.dart';
import 'package:zystock/data/models/swing_status.dart';
import 'package:zystock/data/repositories/providers.dart';
import 'package:zystock/data/repositories/watchlist_repository_contoh.dart';
import 'package:zystock/features/ihsg/data_pemindai.dart';
import 'package:zystock/features/swing/analisa_b/analisa_naik_notifier.dart';
import 'package:zystock/features/swing/analisa_b/keadaan_analisa_naik.dart';
import 'package:zystock/features/swing/analisa_b/kunci_batch_analisa_b.dart';
import 'package:zystock/features/swing/analisa_b/penjaga_keluar_analisa_b.dart';
import 'package:zystock/features/swing/analisa_b/tampilan_analisa_naik.dart';
import 'package:zystock/features/swing/data_swing.dart';
import 'package:zystock/features/swing/layar_swing.dart';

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

/// Tujuh kode: lebih dari 5, supaya potongan mode naik tidak ikut terbawa.
const _kode = ['GGGG', 'AAAA', 'BBBB', 'CCCC', 'DDDD', 'EEEE', 'FFFF'];

final _lama = DateTime.utc(tanggalAcuanUji.year, tanggalAcuanUji.month - 1, 3);

SwingStatus _status(
  String kode,
  String status, {
  Map<String, dynamic>? keputusan,
}) => SwingStatus.dariJson({
  'swing_id': 'id-$kode',
  'ticker': kode,
  'tanggal_acuan': '2026-11-03',
  'status': status,
  SwingStatus.kunciKeputusan: keputusan,
});

/// AAAA dan seterusnya kena TP1; SLSL menunggu konfirmasi; COCO sudah ditutup
/// server; JALN masih berjalan. Dua yang terakhir bukan "perlu keputusan".
PerlengkapanUji _p({int terpakai = 0, bool kosong = false}) {
  final p = PerlengkapanUji(
    toko: TokoAnalisaUji(
      terpakai: terpakai,
      awal: [
        for (final k in [..._kode, 'SLSL', 'COCO', 'JALN'])
          SwingAnalisa(id: 'id-$k', ticker: k, tanggal: _lama),
      ],
    ),
    penjalan: PenjalanClaudeContoh.urut([
      for (var i = 0; i < 5; i++) hasilSukses(),
    ]),
  );
  p.swing.status = [
    if (!kosong) ...[
      for (final k in _kode) _status(k, 'tp1_tersentuh'),
      _status(
        'SLSL',
        'sl_tersentuh',
        keputusan: {
          'keputusan': 'menunggu_konfirmasi',
          'level': 'sl',
          'tanggal': '2026-11-16',
        },
      ),
    ],
    _status(
      'COCO',
      'tp2_tersentuh',
      keputusan: {
        'keputusan': 'berisiko_turun',
        'level': 'tp2',
        'tanggal': '2026-11-16',
        'selesai_tanggal': '2026-11-16',
      },
    ),
    _status('JALN', 'entry_tersentuh'),
  ];
  return p;
}

final _pemindai = barisPemindaiProvider.overrideWith(
  (ref) async => [
    BarisPemindai(
      kode: 'AAAA',
      tanggal: tanggalAcuanUji,
      tutup: 5700,
      sinyal: const SinyalSaham(label: LabelSinyal.naik, skor: 5, maks: 6),
    ),
  ],
);

ProviderContainer _k(PerlengkapanUji p) {
  final k = p.kontainer([
    _pemindai,
    appConfigProvider.overrideWithValue(_sample),
  ]);
  addTearDown(k.dispose);
  return k;
}

KeadaanAnalisaNaik _s(ProviderContainer k) => k.read(analisaNaikProvider);

void main() {
  test('semua saham perlu keputusan tampil dulu, urut kode, tanpa '
      'potongan 5', () async {
    final p = _p();
    final k = _k(p);
    await k
        .read(analisaNaikProvider.notifier)
        .mulai(mode: ModePutaran.keputusan);

    final h = _s(k) as NaikPilih;
    expect(h.mode, ModePutaran.keputusan);
    expect(
      [for (final i in h.item) i.kode],
      [..._kode.toList()..sort(), 'SLSL'],
    );
    expect(h.item.first.sebab, 'Analisa 3 Nov · TP1 tersentuh');
    expect(h.item.first.baris.sinyal?.skor, 5);
    // Tanpa baris Pemindai: tetap ikut, sinyalnya "-".
    expect(h.item.last.baris.sinyal, isNull);
    expect(
      h.item.last.sebab,
      'Analisa 3 Nov · SL tersentuh · Menunggu konfirmasi',
    );
    expect(h.dipilih, isEmpty);
    expect(p.penjalan.permintaanDiterima, isEmpty);
    expect(p.toko.disimpan, isEmpty);
  });

  test('yang disimpan menggantikan rencana lama dan keluar dari antrean; '
      'yang tidak disimpan tetap', () async {
    final p = _p();
    final k = _k(p);
    final n = k.read(analisaNaikProvider.notifier);
    await n.mulai(mode: ModePutaran.keputusan);
    n
      ..alihAnalisa('AAAA')
      ..alihAnalisa('BBBB');
    await n.analisaTerpilih();
    expect((_s(k) as NaikHasil).mode, ModePutaran.keputusan);
    expect(p.penjalan.permintaanDiterima, hasLength(2));
    expect(p.toko.disimpan, isEmpty);

    n.alih('AAAA');
    await n.simpanTerpilih();
    expect([for (final a in p.toko.disimpan) a.ticker], ['AAAA']);
    final baru = p.toko.baris.last;
    expect(baru.menggantikanId, 'id-AAAA');

    final antrean = {for (final a in k.read(antreanSwingProvider)) a.ticker};
    expect(antrean, isNot(contains('AAAA')));
    expect(antrean, contains('BBBB'));
    expect(k.read(kunciBatchAnalisaBProvider), isFalse);
  });

  test('centang dibatasi sisa kuota; kuota penuh tidak dimulai', () async {
    final k = _k(_p(terpakai: batasHarianAnalisaB - 1));
    final n = k.read(analisaNaikProvider.notifier);
    await n.mulai(mode: ModePutaran.keputusan);
    n
      ..alihAnalisa('AAAA')
      ..alihAnalisa('BBBB');
    expect((_s(k) as NaikPilih).dipilih, {'AAAA'});
    n.alihSemua(); // sudah penuh: dilepas
    expect((_s(k) as NaikPilih).dipilih, isEmpty);
    n.alihSemua(); // hanya sebanyak sisa kuota, dari atas
    expect((_s(k) as NaikPilih).dipilih, {'AAAA'});

    final penuh = _k(_p(terpakai: batasHarianAnalisaB));
    await penuh
        .read(analisaNaikProvider.notifier)
        .mulai(mode: ModePutaran.keputusan);
    final s = _s(penuh) as NaikTidakJalan;
    expect(s.alasan, AlasanNaikTidakJalan.kuotaPenuh);
    expect(s.mode, ModePutaran.keputusan);
  });

  test('antrean kosong dan status gagal dibaca: dua pesan berbeda', () async {
    final kosong = _k(_p(kosong: true));
    await kosong
        .read(analisaNaikProvider.notifier)
        .mulai(mode: ModePutaran.keputusan);
    expect(
      (_s(kosong) as NaikTidakJalan).alasan,
      AlasanNaikTidakJalan.tidakAdaKandidat,
    );

    final p = _p();
    p.swing.galatStatus = true;
    final galat = _k(p);
    await galat
        .read(analisaNaikProvider.notifier)
        .mulai(mode: ModePutaran.keputusan);
    expect(
      (_s(galat) as NaikTidakJalan).alasan,
      AlasanNaikTidakJalan.dataGagal,
    );
    expect(galat.read(kunciBatchAnalisaBProvider), isFalse);
  });

  test('baca ulang berkala yang gagal saat menunggu Pemindai tidak terbaca '
      'sebagai antrean kosong', () async {
    final p = _p();
    late final ProviderContainer k;
    k = p.kontainer([
      appConfigProvider.overrideWithValue(_sample),
      barisPemindaiProvider.overrideWith((ref) async {
        p.swing.galatBaca = true;
        k.invalidate(swingDasarProvider);
        await expectLater(k.read(swingDasarProvider.future), throwsException);
        return const <BarisPemindai>[];
      }),
    ]);
    addTearDown(k.dispose);
    await k
        .read(analisaNaikProvider.notifier)
        .mulai(mode: ModePutaran.keputusan);
    expect((_s(k) as NaikPilih).item, hasLength(8));
  });

  testWidgets('keluar app saat hasil Keputusan Claude belum disimpan: '
      'dialognya menyebut Keputusan Claude', (tester) async {
    final k = _k(_p());
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: k,
        child: const MaterialApp(
          home: PenjagaKeluarAnalisaB(child: Scaffold(body: Text('isi'))),
        ),
      ),
    );
    final n = k.read(analisaNaikProvider.notifier);
    await tester.runAsync(() async {
      await n.mulai(mode: ModePutaran.keputusan);
      n.alihAnalisa('AAAA');
      await n.analisaTerpilih();
    });
    expect(_s(k), isA<NaikHasil>());
    unawaited(tester.binding.handleRequestAppExit());
    await tester.pump();
    await tester.pump();
    expect(
      find.textContaining('Hasil Keputusan Claude belum disimpan'),
      findsOneWidget,
    );
    await tester.tap(find.text('Tetap buka'));
    await tester.pumpAndSettle();
    expect(_s(k), isA<NaikHasil>());
  });

  for (final ukuran in const [Size(1440, 900), Size(1080, 700)]) {
    group('lebar ${ukuran.width.toInt()}', () {
      Future<(ProviderContainer, PerlengkapanUji)> pasang(
        WidgetTester tester, {
        bool kosong = false,
      }) async {
        tester.view.physicalSize = ukuran;
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        final p = _p(kosong: kosong);
        final k = p.kontainer([
          _pemindai,
          appConfigProvider.overrideWithValue(_sample),
          watchlistRepositoryProvider.overrideWithValue(
            WatchlistRepositoryContoh(),
          ),
          sahamTerpilihProvider.overrideWith(_Terpilih.new),
        ]);
        addTearDown(k.dispose);
        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: k,
            child: const MaterialApp(home: Scaffold(body: LayarSwing())),
          ),
        );
        await tester.pumpAndSettle();
        return (k, p);
      }

      Future<void> tekan(WidgetTester tester, String teks) async {
        // Kode juga tampil di daftar kiri dan riwayat; yang ditekan selalu di
        // tombol kartu (kolom kiri, DD76) atau dialog di kolom tengah.
        final f = find.descendant(
          of: find.byWidgetPredicate(
            (w) => w is LapisanAnalisaNaik || w is KartuAnalisaNaik,
          ),
          matching: find.text(teks),
        );
        await tester.ensureVisible(f.last);
        await tester.pumpAndSettle();
        await tester.tap(f.last);
        await tester.pumpAndSettle();
      }

      testWidgets('alur penuh dari tombol di kartu', (tester) async {
        final (k, p) = await pasang(tester);
        await tekan(tester, 'Keputusan Claude (8)');
        expect(
          find.text('Keputusan Claude · Pilih yang dianalisa'),
          findsOneWidget,
        );
        expect(find.textContaining('8 saham perlu keputusan.'), findsOneWidget);
        expect(find.textContaining('Big akum. saja'), findsNothing);
        expect(p.penjalan.permintaanDiterima, isEmpty);

        await tekan(tester, 'Pilih semua');
        expect(find.text('Analisa 8 terpilih'), findsOneWidget);
        await tekan(tester, 'Lepas semua');
        expect(find.text('☑'), findsNothing);
        await tekan(tester, 'AAAA');
        await tekan(tester, 'Analisa 1 terpilih');
        expect(
          find.text('Keputusan Claude · Pilih yang disimpan'),
          findsOneWidget,
        );
        expect(
          find.textContaining('menggantikan rencana lama, jadi'),
          findsOneWidget,
        );
        await tekan(tester, 'AAAA');
        await tekan(tester, 'Simpan 1 terpilih');
        expect([for (final a in p.toko.disimpan) a.ticker], ['AAAA']);
        await tekan(tester, 'Selesai');
        expect(k.read(analisaNaikProvider), isA<NaikSiap>());
        expect(find.text('Keputusan Claude (7)'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });

      // DD75: kotak keputusan hanya muncul bila ada saham yang perlu keputusan.
      testWidgets('tanpa saham perlu keputusan: tombol tidak ada', (
        tester,
      ) async {
        final (k, _) = await pasang(tester, kosong: true);
        expect(find.textContaining('Keputusan Claude'), findsNothing);
        expect(k.read(analisaNaikProvider), isA<NaikSiap>());
        expect(tester.takeException(), isNull);
      });
    });
  }
}
