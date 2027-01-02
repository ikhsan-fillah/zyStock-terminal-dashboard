/// Titik masuk app HP:
///
/// `flutter build apk -t lib/main_android.dart
///  --dart-define-from-file=env/app.json`
library;

import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:path_provider/path_provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'bootstrap.dart';
import 'core/buy_sell/saham_terkuat.dart' show LabelTerkuat;
import 'core/config/app_config.dart';
import 'core/pemindai/saham_bergerak.dart' show batasGerakBawaan;
import 'data/repositories/permintaan_analisa_repository.dart';
import 'data/repositories/providers.dart' show appConfigProvider;
import 'data/repositories/providers_laptop.dart';
import 'data/seluler/pengaturan_seluler.dart';
import 'data/seluler/pengirim_notifikasi.dart';
import 'data/seluler/providers_seluler.dart';
import 'data/seluler/sesi_latar.dart';
import 'data/seluler/sistem_android.dart';
import 'data/supabase/supabase_client_provider.dart';
import 'data/seluler/tugas_latar.dart';
import 'features/detail/buy_sell/data_buy_sell.dart';
import 'features/ihsg/data_bergerak.dart';
import 'features/seluler/app_seluler.dart';
import 'features/seluler/data_permintaan_hp.dart';
import 'features/swing/data_swing.dart' show selangSwingProvider;

/// Bagian yang sama dengan desktop ada di `bootstrap.dart`; HP menambah
/// pengaturan, cache, notifikasi, dan pekerjaan latar.
Future<void> main() => jalankanZyStock(
  app: const ZyStockSeluler(),
  overridePlatform: () async {
    // Gagal menyiapkan penyimpanan: app tetap jalan tanpa cache.
    BerkasSeluler? berkas;
    PengaturanSeluler? pengaturan;
    try {
      berkas = BerkasSeluler(await getApplicationSupportDirectory());
    } catch (_) {
      berkas = null;
    }
    try {
      pengaturan = await PengaturanSeluler.buka();
    } catch (_) {
      pengaturan = null;
    }
    return [
      ...overridePenyimpanan(cache: berkas?.cache, pengaturan: pengaturan),
      ..._overrideNotifikasi(berkas),
      // LS9, IN1, ST9: pilihan yang sama dengan desktop, disimpan di HP.
      if (pengaturan case final p?) ...[
        batasGerakAwalProvider.overrideWithValue(
          p.batasGerak ?? batasGerakBawaan,
        ),
        simpanBatasGerakProvider.overrideWithValue(p.simpanBatasGerak),
        pilihanTandaAwalProvider.overrideWithValue(
          PilihanTanda.values.asNameMap()[p.tandaBuySell] ??
              PilihanTanda.titikBalik,
        ),
        simpanPilihanTandaProvider.overrideWithValue(
          (t) => p.simpanTandaBuySell(t.name),
        ),
        labelAwalProvider.overrideWithValue({
          for (final k in p.labelBuySell)
            ?LabelTerkuat.values.asNameMap()[k],
        }),
        simpanLabelProvider.overrideWithValue(
          (l) => p.simpanLabelBuySell([for (final x in l) x.name]),
        ),
      ],
      // HP tidak membaca ulang swing tiap 30 detik (PUTUSAN 8 Des 2026).
      selangSwingProvider.overrideWithValue(null),
      // Analisa otomatis dari HP (permintaan Ikhsan 14 Des 2026); mode contoh
      // tidak punya antrean.
      permintaanAnalisaRepositoryProvider.overrideWith(
        (ref) => ref.watch(appConfigProvider).mode == ModeData.live
            ? PermintaanAnalisaRepositoryLive(ref.watch(supabaseClientProvider))
            : null,
      ),
      // Antrean ke laptop: analisa versi B dan naik tinggi (PUTUSAN Ikhsan
      // 18 Des 2026). Mode contoh tidak punya antrean.
      permintaanLaptopRepositoryProvider.overrideWith(
        permintaanLaptopUntukMode,
      ),
    ];
  },
);

List<Override> _overrideNotifikasi(BerkasSeluler? berkas) {
  final config = AppConfig.dariLingkungan();
  return [
    berkasSelulerProvider.overrideWithValue(berkas),
    pengirimNotifikasiProvider.overrideWithValue(PengirimNotifikasiAndroid()),
    penjadwalLatarProvider.overrideWithValue(PenjadwalWorkManager()),
    sistemHpProvider.overrideWithValue(const SistemAndroid()),
    dengarLatarProvider.overrideWithValue(dengarkanIsolateLatar),
    if (config.siap && config.mode == ModeData.live)
      pakaiSesiLatarProvider.overrideWithValue(
        () => pakaiSesiTersimpan(Supabase.instance.client, config),
      ),
  ];
}
