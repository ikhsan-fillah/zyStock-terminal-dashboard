/// Penjaga keluar app dan langkah memilih kandidat analisa naik tinggi
/// (revisi 18 Des 2026): memilih memegang kunci batch tetapi tidak ada yang
/// berjalan dan tidak ada yang terbuang, jadi keluar tidak ditahan.
library;

import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/broker/kategori_broker.dart';
import 'package:zystock/core/broker/perhatian.dart';
import 'package:zystock/core/pemindai/pemindai.dart';
import 'package:zystock/core/pemindai/sinyal.dart';
import 'package:zystock/core/swing/analisa_b/penjalan_claude.dart';
import 'package:zystock/data/analisa_b/penjalan_claude_contoh.dart';
import 'package:zystock/features/ihsg/data_pemindai.dart';
import 'package:zystock/features/swing/analisa_b/analisa_naik_notifier.dart';
import 'package:zystock/features/swing/analisa_b/keadaan_analisa_naik.dart';
import 'package:zystock/features/swing/analisa_b/kunci_batch_analisa_b.dart';
import 'package:zystock/features/swing/analisa_b/penjaga_keluar_analisa_b.dart';

import 'fake_analisa_b.dart';

void main() {
  testWidgets('memilih kandidat: kunci batch terpasang tetapi keluar tidak '
      'ditahan dan tidak ada dialog', (tester) async {
    final p = PerlengkapanUji();
    final k = p.kontainer([
      barisPemindaiProvider.overrideWith(
        (ref) async => [
          BarisPemindai(
            kode: 'AAAA',
            tanggal: tanggalAcuanUji,
            tutup: 5700,
            sinyal: const SinyalSaham(
              label: LabelSinyal.naik,
              skor: 5,
              maks: 6,
            ),
            alasanServer: const [
              AlasanPerhatian(
                JenisAlasan.big,
                'BIG ▲',
                arah: ArahKategori.akumulasi,
              ),
            ],
          ),
        ],
      ),
    ]);
    addTearDown(k.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: k,
        child: const MaterialApp(
          home: PenjagaKeluarAnalisaB(child: Scaffold(body: Text('isi'))),
        ),
      ),
    );

    await k.read(analisaNaikProvider.notifier).mulai();
    expect(k.read(analisaNaikProvider), isA<NaikPilih>());
    expect(k.read(kunciBatchAnalisaBProvider), isTrue);

    final jawaban = await tester.binding.handleRequestAppExit();
    await tester.pump();
    expect(jawaban, ui.AppExitResponse.exit);
    expect(find.byType(Dialog), findsNothing);
  });

  testWidgets('analisa terpilih berjalan: keluar tetap ditahan dengan dialog', (
    tester,
  ) async {
    final gerbang = Completer<void>();
    final p = PerlengkapanUji(
      penjalan: PenjalanClaudeContoh(
        penangan: (_, _) async {
          await gerbang.future;
          return const HasilMentahClaude(akhir: AkhirJalanClaude.waktuHabis);
        },
      ),
    );
    final k = p.kontainer([
      barisPemindaiProvider.overrideWith(
        (ref) async => [
          BarisPemindai(
            kode: 'AAAA',
            tanggal: tanggalAcuanUji,
            tutup: 5700,
            sinyal: const SinyalSaham(
              label: LabelSinyal.naik,
              skor: 5,
              maks: 6,
            ),
            alasanServer: const [
              AlasanPerhatian(
                JenisAlasan.big,
                'BIG ▲',
                arah: ArahKategori.akumulasi,
              ),
            ],
          ),
        ],
      ),
    ]);
    addTearDown(k.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: k,
        child: const MaterialApp(
          home: PenjagaKeluarAnalisaB(child: Scaffold(body: Text('isi'))),
        ),
      ),
    );
    final n = k.read(analisaNaikProvider.notifier);
    await n.mulai();
    n.alihAnalisa('AAAA');
    final f = n.analisaTerpilih();
    for (
      var i = 0;
      i < 500 && k.read(analisaNaikProvider) is! NaikBerjalan;
      i++
    ) {
      await tester.pump();
    }
    expect(k.read(analisaNaikProvider), isA<NaikBerjalan>());

    unawaited(tester.binding.handleRequestAppExit());
    await tester.pump();
    await tester.pump();
    expect(find.byType(Dialog), findsOneWidget);

    n.batal();
    gerbang.complete();
    await f;
  });
}
