// Rangka bersama uji tampilan chat: penjalan tiruan, rakitan, dan pencari.
import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/bersama/jam.dart';
import 'package:zystock/bersama/saham_terpilih.dart';
import 'package:zystock/core/chat/letak_chat.dart';
import 'package:zystock/core/chat/pembaca_stream.dart';
import 'package:zystock/core/chat/penjalan_chat.dart';
import 'package:zystock/core/chat/penyusun_data_chat.dart';
import 'package:zystock/core/status/freshness_status.dart';
import 'package:zystock/data/analisa_b/deteksi_claude.dart';
import 'package:zystock/data/analisa_b/providers_penjalan_claude.dart';
import 'package:zystock/data/chat/providers_chat.dart';
import 'package:zystock/data/chat/riwayat_chat.dart';
import 'package:zystock/data/chat/riwayat_chat_memori.dart';
import 'package:zystock/data/chat/olah_gambar_chat.dart';
import 'package:zystock/data/chat/sumber_gambar_chat.dart';
import 'package:zystock/data/models/watchlist_item.dart';
import 'package:zystock/features/chat/chat_notifier.dart';
import 'package:zystock/features/chat/isi_panel_chat.dart';
import 'package:zystock/features/chat/konteks_chat.dart';
import 'package:zystock/features/chat/tambahan_chat.dart';
import 'package:zystock/features/chat/tampilan/keadaan_tampilan_chat.dart';
import 'package:zystock/features/chat/tampilan/lapisan_chat.dart';
import 'package:zystock/features/utama/data_utama.dart';
import 'package:zystock/ui/tema/zy_theme.dart';

/// Penjalan yang kejadiannya dikirim dari tes.
class PenjalanTiruan implements PenjalanChat {
  final List<PermintaanChat> permintaan = [];
  StreamController<KejadianChat>? aktif;

  @override
  Stream<KejadianChat> jalankan(PermintaanChat p, {TokenBatalClaude? batal}) {
    final keluar = aktif = StreamController<KejadianChat>();
    permintaan.add(p);
    unawaited(batal?.saatBatal.then((_) => keluar.close()));
    return keluar.stream;
  }

  @override
  Future<void> hentikanSemua() async => unawaited(aktif?.close());
}

/// Riwayat yang sebagian berkasnya tidak bisa dihapus.
class RiwayatTerkunci extends RiwayatChatMemori {
  @override
  Future<HasilHapus> hapus(String id) async =>
      const HasilHapus(tersisa: ['sesi abc']);
}

/// PNG 1 x 1 yang sah, supaya gambar bisa benar-benar digambar.
final pngUji = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGA'
  'WjR9awAAAABJRU5ErkJggg==',
);

/// Papan klip dan pilih berkas yang isinya diatur tes.
class SumberGambarTiruan implements SumberGambarChat {
  Uint8List? diPapanKlip;
  List<String> berkasDiPapanKlip = const [];
  String? pilihan;
  final Map<String, Uint8List> isi = {};

  @override
  Future<Uint8List?> gambarPapanKlip() async => diPapanKlip;

  @override
  Future<List<String>> berkasPapanKlip() async => berkasDiPapanKlip;

  @override
  Future<String?> pilihBerkas() async => pilihan;

  @override
  Future<Uint8List> baca(String path) async => isi[path]!;
}

class RakitanChat {
  RakitanChat({
    this.letak = const LetakChat(),
    this.claudeAda = true,
    RiwayatChatMemori? riwayat,
  }) : riwayat = riwayat ?? RiwayatChatMemori();

  final LetakChat letak;
  final bool claudeAda;
  final penjalan = PenjalanTiruan();
  final sumberGambar = SumberGambarTiruan();

  /// Hasil pengolah tiruan; null berarti gambar diterima apa adanya.
  String? tolakGambar;

  /// Data tambahan (CH8c) yang dikembalikan penyusun tiruan.
  List<TambahanChat> tambahan = const [];

  /// Saham watchlist untuk pilihan di chat umum.
  List<String> watchlist = const [];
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
        sumberGambarChatProvider.overrideWithValue(sumberGambar),
        pengolahGambarChatProvider.overrideWithValue((byte) async {
          final tolak = tolakGambar;
          return tolak == null ? GambarSiap(byte) : GambarDitolak(tolak);
        }),
        isiPanelChatProvider.overrideWithValue((p) async => null),
        penyusunTambahanChatProvider.overrideWithValue(
          (t, k) async => tambahan,
        ),
        riwayatChatProvider.overrideWithValue(riwayat),
        watchlistProvider.overrideWith(
          (ref) async => [
            for (var i = 0; i < watchlist.length; i++)
              WatchlistItem(id: '$i', ticker: watchlist[i], isActive: true),
          ],
        ),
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
          theme: buatTemaZy(),
          debugShowCheckedModeBanner: false,
          home: MediaQuery(
            data: MediaQueryData(size: ukuran, disableAnimations: tanpaGerak),
            child: const Scaffold(body: LapisanChat()),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  /// Menekan tombol mengambang saja: chat umum (CH8).
  Future<void> ketukTombol(WidgetTester tester) async {
    await tester.tap(tombolChat);
    await tester.pumpAndSettle();
  }

  /// Membuka chat saham terpilih, seperti lewat tombol "Tanya".
  Future<void> buka(WidgetTester tester) async {
    await ketukTombol(tester);
    wadah
        .read(tampilanChatProvider.notifier)
        .bahas(wadah.read(sahamTerpilihProvider));
    await tester.pumpAndSettle();
  }

  Future<void> tulis(WidgetTester tester, String teks) async {
    await tester.enterText(isianChat, teks);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
  }

  Future<void> kirim(WidgetTester tester, KejadianChat k) async {
    final aliran = penjalan.aktif!;
    aliran.add(k);
    if (k is ChatSelesai || k is ChatGagal) unawaited(aliran.close());
    await tester.pumpAndSettle();
  }

  Future<void> jawab(WidgetTester tester, String teks) =>
      kirim(tester, ChatSelesai(teks, idSesi: penjalan.permintaan.last.idSesi));
}

final wadahChat = find.byKey(const Key('wadah-chat'));
final tombolChat = find.byKey(const Key('tombol-chat'));
final isianChat = find.byKey(const Key('isian-chat'));
final gulirChat = find.byKey(const Key('gulir-pesan-chat'));

Finder aksiChat(String label) => find.byTooltip(label);

String? get fokusChat => FocusManager.instance.primaryFocus?.debugLabel;

/// Teks di mana pun, termasuk yang dirangkai dari beberapa potongan.
Finder memuat(String teks) => find.textContaining(teks, findRichText: true);
