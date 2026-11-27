import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/broker/keadaan_broker.dart';
import 'package:zystock/core/config/app_config.dart';
import 'package:zystock/core/data_contoh/bar_contoh.dart';
import 'package:zystock/core/swing/kalimat_permintaan.dart';
import 'package:zystock/core/swing/ringkasan_hasil.dart';
import 'package:zystock/data/models/swing_analisa.dart';
import 'package:zystock/data/repositories/broker_repository_contoh.dart';
import 'package:zystock/data/repositories/ml_repository_contoh.dart';
import 'package:zystock/data/repositories/providers.dart';
import 'package:zystock/data/repositories/swing_repository.dart';
import 'package:zystock/data/repositories/watchlist_repository_contoh.dart';
import 'package:zystock/features/shell/saham_terpilih.dart';
import 'package:zystock/features/swing/layar_swing.dart';
import 'package:zystock/features/swing/panel_donat_riwayat.dart';
import 'package:zystock/features/swing/panel_swing_ringkas.dart';
import 'package:zystock/ui/komponen/zy_panel.dart';
import 'package:zystock/ui/komponen/zy_text_field.dart';

import '../shell/fake_harga.dart';

/// Repositori swing live tiruan: database belum punya analisa, jadi kosong.
/// Tes tidak boleh menyentuh jaringan, jadi tidak memakai klien Supabase.
class _SwingKosong implements SwingRepository {
  const _SwingKosong();

  @override
  Future<List<SwingAnalisa>> semua({int batas = 200}) async => const [];
}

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
const _live = AppConfig(
  supabaseUrl: 'https://contoh.invalid',
  supabasePublishableKey: 'bukan-kunci',
  modeMentah: 'live',
);

/// Memasang [isi] dengan semua repositori contoh. [live] memakai konfigurasi
/// live dan repositori swing live (jujur kosong); sisanya tetap contoh supaya
/// uji tidak menyentuh jaringan.
Future<void> _pasang(
  WidgetTester tester, {
  String kode = 'BBCA',
  bool live = false,
  Size ukuran = const Size(1440, 900),
  Widget isi = const LayarSwing(),
}) async {
  tester.view.physicalSize = ukuran;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(ProviderScope(
    overrides: [
      appConfigProvider.overrideWithValue(live ? _live : _sample),
      hargaRepositoryProvider.overrideWithValue(const HargaTiruan()),
      mlRepositoryProvider.overrideWithValue(const MlRepositoryContoh()),
      watchlistRepositoryProvider.overrideWithValue(WatchlistRepositoryContoh()),
      brokerRepositoryProvider.overrideWithValue(
        const BrokerRepositoryContoh(keadaan: KeadaanBroker.kosong),
      ),
      if (live) swingRepositoryProvider.overrideWithValue(const _SwingKosong()),
      sahamTerpilihProvider.overrideWith(() => _Terpilih(kode)),
    ],
    child: MaterialApp(home: Scaffold(body: isi)),
  ));
  await tester.pumpAndSettle();
}

/// Memasang clipboard tiruan pada channel 'flutter/platform'. Mengembalikan
/// fungsi pembaca teks terakhir yang disalin. [gagal] membuat penyalinan
/// melempar PlatformException.
String? Function() _clipboardTiruan(WidgetTester tester, {bool gagal = false}) {
  String? disalin;
  tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
    SystemChannels.platform,
    (call) async {
      if (call.method == 'Clipboard.setData') {
        if (gagal) throw PlatformException(code: 'gagal');
        disalin = (call.arguments as Map)['text'] as String?;
      }
      return null;
    },
  );
  addTearDown(() => tester.binding.defaultBinaryMessenger
      .setMockMethodCallHandler(SystemChannels.platform, null));
  return () => disalin;
}

Finder _kolom(String label) => find.descendant(
      of: find.byWidgetPredicate((w) => w is ZyTextField && w.label == label),
      matching: find.byType(TextField),
    );

String _isiKolom(WidgetTester tester, String label) =>
    tester.widget<TextField>(_kolom(label)).controller!.text;

final _kalimatBbca = bangunKalimatPermintaan('BBCA', tanggalAkhirContoh);

