import 'package:flutter/services.dart' show rootBundle;
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'bootstrap.dart';
import 'core/pemindai/saham_bergerak.dart' show batasGerakBawaan;
import 'data/analisa_b/deteksi_claude.dart';
import 'data/analisa_b/pengaturan_claude.dart';
import 'data/chat/letak_chat_tersimpan.dart';
import 'data/chat/model_chat_tersimpan.dart';
import 'data/repositories/providers.dart';
import 'data/repositories/providers_chat_hp.dart';
import 'data/repositories/providers_laptop.dart';
import 'core/buy_sell/saham_terkuat.dart';
import 'data/watchlist/daftar_tersimpan.dart';
import 'features/ihsg/data_bergerak.dart';
import 'features/detail/buy_sell/data_buy_sell.dart';
import 'features/watchlist/data_universe.dart';
import 'features/chat/pilihan_model.dart';
import 'features/chat/tampilan/keadaan_tampilan_chat.dart';
import 'ui/tema/zy_zoom.dart';

/// Titik masuk desktop. Bagian yang sama dengan HP ada di `bootstrap.dart`;
/// zoom dan Claude Code (analisa versi B) hanya urusan desktop.
Future<void> main() => jalankanZyStock(
  // Bilah judul sendiri hanya di desktop (window_manager 0.6.0).
  app: const ZyStockApp(bingkaiJendela: true),
  overridePlatform: () async {
    // Hanya pilihan zoom, path claude.exe, letak tombol chat, dan model chat
    // (bukan rahasia). Gagal dibaca: pakai bawaan.
    const kunciZoom = 'zoom_tampilan';
    SharedPreferences? preferensi;
    try {
      preferensi = await SharedPreferences.getInstance();
    } catch (_) {
      preferensi = null;
    }
    return [
      // Harga siang contoh, hanya dibaca di mode sample.
      muatContohSiangProvider.overrideWithValue(rootBundle.loadString),
      zoomAwalProvider.overrideWithValue(
        preferensi?.getDouble(kunciZoom) ?? zoomBawaan,
      ),
      simpanZoomProvider.overrideWithValue(
        (z) => preferensi?.setDouble(kunciZoom, z),
      ),
      // CH17: posisi dan ukuran terakhir tombol chat.
      letakChatAwalProvider.overrideWithValue(bacaLetakChat(preferensi)),
      simpanLetakChatProvider.overrideWithValue(
        (l) => simpanLetakChat(preferensi, l),
      ),
      // WL6: daftar saham yang terakhir dibuka di Detail.
      filterUniverseAwalProvider.overrideWithValue(bacaDaftarSaham(preferensi)),
      simpanFilterUniverseProvider.overrideWithValue(
        (f) => simpanDaftarSaham(preferensi, f),
      ),
      // LS9: batas terakhir Saham bergerak.
      batasGerakAwalProvider.overrideWithValue(
        preferensi?.getInt('batas_gerak') ?? batasGerakBawaan,
      ),
      simpanBatasGerakProvider.overrideWithValue(
        (b) => preferensi?.setInt('batas_gerak', b),
      ),
      // IN1: pilihan tanda BUY SELL.
      pilihanTandaAwalProvider.overrideWithValue(
        PilihanTanda.values.asNameMap()[preferensi?.getString('tanda_bs')] ??
            PilihanTanda.titikBalik,
      ),
      simpanPilihanTandaProvider.overrideWithValue(
        (p) => preferensi?.setString('tanda_bs', p.name),
      ),
      // ST9: label Saham terkuat yang dinyalakan.
      labelAwalProvider.overrideWithValue({
        for (final k
            in preferensi?.getStringList('label_bs') ?? const <String>[])
          ?LabelTerkuat.values.asNameMap()[k],
      }),
      simpanLabelProvider.overrideWithValue(
        (l) => preferensi?.setStringList('label_bs', [
          for (final x in l) x.name,
        ]),
      ),
      modelChatAwalProvider.overrideWithValue(bacaModelChat(preferensi)),
      simpanModelChatProvider.overrideWithValue(
        (m) => simpanModelChat(preferensi, m),
      ),
      pengaturanClaudeSumberProvider.overrideWithValue(
        PengaturanClaude(preferensi),
      ),
      deteksiClaudeNyataProvider.overrideWithValue(DeteksiClaudeLive()),
      // Chat dari HP yang dijawab laptop (PUTUSAN Ikhsan 25 Des 2026).
      chatHpRepositoryProvider.overrideWith(chatHpUntukMode),
      // Antrean ke laptop dari HP (PUTUSAN Ikhsan 18 Des 2026).
      permintaanLaptopRepositoryProvider.overrideWith(
        permintaanLaptopUntukMode,
      ),
    ];
  },
);
