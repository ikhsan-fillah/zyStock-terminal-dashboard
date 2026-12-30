import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/bersama/saham_terpilih.dart';
import 'package:zystock/core/config/app_config.dart';
import 'package:zystock/core/swing/analisa_b/penjalan_claude.dart';
import 'package:zystock/core/swing/analisa_b/penyebab_gagal.dart';
import 'package:zystock/data/analisa_b/penjalan_claude_contoh.dart';
import 'package:zystock/data/models/swing_analisa.dart';
import 'package:zystock/data/repositories/analisa_b_repository.dart';
import 'package:zystock/data/repositories/providers.dart';
import 'package:zystock/data/repositories/watchlist_repository_contoh.dart';
import 'package:zystock/features/swing/analisa_b/analisa_b_notifier.dart';
import 'package:zystock/features/swing/analisa_b/format_analisa_b.dart';
import 'package:zystock/features/swing/analisa_b/keadaan_analisa_b.dart';
import 'package:zystock/features/swing/analisa_b/tampilan_analisa_b.dart';
import 'package:zystock/features/swing/layar_swing.dart';
import 'package:zystock/features/swing/panel_hasil_analisa.dart';

import 'fake_analisa_b.dart';

const _sample = AppConfig(
  supabaseUrl: '',
  supabasePublishableKey: '',
  modeMentah: 'sample',
);

/// Lebar standar dan sempit (lebar minimum cangkang, `lebarMinimumShell`).
const _standar = Size(1440, 900);
const _sempit = Size(1080, 700);

class _Terpilih extends SahamTerpilihNotifier {
  @override
  String build() => 'BBCA';
}

/// Notifier yang mulai dari keadaan tertentu.
class _NotifierTetap extends AnalisaBNotifier {
  _NotifierTetap(this.awal);

  final KeadaanAnalisaB awal;

  @override
  KeadaanAnalisaB build() => awal;
}

SwingAnalisa _analisa({
  required DateTime tanggal,
  required String id,
  String versi = 'swing-claude-v1',
  String? menggantikan,
  double bawah = 5475,
}) => SwingAnalisa(
  ticker: 'BBCA',
  tanggal: tanggal,
  id: id,
  ruleVersion: versi,
  menggantikanId: menggantikan,
  zonaBawah: bawah,
  zonaAtas: bawah + 100,
  sl: bawah - 200,
  tp1: bawah + 450,
  tp2: bawah + 600,
  keyakinan: 2,
);