void main() {
  group('Analisa swing (mode sample, BBCA)', () {
    testWidgets('tiga kolom: daftar 300 | tengah fleksibel | kanan 360',
        (tester) async {
      await _pasang(tester);
      Size ukuran(String judul) => tester.getSize(find.ancestor(
          of: find.text(judul), matching: find.byType(ZyPanel)));
      expect(ukuran('SAHAM').width, 300);
      expect(ukuran('HASIL ANALISA SELESAI').width, 360);
      expect(ukuran('RIWAYAT').width, 360);
      // 1440 - 12 (padding) - 300 - 360 - 12 (jarak) = 756
      expect(ukuran('ANALISA').width, 756);
    });

    testWidgets('judul panel dan pemeriksaan data berisi data nyata',
        (tester) async {
      await _pasang(tester);
      expect(find.text('SAHAM'), findsOneWidget);
      // Satu panel "ANALISA" (tidak ada lagi "Minta analisa" dan "Hasil
      // analisa" terpisah); "Minta analisa" kini tombol di header.
      expect(find.text('ANALISA'), findsOneWidget);
      expect(find.text('MINTA ANALISA'), findsNothing);
      expect(find.text('HASIL ANALISA'), findsNothing);
      expect(find.text('Minta analisa'), findsOneWidget);
      expect(find.text('BBCA'), findsWidgets);
      expect(find.text('HASIL ANALISA SELESAI'), findsOneWidget);
      expect(find.text('RIWAYAT'), findsOneWidget);
      expect(find.text('PEMERIKSAAN DATA'), findsOneWidget);
      for (final b in [
        'Harga harian (Yahoo)',
        'Skor ML model aktif',
        'Broker summary (Stockbit)',
        'Berita',
        'Fundamental',
      ]) {
        expect(find.text(b), findsOneWidget, reason: b);
      }
      expect(find.textContaining('17 Nov · '), findsWidgets);
      expect(find.textContaining('belum ada data · dilewati'), findsOneWidget,
          reason: 'broker kosong dilewati');
      expect(find.textContaining('dimatikan · dilewati'), findsOneWidget);
      expect(find.textContaining('ditunda · dilewati'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('kalimat memakai tanggal penutupan data, bukan jam komputer',
        (tester) async {
      await _pasang(tester);
      // Kalimat baru tampil (di kartu kecil) setelah tombol ditekan.
      expect(find.text(_kalimatBbca), findsNothing);
      final disalin = _clipboardTiruan(tester);
      await tester.tap(find.text('Minta analisa'));
      await tester.pumpAndSettle();
      expect(find.text(_kalimatBbca), findsOneWidget);
      expect(
        find.text('Tempel kalimat ini ke Claude Code di folder proyek zyStock:'),
        findsOneWidget,
      );
      expect(disalin(), _kalimatBbca);
      expect(_kalimatBbca, contains('per penutupan 17 Nov 2026'));
      expect(_kalimatBbca, contains('Simpan hasilnya ke $targetSimpanSwing.'));
    });

    testWidgets('hasil lengkap: keyakinan, level, R:R, chart, argumen, batal',
        (tester) async {
      await _pasang(tester);
      expect(find.text('Keputusan Claude'), findsOneWidget);
      expect(find.textContaining('/5'), findsOneWidget);
      for (final k in ['Zona entry bawah', 'Zona entry atas', 'Stop loss', 'TP 1', 'TP 2']) {
        expect(_kolom(k), findsOneWidget, reason: k);
      }
      expect(find.text('R : R (TP1 / TP2)'), findsOneWidget);
      expect(find.text('DASAR ARGUMEN'), findsOneWidget);
      for (final t in ['TEKNIKAL', 'ML', 'BROKER · KONTEKS']) {
        expect(find.text(t), findsOneWidget, reason: t);
      }
      expect(find.text('BATAL BILA'), findsOneWidget);
      expect(find.textContaining('Skenario, bukan saran investasi.'), findsOneWidget);
      expect(find.textContaining('belum terkalibrasi'), findsOneWidget);
      expect(find.textContaining(RegExp(r'^Analisa \d')), findsOneWidget);
      expect(find.text('catatan'), findsNothing);
      expect(find.textContaining('CATATAN CLAUDE'), findsNothing);
      expect(find.textContaining('BIAS'), findsWidgets);
      // Analisa terbaru berumur 2 hari bursa: peringatan umur dengan angka nyata.
      expect(find.textContaining('hari bursa). Cek ulang level'), findsOneWidget);
      expect(find.textContaining('DISESUAIKAN'), findsNothing);
    });
  });

  group('tombol salin', () {
    testWidgets('menyalin kalimat yang benar dan menampilkan kartu MENUNGGU',
        (tester) async {
      final disalin = _clipboardTiruan(tester);
      await _pasang(tester);
      expect(find.textContaining('MENUNGGU · MANUAL'), findsNothing);

      await tester.tap(find.text('Minta analisa'));
      await tester.pumpAndSettle();

      expect(disalin(), _kalimatBbca);
      expect(find.textContaining('MENUNGGU · MANUAL'), findsOneWidget);
      expect(find.text('Tersalin ke clipboard ✓'), findsOneWidget);
      expect(find.text('Gagal menyalin. Blok teks di atas lalu Ctrl+C.'), findsNothing);
    });

    testWidgets('gagal menyalin: pesan galat, kalimat tetap bisa diblok',
        (tester) async {
      _clipboardTiruan(tester, gagal: true);
      await _pasang(tester);
      await tester.tap(find.text('Minta analisa'));
      await tester.pumpAndSettle();
      expect(find.text('Gagal menyalin. Blok teks di atas lalu Ctrl+C.'), findsOneWidget);
      expect(find.text('Tersalin ke clipboard ✓'), findsNothing);
      expect(find.byType(SelectableText), findsOneWidget);
    });

    testWidgets('permintaan disetel ulang ketika hasil analisa baru terbaca',
        (tester) async {
      _clipboardTiruan(tester);
      await _pasang(tester, kode: 'BBRI');
      expect(find.textContaining('Belum pernah ada analisa swing untuk BBRI'), findsOneWidget);

      await tester.tap(find.text('Minta analisa'));
      await tester.pumpAndSettle();
      expect(find.textContaining('MENUNGGU · MANUAL'), findsOneWidget);

      await tester.tap(find.text('Simulasikan hasil masuk (mockup)'));
      await tester.pumpAndSettle();
      expect(find.textContaining('MENUNGGU · MANUAL'), findsNothing);
      expect(find.textContaining('Belum pernah ada analisa swing untuk BBRI'), findsNothing);
      expect(find.text('Keputusan Claude'), findsOneWidget);
    });
  });

  group('level bisa diubah (DISESUAIKAN)', () {
    testWidgets('muncul saat berbeda dari saran, hilang saat disetel ulang',
        (tester) async {
      await _pasang(tester);
      final slAsli = _isiKolom(tester, 'Stop loss');
      final rrAsli = find.textContaining(RegExp(r'^1:'));
      final teksRrAsli = tester.widget<Text>(rrAsli.first).data;

      await tester.enterText(_kolom('Stop loss'), '1');
      await tester.pumpAndSettle();
      expect(find.textContaining('DISESUAIKAN'), findsWidgets);
      expect(find.text('Setel ulang ke saran Claude'), findsOneWidget);
      final teksRrBaru = tester.widget<Text>(find.textContaining(RegExp(r'^1:')).first).data;
      expect(teksRrBaru, isNot(teksRrAsli), reason: 'R:R ikut berubah');
      expect(teksRrBaru, '1:0,1');
      expect(find.textContaining(RegExp(r'^1:')), findsNWidgets(2),
          reason: 'dua kotak R : R (TP1 dan TP2)');

      await tester.tap(find.text('Setel ulang ke saran Claude'));
      await tester.pumpAndSettle();
      expect(find.textContaining('DISESUAIKAN'), findsNothing);
      expect(find.text('Setel ulang ke saran Claude'), findsNothing);
      expect(_isiKolom(tester, 'Stop loss'), slAsli);
      expect(tester.widget<Text>(find.textContaining(RegExp(r'^1:')).first).data, teksRrAsli);
    });

    testWidgets('mengetik kembali nilai saran juga menghapus DISESUAIKAN',
        (tester) async {
      await _pasang(tester);
      final slAsli = _isiKolom(tester, 'Stop loss');
      await tester.enterText(_kolom('Stop loss'), '1');
      await tester.pumpAndSettle();
      expect(find.textContaining('DISESUAIKAN'), findsWidgets);
      await tester.enterText(_kolom('Stop loss'), slAsli);
      await tester.pumpAndSettle();
      expect(find.textContaining('DISESUAIKAN'), findsNothing);
    });

    testWidgets('SL di atas entry: R:R menulis "SL harus di bawah entry"',
        (tester) async {
      await _pasang(tester);
      await tester.enterText(_kolom('Stop loss'), '99.999.999');
      await tester.pumpAndSettle();
      expect(find.text('SL harus di bawah entry'), findsOneWidget);
    });

    testWidgets('bukan angka: pesan "Angka saja" dan R:R tidak dihitung',
        (tester) async {
      await _pasang(tester);
      await tester.enterText(_kolom('TP 1'), 'abc');
      await tester.pumpAndSettle();
      expect(find.text('Angka saja, mis. 9.450 atau 9450,5'), findsOneWidget);
      expect(find.text('Isi semua angka dengan benar'), findsOneWidget);
    });

    testWidgets('penyesuaian tetap di memori saat berpindah saham dan kembali',
        (tester) async {
      await _pasang(tester);
      await tester.enterText(_kolom('Stop loss'), '1');
      await tester.pumpAndSettle();
      // Memilih baris CUAN di daftar, lalu BBCA lagi.
      await tester.tap(find.text('CUAN').first);
      await tester.pumpAndSettle();
      expect(find.text('CUAN'), findsWidgets);
      expect(find.text('ANALISA'), findsOneWidget);
      expect(find.textContaining('DISESUAIKAN'), findsNothing);
      await tester.tap(find.text('BBCA').first);
      await tester.pumpAndSettle();
      expect(_isiKolom(tester, 'Stop loss'), '1');
      expect(find.textContaining('DISESUAIKAN'), findsWidgets);
    });
  });

  group('donat dan riwayat', () {
    testWidgets('hanya analisa selesai dihitung; berjalan disebut terpisah',
        (tester) async {
      await tester.pumpWidget(const MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 340,
            child: IsiDonat(
              ringkasan: RingkasanHasil(tp1: 2, tp2: 1, cutLoss: 1, berjalan: 3),
            ),
          ),
        ),
      ));
      expect(find.text('4'), findsWidgets, reason: 'n di tengah donat');
      expect(find.text('selesai'), findsOneWidget);
      expect(find.textContaining('terlalu kecil'), findsNothing);
      expect(find.textContaining('di bawah 30 (ambang USULAN)'), findsOneWidget);
      // Legenda memuat simbol dan teks, bukan hanya warna.
      for (final k in ['TP1 tercapai', 'TP2 tercapai', 'Sideways', 'Cut loss']) {
        expect(find.text(k), findsOneWidget, reason: k);
      }
      expect(find.text('50%'), findsOneWidget);
    });

    testWidgets('tanpa analisa: "-" dan status kosong, bukan angka 0',
        (tester) async {
      await tester.pumpWidget(const MaterialApp(
        home: Scaffold(
          body: SizedBox(width: 340, child: IsiDonat(ringkasan: RingkasanHasil())),
        ),
      ));
      expect(find.text('-'), findsWidgets);
      expect(find.text('Belum ada analisa swing'), findsOneWidget);
      expect(find.text('0'), findsNothing);
      expect(find.textContaining('0%'), findsNothing);
      expect(find.textContaining('PERHATIAN'), findsNothing);
    });

    testWidgets('hanya berjalan: donat "-", bukan angka 0', (tester) async {
      await tester.pumpWidget(const MaterialApp(
        home: Scaffold(
          body: SizedBox(width: 340, child: IsiDonat(ringkasan: RingkasanHasil(berjalan: 2))),
        ),
      ));
      expect(find.text('-'), findsWidgets);
      expect(find.text('0'), findsNothing);
    });

    testWidgets('riwayat memuat Tanggal, Kode, Bias, Hasil dari data contoh',
        (tester) async {
      await _pasang(tester);
      for (final h in ['TANGGAL', 'BIAS', 'HASIL']) {
        expect(find.text(h), findsOneWidget, reason: h);
      }
      expect(find.text('KODE'), findsNWidgets(2), reason: 'daftar saham dan riwayat');
      expect(find.textContaining(RegExp(r'analisa . gulir$')), findsOneWidget);
      expect(find.textContaining(RegExp(r'^(▲ naik|◆ menunggu)$')), findsWidgets);
      expect(find.textContaining(RegExp(r'^(berjalan|[✓✗◆] )')), findsWidgets);
    });
  });

  group('daftar saham dan aturan buka', () {
    testWidgets('kolom cari menyaring daftar', (tester) async {
      await _pasang(tester);
      final daftar = find.ancestor(of: find.text('SAHAM'), matching: find.byType(ZyPanel));
      Finder kode(String k) => find.descendant(of: daftar, matching: find.text(k));
      expect(kode('CUAN'), findsOneWidget);
      await tester.enterText(_kolom('Cari kode'), 'bb');
      await tester.pumpAndSettle();
      expect(kode('BBCA'), findsOneWidget);
      expect(kode('CUAN'), findsNothing);
    });

    testWidgets('Pilih menolak kode tanpa data dengan pesan panduan',
        (tester) async {
      await _pasang(tester);
      await tester.enterText(_kolom('Cari kode'), 'zzzz');
      await tester.tap(find.text('Pilih'));
      await tester.pumpAndSettle();
      expect(
        find.textContaining('ZZZZ belum ada datanya di zyStock, jadi belum bisa '
            'dianalisa. Tambahkan dulu ke watchlist di tab Detail saham; data Yahoo '
            'akan diambil.'),
        findsOneWidget,
      );
      expect(find.text('BBCA'), findsWidgets, reason: 'pilihan tidak berubah');
    });

    testWidgets('Pilih menolak kode bukan 4 huruf', (tester) async {
      await _pasang(tester);
      await tester.enterText(_kolom('Cari kode'), 'abc');
      await tester.tap(find.text('Pilih'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Kode IDX harus 4 huruf.'), findsOneWidget);
    });

    testWidgets('Pilih menolak IHSG; kode bukan watchlist yang punya data boleh',
        (tester) async {
      await _pasang(tester);
      await tester.enterText(_kolom('Cari kode'), 'ihsg');
      await tester.tap(find.text('Pilih'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Analisa swing hanya untuk saham.'), findsOneWidget);

      await tester.enterText(_kolom('Cari kode'), 'tlkm');
      await tester.tap(find.text('Pilih'));
      await tester.pumpAndSettle();
      expect(find.text('TLKM'), findsWidgets);
      expect(find.textContaining('Belum pernah ada analisa swing untuk TLKM'), findsOneWidget);
    });

    testWidgets('saham tanpa data harga: tombol salin nonaktif dengan alasan',
        (tester) async {
      final disalin = _clipboardTiruan(tester);
      await _pasang(tester, kode: 'ZZZZ');
      expect(find.textContaining('ZZZZ belum ada datanya di zyStock'), findsWidgets);
      await tester.tap(find.text('Minta analisa'), warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(disalin(), isNull);
      expect(find.textContaining('MENUNGGU · MANUAL'), findsNothing);
    });

    testWidgets('IHSG terpilih: analisa hanya untuk saham', (tester) async {
      await _pasang(tester, kode: '^JKSE');
      expect(find.text('Analisa swing hanya untuk saham'), findsOneWidget);
      expect(find.text('Minta analisa'), findsNothing);
    });
  });

  group('mode live jujur', () {
    testWidgets('semua "belum ada": donat "-", tanpa riwayat, tanpa simulasi',
        (tester) async {
      await _pasang(tester, live: true);
      expect(find.text('BELUM ADA ANALISA'), findsOneWidget);
      expect(
        find.textContaining('Belum pernah ada analisa swing untuk BBCA'),
        findsOneWidget,
      );
      expect(find.text('Belum ada riwayat'), findsOneWidget);
      expect(find.textContaining('Simulasikan hasil masuk'), findsNothing);
      expect(find.text('Keputusan Claude'), findsNothing);
      expect(find.text('BELUM'), findsWidgets);
      // Tombol salin tetap hidup: permintaan bisa dibawa ke Claude Code.
      final disalin = _clipboardTiruan(tester);
      await tester.tap(find.text('Minta analisa'));
      await tester.pumpAndSettle();
      expect(disalin(), _kalimatBbca);
    });
  });

  group('panel ringkas di Utama', () {
    testWidgets('sample BBCA: bias, tanggal, level, R:R, donat, tombol, Buka',
        (tester) async {
      final disalin = _clipboardTiruan(tester);
      await _pasang(
        tester,
        isi: const SizedBox(width: 370, height: 580, child: PanelSwingRingkas()),
      );
      expect(find.text('ANALISA SWING · CLAUDE'), findsOneWidget);
      expect(find.text('BBCA'), findsOneWidget);
      expect(find.text('MANUAL'), findsOneWidget);
      expect(find.text('Buka'), findsOneWidget);
      for (final k in ['Zona entry', 'Stop loss', 'TP 1', 'TP 2', 'R : R (TP1 / TP2)']) {
        expect(find.text(k), findsOneWidget, reason: k);
      }
      expect(find.textContaining('Analisa per '), findsOneWidget);
      expect(find.text(_kalimatBbca), findsOneWidget);

      await tester.tap(find.text('Salin permintaan analisa swing'));
      await tester.pumpAndSettle();
      expect(disalin(), _kalimatBbca);
      expect(find.textContaining('MENUNGGU · MANUAL'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('live: "Belum ada analisa" dan donat "-"', (tester) async {
      await _pasang(
        tester,
        live: true,
        isi: const SizedBox(width: 370, height: 580, child: PanelSwingRingkas()),
      );
      expect(find.text('Belum ada analisa'), findsOneWidget);
      expect(find.text('Hasil analisa selesai: -'), findsOneWidget);
      expect(find.text('Zona entry'), findsNothing);
    });

    testWidgets('IHSG: status kosong, tanpa tombol salin', (tester) async {
      await _pasang(
        tester,
        kode: '^JKSE',
        isi: const SizedBox(width: 370, height: 580, child: PanelSwingRingkas()),
      );
      expect(find.text('Analisa swing hanya untuk saham'), findsOneWidget);
      expect(find.text('Salin permintaan analisa swing'), findsNothing);
    });
  });

  group('kartu keputusan satu baris seperti desain', () {
    // Lebar x tinggi logis layar penuh 1920 pada zoom 100 sampai 150%.
    for (final ukuran in const [
      Size(1920, 1009),
      Size(1536, 807),
      Size(1422, 747),
      Size(1280, 672),
    ]) {
      testWidgets('${ukuran.width.toInt()}: sebaris, angka utuh', (
        tester,
      ) async {
        await _pasang(tester, ukuran: ukuran);
        for (final label in [
          'Zona entry bawah',
          'Zona entry atas',
          'Stop loss',
          'TP 1',
          'TP 2',
        ]) {
          await tester.enterText(_kolom(label), '12.500');
        }
        await tester.pumpAndSettle();
        final atas = [
          for (final k in ['Zona entry', 'Stop loss', 'TP 1', 'TP 2'])
            tester.getTopLeft(find.text(k)).dy,
        ];
        expect(atas.toSet(), hasLength(1), reason: '$atas');
        for (final e in find.byType(EditableText).evaluate()) {
          final isi = (e.widget as EditableText).controller.text;
          if (isi != '12.500') continue;
          final lukis = TextPainter(
            text: TextSpan(text: isi, style: (e.widget as EditableText).style),
            textDirection: TextDirection.ltr,
          )..layout();
          expect(lukis.width, lessThanOrEqualTo(e.size!.width));
        }
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('R : R di kotak tidak terpotong pada zoom 150%', (
      tester,
    ) async {
      await _pasang(tester, ukuran: const Size(1280, 672));
      final kotak = find.textContaining(RegExp(r'^1:\d+,\d$'));
      expect(kotak, findsNWidgets(2));
      for (final e in kotak.evaluate()) {
        final teks = e.widget as Text;
        final lukis = TextPainter(
          text: TextSpan(text: teks.data, style: teks.style),
          textDirection: TextDirection.ltr,
        )..layout();
        expect(lukis.width, lessThanOrEqualTo(e.size!.width));
      }
    });
  });

  group('tanpa overflow', () {
    for (final ukuran in [const Size(1440, 900), const Size(1280, 720), const Size(1100, 700)]) {
      testWidgets('Analisa swing ${ukuran.width.toInt()}x${ukuran.height.toInt()}',
          (tester) async {
        _clipboardTiruan(tester);
        await _pasang(tester, ukuran: ukuran);
        await tester.tap(find.text('Minta analisa'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      });
    }
  });
}
