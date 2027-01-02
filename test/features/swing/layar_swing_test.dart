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
import 'package:zystock/data/models/swing_status.dart';
import 'package:zystock/data/repositories/broker_repository_contoh.dart';
import 'package:zystock/data/repositories/ml_repository_contoh.dart';
import 'package:zystock/data/repositories/providers.dart';
import 'package:zystock/data/repositories/swing_repository.dart';
import 'package:zystock/data/repositories/watchlist_repository_contoh.dart';
import 'package:zystock/bersama/saham_terpilih.dart';
import 'package:zystock/features/swing/analisa_b/tampilan_analisa_naik.dart';
import 'package:zystock/features/swing/layar_swing.dart';
import 'package:zystock/features/swing/panel_donat_riwayat.dart';
import 'package:zystock/features/swing/panel_hasil_analisa.dart';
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

  @override
  Future<List<SwingStatus>> statusSemua() async => const [];
}

/// Satu analisa BBCA dengan `rule_version` tertentu.
class _SwingBerversi implements SwingRepository {
  const _SwingBerversi(this.ruleVersion);

  final String ruleVersion;

  @override
  Future<List<SwingAnalisa>> semua({int batas = 200}) async => [
    SwingAnalisa(
      id: 'v',
      ticker: 'BBCA',
      tanggal: DateTime.utc(2026, 11, 17),
      syaratBatal: 'Syarat batal uji',
      ruleVersion: ruleVersion,
    ),
  ];

  @override
  Future<List<SwingStatus>> statusSemua() async => const [];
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
  SwingRepository? swing,
}) async {
  tester.view.physicalSize = ukuran;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        appConfigProvider.overrideWithValue(live ? _live : _sample),
        hargaRepositoryProvider.overrideWithValue(const HargaTiruan()),
        mlRepositoryProvider.overrideWithValue(const MlRepositoryContoh()),
        watchlistRepositoryProvider.overrideWithValue(
          WatchlistRepositoryContoh(),
        ),
        brokerRepositoryProvider.overrideWithValue(
          const BrokerRepositoryContoh(keadaan: KeadaanBroker.kosong),
        ),
        if (live || swing != null)
          swingRepositoryProvider.overrideWithValue(
            swing ?? const _SwingKosong(),
          ),
        sahamTerpilihProvider.overrideWith(() => _Terpilih(kode)),
      ],
      child: MaterialApp(home: Scaffold(body: isi)),
    ),
  );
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
  addTearDown(
    () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      null,
    ),
  );
  return () => disalin;
}

Finder _kolom(String label) => find.descendant(
  of: find.byWidgetPredicate((w) => w is ZyTextField && w.label == label),
  matching: find.byType(TextField),
);

String _isiKolom(WidgetTester tester, String label) =>
    tester.widget<TextField>(_kolom(label)).controller!.text;

final _kalimatBbca = bangunKalimatPermintaan('BBCA', tanggalAkhirContoh);

/// Tombol "Analisa naik tinggi" di kartu tetap di atas kolom tengah (17 Des
/// 2026); menggantikan tombol "Salin permintaan" di header panel Analisa.
/// Salin permintaan tetap ada di dialog "Analisa dengan Claude" sebagai "cara
/// lama".
Finder _naikTinggi() => find.descendant(
  of: find.byType(KartuAnalisaNaik),
  matching: find.text('Analisa naik tinggi'),
);

/// Menyalin permintaan lewat jalur "cara lama" di dialog konfirmasi.
Future<void> _tekanSalin(WidgetTester tester) async {
  await tester.tap(
    find.descendant(
      of: find.byType(PanelAnalisa),
      matching: find.text('Analisa dengan Claude'),
    ),
  );
  await tester.pumpAndSettle();
  await tester.tap(find.text('Salin permintaan (cara lama)'));
  await tester.pumpAndSettle();
}

/// Panel tengah Analisa (DD77: kepalanya kode dan tanggal analisa).
Finder _judulAnalisa() => find.byType(PanelAnalisa);