Future<ProviderContainer> _pasang(
  WidgetTester tester,
  PerlengkapanUji p, {
  Size ukuran = _standar,
  KeadaanAnalisaB? keadaan,
  List<Override> tambahan = const [],
}) async {
  tester.view.physicalSize = ukuran;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final k = p.kontainer([
    appConfigProvider.overrideWithValue(_sample),
    watchlistRepositoryProvider.overrideWithValue(WatchlistRepositoryContoh()),
    sahamTerpilihProvider.overrideWith(_Terpilih.new),
    if (keadaan != null)
      analisaBProvider.overrideWith(() => _NotifierTetap(keadaan)),
    ...tambahan,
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

Finder _tombolClaude() => find.byType(TombolAnalisaClaude);

Future<void> _tekan(WidgetTester tester, Finder f) async {
  await tester.ensureVisible(f);
  await tester.pumpAndSettle();
  await tester.tap(f);
  await tester.pumpAndSettle();
}

/// Penjalan yang menggantung sampai [selesai] diisi.
(PenjalanClaudeContoh, Completer<HasilMentahClaude>) _menggantung() {
  final selesai = Completer<HasilMentahClaude>();
  return (PenjalanClaudeContoh(penangan: (_, _) => selesai.future), selesai);
}

void main() {
  group('format', () {
    test('jam, lama, dan selisih (aturan d, f, g)', () {
      expect(teksJamAnalisa(14), '0:14');
      expect(teksJamAnalisa(180), '3:00');
      expect(teksLamaAnalisa(const Duration(seconds: 24)), '24 detik');
      expect(teksLamaAnalisa(const Duration(seconds: 65)), '1 menit 5 detik');
      expect(teksSelisihAnalisa(5475, 6050), '▲ +575');
      expect(teksSelisihAnalisa(5475, 5450), '▼ −25');
      expect(teksSelisihAnalisa(5475, 5475), '◆ 0');
      expect(teksSelisihAnalisa(null, 5475), '-');
    });
  });

  for (final ukuran in [_standar, _sempit]) {
    group('lebar ${ukuran.width.toInt()}', () {
      testWidgets('siap: tombol Claude di samping Analisa naik tinggi, panel '
          'hari ini', (tester) async {
        await _pasang(
          tester,
          PerlengkapanUji(toko: TokoAnalisaUji(terpakai: 2)),
          ukuran: ukuran,
        );
        expect(find.text('Analisa dengan Claude'), findsOneWidget);
        expect(find.text('Analisa naik tinggi'), findsOneWidget);
        // DD77: "Salin permintaan" kembali di kepala panel.
        expect(find.text('Salin permintaan'), findsOneWidget);
        expect(find.text('Permintaan hari ini'), findsOneWidget);
        expect(find.text('2 dari 10'), findsOneWidget);
      });

      testWidgets('dialog konfirmasi lalu Batal', (tester) async {
        final p = PerlengkapanUji(toko: TokoAnalisaUji(terpakai: 2));
        final k = await _pasang(tester, p, ukuran: ukuran);
        await _tekan(tester, _tombolClaude());
        expect(
          find.text('Jalankan analisa BBCA dengan Claude Code?'),
          findsOneWidget,
        );
        expect(find.textContaining('Sonnet'), findsOneWidget);
        expect(find.textContaining('Batas 3 menit'), findsOneWidget);
        expect(find.textContaining('kuota langganan Claude'), findsOneWidget);
        expect(find.textContaining('Hari ini 2 dari 10'), findsOneWidget);
        expect(
          find.textContaining('skenario edukatif dan teknis'),
          findsOneWidget,
        );
        await _tekan(tester, find.text('Batal'));
        expect(k.read(analisaBProvider), isA<AnalisaBSiap>());
        expect(find.textContaining('Jalankan analisa BBCA'), findsNothing);
        expect(p.penjalan.permintaanDiterima, isEmpty);
      });

      testWidgets('berjalan: empat tahap, waktu, tombol mati, Batal', (
        tester,
      ) async {
        final (penjalan, selesai) = _menggantung();
        final p = PerlengkapanUji(penjalan: penjalan);
        final k = await _pasang(tester, p, ukuran: ukuran);
        await _tekan(tester, _tombolClaude());
        await _tekan(tester, find.text('Jalankan analisa'));
        p.jam.maju(14);
        await tester.pump();
        for (final t in TahapAnalisaB.values) {
          expect(
            find.descendant(
              of: find.byType(TampilanBerjalanB),
              matching: find.text(t.label),
            ),
            findsOneWidget,
            reason: t.label,
          );
        }
        expect(find.text('0:14'), findsWidgets);
        expect(find.textContaining('Batas 3:00'), findsOneWidget);
        expect(find.text('Sedang berjalan…'), findsOneWidget);
        // G4: tombol mati, klik tidak membuka dialog.
        await _tekan(tester, _tombolClaude());
        expect(find.textContaining('Jalankan analisa BBCA'), findsNothing);
        expect(p.penjalan.permintaanDiterima, hasLength(1));

        await _tekan(tester, find.text('Batal'));
        expect(
          (k.read(analisaBProvider) as AnalisaBBerjalan).membatalkan,
          isTrue,
        );
        expect(find.textContaining('Membatalkan analisa BBCA'), findsOneWidget);
        selesai.complete(hasilSukses());
        await tester.pumpAndSettle();
        expect(k.read(analisaBProvider), isA<AnalisaBSiap>());
        expect(p.toko.disimpan, isEmpty);
      });

      testWidgets('saham lain: banner dengan alasan tombol mati', (
        tester,
      ) async {
        final k = await _pasang(
          tester,
          PerlengkapanUji(),
          ukuran: ukuran,
          keadaan: const AnalisaBBerjalan(
            ticker: 'CBRE',
            tahap: TahapAnalisaB.analisa,
            detik: 7,
          ),
        );
        expect(
          find.textContaining('Analisa CBRE sedang berjalan (0:07)'),
          findsOneWidget,
        );
        expect(find.text('Sedang berjalan…'), findsOneWidget);
        await _tekan(tester, find.text('Lihat CBRE'));
        expect(k.read(sahamTerpilihProvider), 'CBRE');
        expect(find.textContaining('Claude sedang menganalisa CBRE'), findsOne);
      });

      testWidgets('selesai: perbandingan lama dan baru', (tester) async {
        final lama = _analisa(tanggal: DateTime.utc(2026, 11, 23), id: 'lama');
        final baru = _analisa(
          tanggal: DateTime.utc(2026, 12, 14),
          id: 'baru',
          versi: 'swing-claude-cli-v1',
          menggantikan: 'lama',
          bawah: 6050,
        );
        final k = await _pasang(
          tester,
          PerlengkapanUji(toko: TokoAnalisaUji(awal: [lama, baru])),
          ukuran: ukuran,
          keadaan: AnalisaBSelesai(
            ticker: 'BBCA',
            baru: baru,
            lama: lama,
            durasi: const Duration(seconds: 24),
          ),
        );
        expect(find.text('✓ TERSIMPAN'), findsOneWidget);
        expect(find.textContaining('24 detik'), findsWidgets);
        expect(find.text('Lama · 23 Nov 2026'), findsOneWidget);
        expect(find.text('Baru · 14 Des 2026'), findsOneWidget);
        expect(find.text('▲ +575'), findsWidgets);
        expect(find.text('Versi aturan: swing-claude-cli-v1'), findsOneWidget);
        await _tekan(tester, find.text('Lihat analisa baru'));
        expect(k.read(analisaBProvider), isA<AnalisaBSiap>());
        expect(find.text('✓ TERSIMPAN'), findsNothing);
      });

      testWidgets('selesai tanpa analisa lama', (tester) async {
        final baru = _analisa(
          tanggal: DateTime.utc(2026, 12, 14),
          id: 'baru',
          versi: 'swing-claude-cli-v1',
        );
        await _pasang(
          tester,
          PerlengkapanUji(toko: TokoAnalisaUji(awal: [baru])),
          ukuran: ukuran,
          keadaan: AnalisaBSelesai(ticker: 'BBCA', baru: baru),
        );
        expect(find.text('Lama · -'), findsOneWidget);
        expect(
          find.text('Belum pernah ada analisa BBCA sebelumnya.'),
          findsOneWidget,
        );
      });

      for (final penyebab in PenyebabGagal.values) {
        testWidgets('gagal: ${penyebab.name}', (tester) async {
          await _pasang(
            tester,
            PerlengkapanUji(),
            ukuran: ukuran,
            keadaan: AnalisaBGagal(
              ticker: 'BBCA',
              penyebab: penyebab,
              rincian: 'rincian ${penyebab.name}',
            ),
          );
          expect(
            find.text('✕ ${tagPenyebabAnalisa(penyebab)}'),
            findsOneWidget,
          );
          expect(find.text(penyebab.judul), findsOneWidget);
          expect(find.text(penyebab.rincian), findsOneWidget);
          expect(
            find.text('Rincian: rincian ${penyebab.name}'),
            findsOneWidget,
          );
          expect(find.text('Tidak dihitung'), findsOneWidget);
          expect(find.text('Tidak ada.'), findsOneWidget);
          expect(find.text('Coba lagi'), findsOneWidget);
          expect(find.text('Coba lagi dengan Claude'), findsOneWidget);
          expect(find.text('Salin permintaan (cara lama)'), findsOneWidget);
          // Tanpa pengaturan, tombolnya tidak ditawarkan.
          expect(find.text('Buka pengaturan'), findsNothing);
        });
      }

      testWidgets('gagal simpan: izin belum terpasang', (tester) async {
        const galat = IzinBelumTerpasangAnalisaB();
        final k = await _pasang(
          tester,
          PerlengkapanUji(),
          ukuran: ukuran,
          keadaan: AnalisaBGagal(
            ticker: 'BBCA',
            penyebab: PenyebabGagal.periksa,
            rincian: galat.pesan,
            galatSimpan: galat,
          ),
        );
        expect(find.text('✕ GAGAL SIMPAN'), findsOneWidget);
        expect(find.text(galat.pesan), findsOneWidget);
        expect(find.text('Tidak ada.'), findsOneWidget);
        await _tekan(tester, find.text('Tutup'));
        expect(k.read(analisaBProvider), isA<AnalisaBSiap>());
      });

      testWidgets('terkirim tetapi belum terbaca: tidak mengaku kosong', (
        tester,
      ) async {
        final k = await _pasang(
          tester,
          PerlengkapanUji(),
          ukuran: ukuran,
          keadaan: const AnalisaBGagal(
            ticker: 'BBCA',
            penyebab: PenyebabGagal.periksa,
            rincian: 'belum terbaca ulang',
            sudahDikirim: true,
          ),
        );
        expect(find.textContaining('Tidak ada.'), findsNothing);
        expect(find.textContaining('Belum pasti.'), findsOneWidget);
        expect(find.text('Coba lagi'), findsNothing);
        await _tekan(tester, find.text('Muat ulang daftar'));
        expect(k.read(analisaBProvider), isA<AnalisaBSiap>());
      });

      testWidgets('ditolak: sudah ada, analisanya ditampilkan', (tester) async {
        final ada = _analisa(
          tanggal: DateTime.utc(2026, 12, 14),
          id: 'ada',
          versi: 'swing-claude-cli-v1',
        );
        await _pasang(
          tester,
          PerlengkapanUji(toko: TokoAnalisaUji(awal: [ada])),
          ukuran: ukuran,
          keadaan: AnalisaBDitolak(
            ticker: 'BBCA',
            alasan: AlasanDitolakAnalisaB.sudahAda,
            tanggalAcuan: ada.tanggal,
            analisaAda: ada,
          ),
        );
        expect(find.text('SUDAH ADA'), findsOneWidget);
        expect(find.textContaining('per 14 Des 2026 sudah ada'), findsOne);
        expect(find.byType(HasilAnalisa), findsOneWidget);
      });

      testWidgets('ditolak: kuota penuh', (tester) async {
        await _pasang(
          tester,
          PerlengkapanUji(),
          ukuran: ukuran,
          keadaan: const AnalisaBDitolak(
            ticker: 'BBCA',
            alasan: AlasanDitolakAnalisaB.kuotaPenuh,
            terpakaiHariIni: 10,
            batas: 10,
          ),
        );
        expect(
          find.textContaining('10 dari 10 analisa otomatis'),
          findsOneWidget,
        );
      });

      testWidgets('kuota 10/10: tombol mati dengan alasan (G5)', (
        tester,
      ) async {
        final p = PerlengkapanUji(toko: TokoAnalisaUji(terpakai: 10));
        final k = await _pasang(tester, p, ukuran: ukuran);
        expect(find.textContaining('10 dari 10 analisa hari ini'), findsOne);
        expect(find.text('10 dari 10'), findsOneWidget);
        expect(find.text('KUOTA PENUH'), findsWidgets);
        await _tekan(tester, _tombolClaude());
        expect(k.read(analisaBProvider), isA<AnalisaBSiap>());
        expect(find.textContaining('Jalankan analisa BBCA'), findsNothing);
      });

      testWidgets('variabel kunci API: peringatan (G7)', (tester) async {
        await _pasang(
          tester,
          PerlengkapanUji(peringatanKunci: true),
          ukuran: ukuran,
        );
        expect(find.text('DITAHAN'), findsOneWidget);
        expect(find.text(PenyebabGagal.kunci.rincian), findsOneWidget);
      });
    });
  }

  testWidgets('alur penuh: konfirmasi, jalankan, tersimpan', (tester) async {
    final p = PerlengkapanUji(toko: TokoAnalisaUji(terpakai: 2));
    await _pasang(tester, p);
    await _tekan(tester, _tombolClaude());
    await _tekan(tester, find.text('Jalankan analisa'));
    expect(p.toko.disimpan, hasLength(1));
    expect(find.text('✓ TERSIMPAN'), findsOneWidget);
    expect(find.text('3 dari 10'), findsOneWidget);
  });

  testWidgets('Buka pengaturan tampil bila cangkang menyediakannya', (
    tester,
  ) async {
    var dibuka = 0;
    await _pasang(
      tester,
      PerlengkapanUji(),
      keadaan: const AnalisaBGagal(
        ticker: 'BBCA',
        penyebab: PenyebabGagal.tidakada,
        rincian: 'claude.exe tidak ditemukan.',
      ),
      tambahan: [
        bukaPengaturanClaudeProvider.overrideWithValue((_) => dibuka++),
      ],
    );
    await _tekan(tester, find.text('Buka pengaturan'));
    expect(dibuka, 1);
  });
}
