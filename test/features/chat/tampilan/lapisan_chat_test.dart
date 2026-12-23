import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/bersama/jam.dart';
import 'package:zystock/bersama/saham_terpilih.dart';
import 'package:zystock/core/chat/letak_chat.dart';
import 'package:zystock/core/chat/model_chat.dart';
import 'package:zystock/core/chat/pembaca_stream.dart';
import 'package:zystock/core/chat/penjalan_chat.dart';
import 'package:zystock/core/chat/penyusun_data_chat.dart';
import 'package:zystock/core/status/freshness_status.dart';
import 'package:zystock/core/swing/analisa_b/penyebab_gagal.dart';
import 'package:zystock/data/analisa_b/deteksi_claude.dart';
import 'package:zystock/data/analisa_b/providers_penjalan_claude.dart';
import 'package:zystock/data/chat/providers_chat.dart';
import 'package:zystock/data/chat/riwayat_chat.dart';
import 'package:zystock/data/chat/riwayat_chat_memori.dart';
import 'package:zystock/features/chat/chat_notifier.dart';
import 'package:zystock/features/chat/konteks_chat.dart';
import 'package:zystock/features/chat/tampilan/keadaan_tampilan_chat.dart';
import 'package:zystock/features/chat/tampilan/lapisan_chat.dart';
import 'package:zystock/features/shell/rute.dart';
import 'package:zystock/features/swing/analisa_b/dialog_path_claude.dart';

/// Penjalan yang kejadiannya dikirim dari tes.
class _Penjalan implements PenjalanChat {
  final List<PermintaanChat> permintaan = [];
  StreamController<KejadianChat>? _aktif;

  @override
  Stream<KejadianChat> jalankan(PermintaanChat p, {TokenBatalClaude? batal}) {
    final keluar = _aktif = StreamController<KejadianChat>();
    permintaan.add(p);
    unawaited(batal?.saatBatal.then((_) => keluar.close()));
    return keluar.stream;
  }

  @override
  Future<void> hentikanSemua() async => unawaited(_aktif?.close());
}

/// Riwayat yang sebagian berkasnya tidak bisa dihapus.
class _RiwayatTerkunci extends RiwayatChatMemori {
  @override
  Future<HasilHapus> hapus(String id) async =>
      const HasilHapus(tersisa: ['sesi abc']);
}

class _Rakitan {
  _Rakitan({
    this.letak = const LetakChat(),
    this.claudeAda = true,
    RiwayatChatMemori? riwayat,
  }) : riwayat = riwayat ?? RiwayatChatMemori();

  final LetakChat letak;
  final bool claudeAda;
  final penjalan = _Penjalan();
  final RiwayatChatMemori riwayat;
  final List<LetakChat> tersimpan = [];
  var status = FreshnessStatus.segar;
  var basi = false;
  late ProviderContainer wadah;

  KonteksChat susun(String kode) => KonteksChat(
    kode: kode,
    basi: basi,
    data: DataChatTersusun(
      awal: 'data $kode',
      akhir: 'tabel',
      tanggalAcuan: '2026-11-17',
      tutup: 8000,
    ),
    sumber: [
      SumberDataChat('Harga', basi ? FreshnessStatus.basi : status),
      const SumberDataChat(
        'Berita',
        FreshnessStatus.dimatikan,
        keterangan: 'tidak ikut ke chat',
      ),
    ],
  );