void main() {
  testWidgets('DD14: judul panel Analisa swing 35', (tester) async {
    await _pasang(tester);
    final panel = tester.widgetList<ZyPanel>(find.byType(ZyPanel)).toList();
    expect(panel, isNotEmpty);
    for (final p in panel) {
      // DD77: panel tengah 47.
      expect(
        p.tinggiJudul,
        p.judul.startsWith('Analisa ·') ? 47 : 35,
        reason: p.judul,
      );
    }
  });

  group('Analisa swing (mode sample, BBCA)', () {
    testWidgets('DD74: tiga kolom 280 | tengah fleksibel | 340', (
      tester,
    ) async {
      await _pasang(tester);
      Size ukuran(String judul) => tester.getSize(
        find.ancestor(of: find.text(judul), matching: find.byType(ZyPanel)),
      );
      expect(ukuran('Pilih saham').width, 280);
      expect(ukuran('Hasil analisa selesai').width, 340);
      expect(ukuran('Riwayat').width, 340);
      // 1440 - 12 (padding) - 280 - 340 - 12 (jarak) = 796
      expect(tester.getSize(_judulAnalisa()).width, 796);
    });

    testWidgets('judul panel dan pemeriksaan data berisi data nyata', (
      tester,
    ) async {
      await _pasang(tester);
      expect(find.text('Pilih saham'), findsOneWidget);
      // Satu panel analisa; "Analisa naik tinggi" ada di kolom kiri (DD76).
      expect(_judulAnalisa(), findsOneWidget);
      expect(find.text('MINTA ANALISA'), findsNothing);
      expect(find.text('HASIL ANALISA'), findsNothing);
      expect(_naikTinggi(), findsOneWidget);
      expect(find.text('BBCA'), findsWidgets);
      expect(find.text('Hasil analisa selesai'), findsOneWidget);
      expect(find.text('Riwayat'), findsOneWidget);
      expect(find.text('Data yang dipakai'), findsOneWidget);
      for (final b in [
        'Harga harian (Yahoo)',
        'Skor ML model aktif',
        'Broker summary (Stockbit)',
        'Berita',
        'Fundamental',
        'Teknikal saham',
      ]) {
        expect(find.text(b), findsOneWidget, reason: b);
      }
      expect(find.textContaining('17 Nov · '), findsWidgets);
      expect(
        find.textContaining('belum ada data · dilewati'),
        findsOneWidget,
        reason: 'broker kosong dilewati',
      );
      // Berita menyala: barisnya berisi data, bukan lagi teks tetap
      // "dimatikan". Sejak AB4 Berita dan Teknikal saham masuk prompt, jadi
      // tanda "belum dipakai" tidak ada lagi.
      expect(find.textContaining('dimatikan · dilewati'), findsNothing);
      expect(find.textContaining('ditunda'), findsNothing);
      expect(find.text('tidak dipakai'), findsOneWidget);
      expect(find.textContaining('belum dipakai'), findsNothing);
      expect(find.textContaining('S/R '), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('kalimat memakai tanggal penutupan data, bukan jam komputer', (
      tester,
    ) async {
      await _pasang(tester);
      // Kalimat baru tampil (di kartu kecil) setelah tombol ditekan.
      expect(find.text(_kalimatBbca), findsNothing);
      final disalin = _clipboardTiruan(tester);
      await _tekanSalin(tester);
      expect(find.text(_kalimatBbca), findsOneWidget);
      expect(
        find.text(
          'Tempel kalimat ini ke Claude Code di folder proyek zyStock:',
        ),
        findsOneWidget,
      );
      expect(disalin(), _kalimatBbca);
      expect(_kalimatBbca, contains('per penutupan 17 Nov 2026'));
      expect(_kalimatBbca, contains('Simpan hasilnya ke $targetSimpanSwing.'));
    });

    testWidgets('hasil lengkap: keyakinan, level, R:R, chart, argumen, batal', (
      tester,
    ) async {
      await _pasang(tester);
      expect(find.text('Arah'), findsOneWidget);
      expect(find.textContaining('/5'), findsOneWidget);
      for (final k in [
        'Zona entry bawah',
        'Zona entry atas',
        'Stop loss',
        'TP 1',
        'TP 2',
      ]) {
        expect(_kolom(k), findsOneWidget, reason: k);
      }
      expect(find.text('R : R ke TP 1 / TP 2'), findsOneWidget);
      expect(find.text('Kenapa Claude memilih rencana ini'), findsOneWidget);
      for (final t in ['Teknikal', 'ML', 'Broker']) {
        expect(
          find.descendant(of: _judulAnalisa(), matching: find.text(t)),
          findsOneWidget,
          reason: t,
        );
      }
      expect(find.text('Batal bila'), findsOneWidget);
      expect(
        find.textContaining('Skenario, bukan saran investasi.'),
        findsOneWidget,
      );
      expect(find.textContaining('belum terkalibrasi'), findsOneWidget);
      expect(find.textContaining(RegExp(r'^Analisa \d')), findsOneWidget);
      expect(find.text('catatan'), findsNothing);
      expect(find.textContaining('CATATAN CLAUDE'), findsNothing);
      // Judul keputusan memakai arah (▲ UP TREND, ◆ SIDEWAYS, ▼ DOWN TREND).
      expect(
        find.textContaining(RegExp(r'^[▲◆▼] (UP TREND|SIDEWAYS|DOWN TREND)$')),
        findsOneWidget,
      );
      expect(find.textContaining('BIAS'), findsNothing);
      // Analisa terbaru BBCA berstatus TERLEWAT di data contoh: satu baris
      // status berisi rincian dan harga dengan angka nyata (2 hari bursa).
      expect(
        find.textContaining('Zona entry tidak pernah tersentuh.'),
        findsOneWidget,
      );
      expect(
        find.textContaining('sejak analisa (2 hari bursa).'),
        findsOneWidget,
      );
      expect(find.textContaining('Cek ulang level'), findsNothing);
      expect(find.textContaining('DISESUAIKAN'), findsNothing);
    });
  });

  for (final versi in ['swing-claude-cli-v2', 'swing-claude-api-v1']) {
    testWidgets('keterangan hasil $versi menyebut berita', (tester) async {
      await _pasang(tester, swing: _SwingBerversi(versi));
      expect(
        find.textContaining('berita hanya sebagai konteks'),
        findsOneWidget,
      );
      expect(find.textContaining('berita tidak dipakai'), findsNothing);
    });
  }

  group('tombol salin', () {
    testWidgets('menyalin kalimat yang benar dan menampilkan kartu MENUNGGU', (
      tester,
    ) async {
      final disalin = _clipboardTiruan(tester);
      await _pasang(tester);
      expect(find.textContaining('MENUNGGU · MANUAL'), findsNothing);

      await _tekanSalin(tester);

      expect(disalin(), _kalimatBbca);
      expect(find.textContaining('MENUNGGU · MANUAL'), findsOneWidget);
      expect(find.text('Tersalin ke clipboard ✓'), findsOneWidget);
      expect(
        find.text('Gagal menyalin. Blok teks di atas lalu Ctrl+C.'),
        findsNothing,
      );
    });

    testWidgets('gagal menyalin: pesan galat, kalimat tetap bisa diblok', (
      tester,
    ) async {
      _clipboardTiruan(tester, gagal: true);
      await _pasang(tester);
      await _tekanSalin(tester);
      expect(
        find.text('Gagal menyalin. Blok teks di atas lalu Ctrl+C.'),
        findsOneWidget,
      );
      expect(find.text('Tersalin ke clipboard ✓'), findsNothing);
      expect(find.byType(SelectableText), findsOneWidget);
    });

    testWidgets('permintaan disetel ulang ketika hasil analisa baru terbaca', (
      tester,
    ) async {
      _clipboardTiruan(tester);
      await _pasang(tester, kode: 'BBRI');
      expect(
        find.textContaining('Belum pernah ada analisa swing untuk BBRI'),
        findsOneWidget,
      );

      await _tekanSalin(tester);
      expect(find.textContaining('MENUNGGU · MANUAL'), findsOneWidget);

      await tester.tap(find.text('Simulasikan hasil masuk (mockup)'));
      await tester.pumpAndSettle();
      expect(find.textContaining('MENUNGGU · MANUAL'), findsNothing);
      expect(
        find.textContaining('Belum pernah ada analisa swing untuk BBRI'),
        findsNothing,
      );
      expect(find.text('Arah'), findsOneWidget);
    });
  });

  group('level bisa diubah (DISESUAIKAN)', () {
    testWidgets('muncul saat berbeda dari saran, hilang saat disetel ulang', (
      tester,
    ) async {
      await _pasang(tester);
      final slAsli = _isiKolom(tester, 'Stop loss');
      final rrAsli = find.textContaining(RegExp(r'^1:'));
      final teksRrAsli = tester.widget<Text>(rrAsli.first).data;

      await tester.enterText(_kolom('Stop loss'), '1');
      await tester.pumpAndSettle();
      expect(find.textContaining('DISESUAIKAN'), findsWidgets);
      expect(find.text('Setel ulang ke saran Claude'), findsOneWidget);
      final teksRrBaru = tester
          .widget<Text>(find.textContaining(RegExp(r'^1:')).first)
          .data;
      expect(teksRrBaru, isNot(teksRrAsli), reason: 'R:R ikut berubah');
      expect(teksRrBaru, '1:0,1');
      expect(
        find.textContaining(RegExp(r'^1:')),
        findsNWidgets(2),
        reason: 'dua kotak R : R (TP1 dan TP2)',
      );

      await tester.tap(find.text('Setel ulang ke saran Claude'));
      await tester.pumpAndSettle();
      expect(find.textContaining('DISESUAIKAN'), findsNothing);
      expect(find.text('Setel ulang ke saran Claude'), findsNothing);
      expect(_isiKolom(tester, 'Stop loss'), slAsli);
      expect(
        tester.widget<Text>(find.textContaining(RegExp(r'^1:')).first).data,
        teksRrAsli,
      );
    });

    testWidgets('mengetik kembali nilai saran juga menghapus DISESUAIKAN', (
      tester,
    ) async {
      await _pasang(tester);
      final slAsli = _isiKolom(tester, 'Stop loss');
      await tester.enterText(_kolom('Stop loss'), '1');
      await tester.pumpAndSettle();
      expect(find.textContaining('DISESUAIKAN'), findsWidgets);
      await tester.enterText(_kolom('Stop loss'), slAsli);
      await tester.pumpAndSettle();
      expect(find.textContaining('DISESUAIKAN'), findsNothing);
    });

    testWidgets('SL di atas entry: R:R menulis "SL harus di bawah entry"', (
      tester,
    ) async {
      await _pasang(tester);
      await tester.enterText(_kolom('Stop loss'), '99.999.999');
      await tester.pumpAndSettle();
      expect(find.text('SL harus di bawah entry'), findsOneWidget);
    });

    testWidgets('bukan angka: pesan "Angka saja" dan R:R tidak dihitung', (
      tester,
    ) async {
      await _pasang(tester);
      await tester.enterText(_kolom('TP 1'), 'abc');
      await tester.pumpAndSettle();
      expect(find.text('Angka saja, mis. 9.450 atau 9450,5'), findsOneWidget);
      expect(find.text('Isi semua angka dengan benar'), findsOneWidget);
    });

    testWidgets(
      'penyesuaian tetap di memori saat berpindah saham dan kembali',
      (tester) async {
        await _pasang(tester);
        await tester.enterText(_kolom('Stop loss'), '1');
        await tester.pumpAndSettle();
        // Memilih baris CUAN di daftar, lalu BBCA lagi.
        await tester.tap(find.text('CUAN').first);
        await tester.pumpAndSettle();
        expect(find.text('CUAN'), findsWidgets);
        expect(_judulAnalisa(), findsOneWidget);
        expect(find.textContaining('DISESUAIKAN'), findsNothing);
        await tester.tap(find.text('BBCA').first);
        await tester.pumpAndSettle();
        expect(_isiKolom(tester, 'Stop loss'), '1');
        expect(find.textContaining('DISESUAIKAN'), findsWidgets);
      },
    );
  });

  group('donat dan riwayat', () {
    testWidgets('hanya analisa selesai dihitung; berjalan disebut terpisah', (
      tester,
    ) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: SizedBox(
              width: 340,
              child: IsiDonat(
                ringkasan: RingkasanHasil(
                  tp1: 2,
                  tp2: 1,
                  cutLoss: 1,
                  berjalan: 3,
                ),
              ),
            ),
          ),
        ),
      );
      expect(find.text('4'), findsWidgets, reason: 'n di tengah donat');
      expect(find.text('selesai'), findsOneWidget);
      expect(find.textContaining('terlalu kecil'), findsNothing);
      expect(
        find.textContaining('di bawah 30 (ambang USULAN)'),
        findsOneWidget,
      );
      // Legenda memuat simbol dan teks, bukan hanya warna.
      for (final k in ['TP 1', 'TP 2', 'Sideways', 'Kena stop loss']) {
        expect(find.text(k), findsOneWidget, reason: k);
      }
      expect(find.text('50%'), findsOneWidget);
    });

    testWidgets('tanpa analisa: "-" dan status kosong, bukan angka 0', (
      tester,
    ) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: SizedBox(
              width: 340,
              child: IsiDonat(ringkasan: RingkasanHasil()),
            ),
          ),
        ),
      );
      expect(find.text('-'), findsWidgets);
      expect(find.text('Belum ada analisa swing'), findsOneWidget);
      expect(find.text('0'), findsNothing);
      expect(find.textContaining('0%'), findsNothing);
      expect(find.textContaining('PERHATIAN'), findsNothing);
    });

    testWidgets('hanya berjalan: donat "-", bukan angka 0', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: SizedBox(
              width: 340,
              child: IsiDonat(ringkasan: RingkasanHasil(berjalan: 2)),
            ),
          ),
        ),
      );
      expect(find.text('-'), findsWidgets);
      expect(find.text('0'), findsNothing);
    });

    testWidgets('riwayat memuat tanggal, kode, arah, status dari data contoh', (
      tester,
    ) async {
      await _pasang(tester);
      final riwayat = find.byType(PanelRiwayatSwing);
      Finder dalam(Finder f) => find.descendant(of: riwayat, matching: f);
      expect(dalam(find.textContaining(RegExp(r'^\d+ analisa$'))), findsOneWidget);
      expect(
        dalam(
          find.textContaining(RegExp(r'^(▲ up trend|◆ sideways|▼ down trend)$')),
        ),
        findsWidgets,
      );
      // Status memuat tag status sentuhan, bukan hasil analisa.
      expect(dalam(find.text('TERLEWAT')), findsWidgets);
      expect(find.textContaining(RegExp(r'^(berjalan|[✓✗] )')), findsNothing);
      expect(
        dalam(find.text('Skenario untuk belajar, bukan saran investasi.')),
        findsOneWidget,
      );
    });
  });

  group('daftar saham dan aturan buka', () {
    testWidgets('kolom cari menyaring daftar', (tester) async {
      await _pasang(tester);
      final daftar = find.ancestor(
        of: find.text('Pilih saham'),
        matching: find.byType(ZyPanel),
      );
      Finder kode(String k) =>
          find.descendant(of: daftar, matching: find.text(k));
      expect(kode('CUAN'), findsOneWidget);
      await tester.enterText(_kolom('Cari kode'), 'bb');
      await tester.pumpAndSettle();
      expect(kode('BBCA'), findsOneWidget);
      expect(kode('CUAN'), findsNothing);
    });

    testWidgets('Pilih menolak kode tanpa data dengan pesan panduan', (
      tester,
    ) async {
      await _pasang(tester);
      await tester.enterText(_kolom('Cari kode'), 'zzzz');
      await tester.tap(find.text('Pilih'));
      await tester.pumpAndSettle();
      expect(
        find.textContaining(
          'ZZZZ belum ada datanya di zyStock, jadi belum bisa '
          'dianalisa. Tambahkan dulu ke watchlist di tab Detail saham; data Yahoo '
          'akan diambil.',
        ),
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

    testWidgets(
      'Pilih menolak IHSG; kode bukan watchlist yang punya data boleh',
      (tester) async {
        await _pasang(tester);
        await tester.enterText(_kolom('Cari kode'), 'ihsg');
        await tester.tap(find.text('Pilih'));
        await tester.pumpAndSettle();
        expect(
          find.textContaining('Analisa swing hanya untuk saham.'),
          findsOneWidget,
        );

        await tester.enterText(_kolom('Cari kode'), 'tlkm');
        await tester.tap(find.text('Pilih'));
        await tester.pumpAndSettle();
        expect(find.text('TLKM'), findsWidgets);
        expect(
          find.textContaining('Belum pernah ada analisa swing untuk TLKM'),
          findsOneWidget,
        );
      },
    );

    testWidgets('saham tanpa data harga: tombol salin nonaktif dengan alasan', (
      tester,
    ) async {
      final disalin = _clipboardTiruan(tester);
      await _pasang(tester, kode: 'ZZZZ');
      expect(
        find.textContaining('ZZZZ belum ada datanya di zyStock'),
        findsWidgets,
      );
      expect(_naikTinggi(), findsOneWidget);
      expect(disalin(), isNull);
      expect(find.textContaining('MENUNGGU · MANUAL'), findsNothing);
    });

    testWidgets('IHSG terpilih: analisa hanya untuk saham', (tester) async {
      await _pasang(tester, kode: '^JKSE');
      expect(find.text('Analisa swing hanya untuk saham'), findsOneWidget);
      // Kartu tetap ada walau IHSG terpilih: fiturnya tidak terikat ke saham.
      expect(_naikTinggi(), findsOneWidget);
    });
  });

  group('mode live jujur', () {
    testWidgets('semua "belum ada": susunan 07c, tanpa simulasi', (
      tester,
    ) async {
      await _pasang(tester, live: true);
      expect(find.text('BELUM ADA ANALISA'), findsOneWidget);
      expect(
        find.textContaining('Belum pernah ada analisa swing untuk BBCA'),
        findsOneWidget,
      );
      // DD80: susunan 07c. Data diperiksa di tengah, kolom kanan berisi
      // permintaan dan langkahnya.
      expect(find.text('Pemeriksaan data'), findsOneWidget);
      expect(find.text('Yang terjadi saat tombol ditekan'), findsOneWidget);
      expect(find.text('Permintaan hari ini'), findsOneWidget);
      expect(find.textContaining('Simulasikan hasil masuk'), findsNothing);
      // Hanya tombol di kartu; panel analisa tidak punya judul keputusan.
      expect(
        find.descendant(
          of: find.byType(PanelAnalisa),
          matching: find.text('Keputusan Claude'),
        ),
        findsNothing,
      );
      expect(find.textContaining('Belum dianalisa ('), findsOneWidget);
      // Tombol salin tetap hidup: permintaan bisa dibawa ke Claude Code.
      final disalin = _clipboardTiruan(tester);
      await _tekanSalin(tester);
      expect(disalin(), _kalimatBbca);
    });
  });

  group('panel ringkas di Utama', () {
    testWidgets('sample BBCA: arah, tanggal, level, R:R, donat, tombol, Buka', (
      tester,
    ) async {
      final disalin = _clipboardTiruan(tester);
      await _pasang(
        tester,
        isi: const SizedBox(
          width: 370,
          height: 580,
          child: PanelSwingRingkas(),
        ),
      );
      expect(find.text('Analisa swing'), findsOneWidget);
      expect(find.text('MANUAL'), findsOneWidget);
      expect(find.text('Buka Analisa swing'), findsOneWidget);
      expect(find.text('Analisa dengan Claude'), findsOneWidget);
      for (final k in [
        'Zona entry',
        'Stop loss',
        'TP 1',
        'TP 2',
        'R : R (TP1 / TP2)',
      ]) {
        expect(find.text(k), findsOneWidget, reason: k);
      }
      expect(find.text('Keyakinan'), findsOneWidget);
      // Kalimat permintaan dibuka bila diminta.
      expect(find.text(_kalimatBbca), findsNothing);
      await tester.tap(find.text('Lihat kalimat permintaan'));
      await tester.pumpAndSettle();
      expect(find.text(_kalimatBbca), findsOneWidget);

      await tester.ensureVisible(find.text('Salin permintaan'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Salin permintaan'));
      await tester.pumpAndSettle();
      expect(disalin(), _kalimatBbca);
      expect(find.textContaining('MENUNGGU · MANUAL'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('live: "Belum ada analisa" dan donat "-"', (tester) async {
      await _pasang(
        tester,
        live: true,
        isi: const SizedBox(
          width: 370,
          height: 580,
          child: PanelSwingRingkas(),
        ),
      );
      expect(find.text('Belum ada analisa'), findsOneWidget);
      expect(find.text('Hasil analisa selesai: -'), findsOneWidget);
      expect(find.text('Zona entry'), findsNothing);
    });

    testWidgets('IHSG: status kosong, tanpa tombol salin', (tester) async {
      await _pasang(
        tester,
        kode: '^JKSE',
        isi: const SizedBox(
          width: 370,
          height: 580,
          child: PanelSwingRingkas(),
        ),
      );
      expect(find.text('Analisa swing hanya untuk saham'), findsOneWidget);
      expect(find.text('Salin permintaan'), findsNothing);
      expect(find.text('Analisa dengan Claude'), findsNothing);
    });
  });

  group('tanpa overflow', () {
    for (final ukuran in [
      const Size(1440, 900),
      const Size(1280, 720),
      const Size(1100, 700),
    ]) {
      testWidgets(
        'Analisa swing ${ukuran.width.toInt()}x${ukuran.height.toInt()}',
        (tester) async {
          _clipboardTiruan(tester);
          await _pasang(tester, ukuran: ukuran);
          await _tekanSalin(tester);
          expect(tester.takeException(), isNull);
        },
      );
    }
  });
}