  Future<void> pasang(
    WidgetTester tester, {
    String lokasi = rutDetail,
    String kode = 'BBCA',
    Size ukuran = const Size(1440, 900),
    bool tanpaGerak = false,
  }) async {
    tester.view.physicalSize = ukuran;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    var nomor = 0;
    wadah = ProviderContainer(
      overrides: [
        penjalanChatProvider.overrideWithValue(penjalan),
        riwayatChatProvider.overrideWithValue(riwayat),
        teksSistemChatProvider.overrideWith((ref) async => 'sistem'),
        penyusunKonteksChatProvider.overrideWithValue((k) async => susun(k)),
        peringatanEnvTerlarangProvider.overrideWithValue(false),
        infoClaudeProvider.overrideWith(
          (ref) async => claudeAda
              ? const InfoClaude(path: r'C:\claude.exe', versi: '2.1.0')
              : InfoClaude.tidakAda,
        ),
        sumberJamProvider.overrideWithValue(() => DateTime(2026, 11, 17, 20)),
        uuidChatProvider.overrideWithValue(
          () => '00000000-0000-4000-8000-${'${++nomor}'.padLeft(12, '0')}',
        ),
        letakChatAwalProvider.overrideWithValue(letak),
        simpanLetakChatProvider.overrideWithValue(tersimpan.add),
      ],
    );
    addTearDown(wadah.dispose);
    wadah.read(sahamTerpilihProvider.notifier).pilih(kode);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: wadah,
        child: MaterialApp(
          home: MediaQuery(
            data: MediaQueryData(size: ukuran, disableAnimations: tanpaGerak),
            child: Scaffold(body: LapisanChat(lokasi: lokasi)),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> buka(WidgetTester tester) async {
    await tester.tap(_tombol);
    await tester.pumpAndSettle();
  }

  Future<void> tulis(WidgetTester tester, String teks) async {
    await tester.enterText(_isian, teks);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
  }

  Future<void> kirim(WidgetTester tester, KejadianChat k) async {
    final aliran = penjalan._aktif!;
    aliran.add(k);
    if (k is ChatSelesai || k is ChatGagal) unawaited(aliran.close());
    await tester.pumpAndSettle();
  }

  Future<void> jawab(WidgetTester tester, String teks) =>
      kirim(tester, ChatSelesai(teks, idSesi: penjalan.permintaan.last.idSesi));
}

final _wadahChat = find.byKey(const Key('wadah-chat'));
final _tombol = find.byKey(const Key('tombol-chat'));
final _isian = find.byKey(const Key('isian-chat'));
final _gulir = find.byKey(const Key('gulir-pesan-chat'));

Finder _aksi(String label) => find.byTooltip(label);

String? get _fokus => FocusManager.instance.primaryFocus?.debugLabel;

/// Teks di mana pun, termasuk yang dirangkai dari beberapa potongan.
Finder _memuat(String teks) => find.textContaining(teks, findRichText: true);

void main() {
  testWidgets('CH17: tombol 56 px, 16 dari kanan dan dari bar status', (
    tester,
  ) async {
    final r = _Rakitan();
    await r.pasang(tester);
    final kotak = tester.getRect(_wadahChat);
    expect(kotak.size, const Size(56, 56));
    expect(kotak.right, 1440 - 16);
    expect(kotak.bottom, 900 - 26 - 16);
    expect(_isian, findsNothing);
  });

  testWidgets('klik membuka kotak 380 x 560 dengan sudut yang sama, lewat '
      'animasi', (tester) async {
    final r = _Rakitan();
    await r.pasang(tester);
    await tester.tap(_tombol);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    final tengah = tester.getRect(_wadahChat);
    expect(tengah.width, inExclusiveRange(56, 380));
    expect(tengah.right, 1440 - 16);
    expect(tengah.bottom, 900 - 26 - 16);
    // Isinya sudah disusun pada ukuran akhir, hanya dipotong.
    expect(tester.getSize(find.byKey(const Key('isi-chat'))).width, 376);
    await tester.pumpAndSettle();
    expect(tester.getSize(_wadahChat), const Size(380, 560));
    expect(find.text('Tanya Claude'), findsOneWidget);
    expect(find.text('BBCA'), findsOneWidget);
    expect(find.text('Mau tanya apa soal BBCA?'), findsOneWidget);
    expect(_fokus, 'isian chat');
  });

  testWidgets('gerak dikurangi: kotak langsung tampil', (tester) async {
    final r = _Rakitan();
    await r.pasang(tester, tanpaGerak: true);
    await tester.tap(_tombol);
    await tester.pump();
    expect(tester.getSize(_wadahChat), const Size(380, 560));
  });

  testWidgets('di tab IHSG chat membahas IHSG; di halaman lain mengikuti '
      'saham terpilih', (tester) async {
    final r = _Rakitan();
    await r.pasang(tester, lokasi: rutIhsg);
    await r.buka(tester);
    expect(find.text('Mau tanya apa soal IHSG?'), findsOneWidget);
    expect(find.text('Data IHSG'), findsOneWidget);
  });

  testWidgets('Esc menutup dan fokus kembali ke tombol', (tester) async {
    final r = _Rakitan();
    await r.pasang(tester);
    await r.buka(tester);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(tester.getSize(_wadahChat), const Size(56, 56));
    expect(_isian, findsNothing);
    expect(_fokus, 'tombol chat');
  });

  testWidgets('Esc tetap menutup sesudah mengklik di dalam kotak', (
    tester,
  ) async {
    final r = _Rakitan();
    await r.pasang(tester);
    await r.buka(tester);
    await tester.tap(
      find.text('Mau tanya apa soal BBCA?'),
      kind: PointerDeviceKind.mouse,
    );
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(_isian, findsNothing);
  }, variant: TargetPlatformVariant.only(TargetPlatform.windows));

  testWidgets('Esc menutup juga saat kolom tulis mati', (tester) async {
    final r = _Rakitan(claudeAda: false);
    await r.pasang(tester);
    await r.buka(tester);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(_isian, findsNothing);
  });

  testWidgets('Enter mengirim; Shift+Enter tidak', (tester) async {
    final r = _Rakitan();
    await r.pasang(tester);
    await r.buka(tester);
    await tester.enterText(_isian, 'halo');
    await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
    await tester.pumpAndSettle();
    expect(r.penjalan.permintaan, isEmpty);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(r.penjalan.permintaan.single.teks, endsWith('halo'));
    expect(tester.widget<TextField>(_isian).controller!.text, isEmpty);
  });

  testWidgets('saran pertanyaan langsung terkirim', (tester) async {
    final r = _Rakitan();
    await r.pasang(tester);
    await r.buka(tester);
    await tester.tap(find.text('Ringkas kondisi teknikal BBCA'));
    await tester.pumpAndSettle();
    expect(
      r.penjalan.permintaan.single.teks,
      endsWith('Ringkas kondisi teknikal BBCA'),
    );
  });

  testWidgets('menjawab: menunggu, teks bertahap, tombol hentikan, lalu label '
      'data', (tester) async {
    final r = _Rakitan();
    await r.pasang(tester);
    await r.buka(tester);
    await r.tulis(tester, 'harga?');
    expect(find.textContaining('Membaca data BBCA'), findsOneWidget);
    expect(_aksi('Hentikan jawaban'), findsOneWidget);
    expect(_aksi('Kirim (Enter)'), findsNothing);
    await r.kirim(tester, const ChatPotongan('Harga **naik'));
    expect(_memuat('Harga naik'), findsOneWidget);
    expect(_memuat('*'), findsNothing);
    expect(find.textContaining('Menulis jawaban'), findsOneWidget);
    await r.jawab(tester, 'Harga **naik** sekarang.');
    expect(_memuat('Harga naik sekarang.'), findsOneWidget);
    expect(
      find.text('Data penutupan 17 Nov 2026 · angka ada di data'),
      findsOneWidget,
    );
    expect(_aksi('Hentikan jawaban'), findsNothing);
    expect(_aksi('Salin jawaban'), findsOneWidget);
  });

  testWidgets('hentikan: potongan disimpan dan diberi tanda', (tester) async {
    final r = _Rakitan();
    await r.pasang(tester);
    await r.buka(tester);
    await r.tulis(tester, 'harga?');
    await r.kirim(tester, const ChatPotongan('Baru separuh'));
    await tester.tap(_aksi('Hentikan jawaban'));
    await tester.pumpAndSettle();
    expect(_memuat('Baru separuh'), findsOneWidget);
    expect(
      find.text('Dihentikan. Jawaban di atas belum lengkap.'),
      findsOneWidget,
    );
  });

  testWidgets('CH9: angka yang tidak ada di data diberi "?" dan peringatan', (
    tester,
  ) async {
    final r = _Rakitan();
    await r.pasang(tester);
    await r.buka(tester);
    await r.tulis(tester, 'gimana?');
    await r.jawab(tester, 'Area berikutnya sekitar 7.650.');
    expect(_memuat('7.650 ?'), findsOneWidget);
    expect(
      find.text(
        'Cek dulu: 7.650 tidak ada di data app. Bisa jadi hasil hitungan '
        'Claude.',
      ),
      findsOneWidget,
    );
    expect(find.textContaining('angka ada di data'), findsNothing);
  });

  testWidgets('tutup saat menjawab: jawaban jalan terus, lencana "menjawab…" '
      'lalu "1 jawaban"', (tester) async {
    final r = _Rakitan();
    await r.pasang(tester);
    await r.buka(tester);
    await r.tulis(tester, 'harga?');
    await tester.tap(_aksi('Tutup (Esc)'));
    await tester.pumpAndSettle();
    expect(find.text('menjawab…'), findsOneWidget);
    await r.jawab(tester, 'Selesai.');
    expect(find.text('menjawab…'), findsNothing);
    expect(find.text('1 jawaban'), findsOneWidget);
    await r.buka(tester);
    expect(find.text('1 jawaban'), findsNothing);
    expect(_memuat('Selesai.'), findsOneWidget);
  });

  testWidgets('CH4: di chat saham lain kirim nonaktif dengan keterangan', (
    tester,
  ) async {
    final r = _Rakitan();
    await r.pasang(tester);
    await r.buka(tester);
    await r.tulis(tester, 'harga?');
    r.wadah.read(sahamTerpilihProvider.notifier).pilih('BBRI');
    await tester.pumpAndSettle();
    expect(find.text('Mau tanya apa soal BBRI?'), findsOneWidget);
    expect(find.text('Masih menjawab chat BBCA'), findsOneWidget);
    await r.tulis(tester, 'kalau ini?');
    expect(r.penjalan.permintaan, hasLength(1));
    expect(tester.widget<TextField>(_isian).controller!.text, 'kalau ini?');
    // Draf tiap saham terpisah.
    r.wadah.read(sahamTerpilihProvider.notifier).pilih('BBCA');
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(_isian).controller!.text, isEmpty);
    expect(_memuat('harga?'), findsOneWidget);
  });

  testWidgets('draf tidak hilang saat kotak ditutup', (tester) async {
    final r = _Rakitan();
    await r.pasang(tester);
    await r.buka(tester);
    await tester.enterText(_isian, 'belum dikirim');
    await tester.tap(_aksi('Tutup (Esc)'));
    await tester.pumpAndSettle();
    await r.buka(tester);
    expect(tester.widget<TextField>(_isian).controller!.text, 'belum dikirim');
  });

  testWidgets('gagal: tag penyebab dan "Kirim ulang"', (tester) async {
    final r = _Rakitan();
    await r.pasang(tester);
    await r.buka(tester);
    await r.tulis(tester, 'harga?');
    await r.kirim(
      tester,
      const ChatGagal(rincian: 'mentah', penyebab: PenyebabGagal.langganan),
    );
    expect(find.text('BATAS LANGGANAN PENUH'), findsOneWidget);
    expect(
      find.text(rincianGagalChat(PenyebabGagal.langganan)),
      findsOneWidget,
    );
    await tester.tap(find.text('Kirim ulang'));
    await tester.pumpAndSettle();
    expect(r.penjalan.permintaan, hasLength(2));
    expect(find.text('BATAS LANGGANAN PENUH'), findsNothing);
  });

  testWidgets('dimatikan: claude.exe tidak ada, kolom mati, "Buka pengaturan" '
      'membuka dialog', (tester) async {
    final r = _Rakitan(claudeAda: false);
    await r.pasang(tester);
    expect(
      _aksi('Chat Claude dimatikan, buka untuk melihat sebabnya'),
      findsOneWidget,
    );
    await r.buka(tester);
    expect(find.text('CLAUDE CODE TIDAK DITEMUKAN'), findsOneWidget);
    expect(tester.widget<TextField>(_isian).enabled, isFalse);
    expect(
      find.text('Chat dimatikan sampai Claude Code ditemukan'),
      findsOneWidget,
    );
    await tester.tap(find.text('Buka pengaturan'));
    await tester.pumpAndSettle();
    expect(find.byType(DialogPathClaude), findsOneWidget);
  });

  testWidgets('baris data: status, lalu buka tutup daftar sumbernya', (
    tester,
  ) async {
    final r = _Rakitan();
    await r.pasang(tester);
    await r.buka(tester);
    expect(find.text('Data BBCA'), findsOneWidget);
    expect(find.text('● SEGAR'), findsOneWidget);
    expect(find.text('penutupan 17 Nov 2026'), findsOneWidget);
    expect(find.text('Berita'), findsNothing);
    await tester.tap(find.text('Data BBCA'));
    await tester.pumpAndSettle();
    expect(find.text('Berita'), findsOneWidget);
    expect(find.text('○ DIMATIKAN'), findsOneWidget);
    expect(find.text('tidak ikut ke chat'), findsOneWidget);
    await tester.tap(find.text('Data BBCA'));
    await tester.pumpAndSettle();
    expect(find.text('Berita'), findsNothing);
  });

  testWidgets('CH8: data basi disebut BASI di baris atas chat', (tester) async {
    final r = _Rakitan()..basi = true;
    await r.pasang(tester);
    await r.buka(tester);
    expect(find.text('◔ BASI'), findsOneWidget);
    expect(find.text('bar terakhir 17 Nov 2026'), findsOneWidget);
  });

  testWidgets('riwayat: daftar, ukuran "-", buka chat lama', (tester) async {
    final r = _Rakitan();
    await r.pasang(tester);
    await r.buka(tester);
    await r.tulis(tester, 'pertanyaan lama');
    await r.jawab(tester, 'jawaban lama');
    await tester.tap(_aksi('Chat baru'));
    await tester.pumpAndSettle();
    expect(_memuat('jawaban lama'), findsNothing);
    await tester.tap(_aksi('Riwayat chat'));
    await tester.pumpAndSettle();
    expect(find.text('Riwayat chat'), findsOneWidget);
    expect(find.text('1 chat · -'), findsOneWidget);
    expect(find.text('17 Nov 20.00 · 2 pesan'), findsOneWidget);
    expect(
      find.text('Hanya chat tentang BBCA. Riwayatnya disimpan di laptop ini.'),
      findsOneWidget,
    );
    await tester.tap(find.text('pertanyaan lama'));
    await tester.pumpAndSettle();
    expect(_memuat('jawaban lama'), findsOneWidget);
    expect(find.text('Tanya Claude'), findsOneWidget);
  });

  testWidgets('CH14: hapus selalu lewat konfirmasi', (tester) async {
    final r = _Rakitan();
    await r.pasang(tester);
    await r.buka(tester);
    await r.tulis(tester, 'satu');
    await r.jawab(tester, 'ok');
    await tester.tap(_aksi('Riwayat chat'));
    await tester.pumpAndSettle();
    await tester.tap(_aksi('Hapus chat ini'));
    await tester.pumpAndSettle();
    expect(find.text('Hapus "satu"?'), findsOneWidget);
    await tester.tap(find.text('Batal'));
    await tester.pumpAndSettle();
    expect(await r.riwayat.daftar('BBCA'), hasLength(1));
    await tester.tap(find.text('Hapus semua'));
    await tester.pumpAndSettle();
    expect(find.text('Hapus semua chat BBCA?'), findsOneWidget);
    await tester.tap(find.text('Hapus'));
    await tester.pumpAndSettle();
    expect(await r.riwayat.daftar('BBCA'), isEmpty);
    expect(find.text('Belum ada chat tentang BBCA.'), findsOneWidget);
    expect(find.text('Hapus semua'), findsNothing);
  });

  testWidgets('CH14: hapus yang gagal sebagian menyebut apa yang tersisa', (
    tester,
  ) async {
    final r = _Rakitan(riwayat: _RiwayatTerkunci());
    await r.pasang(tester);
    await r.buka(tester);
    await r.tulis(tester, 'satu');
    await r.jawab(tester, 'ok');
    await tester.tap(_aksi('Riwayat chat'));
    await tester.pumpAndSettle();
    await tester.tap(_aksi('Hapus chat ini'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hapus'));
    await tester.pumpAndSettle();
    expect(
      find.text('Sebagian belum terhapus: sesi abc. Coba hapus lagi.'),
      findsOneWidget,
    );
  });

  testWidgets('perbesar 640 x 720, disimpan, dan bisa dikecilkan', (
    tester,
  ) async {
    final r = _Rakitan();
    await r.pasang(tester);
    await r.buka(tester);
    await tester.tap(_aksi('Perbesar'));
    await tester.pumpAndSettle();
    expect(tester.getSize(_wadahChat), const Size(640, 720));
    expect(r.tersimpan.single.besar, isTrue);
    await tester.tap(_aksi('Kecilkan'));
    await tester.pumpAndSettle();
    expect(tester.getSize(_wadahChat), const Size(380, 560));
  });

  testWidgets('jendela kecil: kotak tidak keluar layar', (tester) async {
    final r = _Rakitan(letak: const LetakChat(besar: true));
    await r.pasang(tester, ukuran: const Size(520, 480));
    await r.buka(tester);
    final k = tester.getRect(_wadahChat);
    expect(k.left, greaterThanOrEqualTo(16));
    expect(k.top, greaterThanOrEqualTo(16));
    expect(k.right, lessThanOrEqualTo(520 - 16));
    expect(k.bottom, lessThanOrEqualTo(480 - 26 - 16));
    expect(tester.takeException(), isNull);
  });

  testWidgets('geser kurang dari 5 px tetap dianggap klik', (tester) async {
    final r = _Rakitan();
    await r.pasang(tester);
    final g = await tester.startGesture(
      tester.getCenter(_tombol),
      kind: PointerDeviceKind.mouse,
    );
    await g.moveBy(const Offset(-3, 0));
    await g.up();
    await tester.pumpAndSettle();
    expect(_isian, findsOneWidget);
    expect(r.tersimpan, isEmpty);
  });

  testWidgets('geser: menempel ke sisi terdekat, posisinya disimpan, kotak '
      'membuka di sisi itu', (tester) async {
    final r = _Rakitan();
    await r.pasang(tester);
    final g = await tester.startGesture(
      tester.getCenter(_tombol),
      kind: PointerDeviceKind.mouse,
    );
    await g.moveBy(const Offset(-900, -200));
    await tester.pump();
    expect(tester.getRect(_wadahChat).left, 1440 - 16 - 56 - 900);
    await g.up();
    await tester.pumpAndSettle();
    expect(_isian, findsNothing, reason: 'geser bukan klik');
    final k = tester.getRect(_wadahChat);
    expect(k.left, 16);
    expect(k.bottom, 900 - 26 - 16 - 200);
    expect(r.tersimpan.single, const LetakChat(kiri: true, naik: 200));
    await r.buka(tester);
    expect(tester.getRect(_wadahChat).left, 16);
  });

  testWidgets('tombol bisa dibuka dengan keyboard', (tester) async {
    final r = _Rakitan();
    await r.pasang(tester);
    await r.buka(tester);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(_isian, findsOneWidget);
  });

  testWidgets('daftar pesan mengikuti teks baru hanya bila di bagian bawah', (
    tester,
  ) async {
    final r = _Rakitan();
    await r.pasang(tester);
    await r.buka(tester);
    await r.tulis(tester, 'panjang?');
    ScrollPosition posisi() =>
        tester.widget<SingleChildScrollView>(_gulir).controller!.position;
    final panjang = List.filled(60, 'baris panjang').join('\n\n');
    await r.kirim(tester, ChatPotongan(panjang));
    expect(posisi().maxScrollExtent, greaterThan(0));
    expect(posisi().pixels, posisi().maxScrollExtent);
    posisi().jumpTo(0);
    await tester.pump();
    await r.kirim(tester, const ChatPotongan('\n\nlagi'));
    expect(posisi().pixels, 0);
    posisi().jumpTo(posisi().maxScrollExtent);
    await tester.pump();
    await r.kirim(tester, const ChatPotongan('\n\nterus'));
    expect(posisi().pixels, posisi().maxScrollExtent);
  });

  testWidgets('area pesan menyempit: tetap di bagian bawah', (tester) async {
    final r = _Rakitan();
    await r.pasang(tester);
    await r.buka(tester);
    await r.tulis(tester, 'panjang?');
    await r.jawab(tester, List.filled(60, 'baris panjang').join('\n\n'));
    ScrollPosition posisi() =>
        tester.widget<SingleChildScrollView>(_gulir).controller!.position;
    expect(posisi().pixels, posisi().maxScrollExtent);
    await tester.tap(find.text('Data BBCA'));
    await tester.pumpAndSettle();
    expect(posisi().pixels, posisi().maxScrollExtent);
  });
}
