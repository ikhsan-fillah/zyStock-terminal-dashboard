/// Pembaruan data otomatis (mode live): bila isi database berubah, panel
/// yang membacanya dibaca ulang tanpa tombol dan tanpa membuka ulang aplikasi.
///
/// Hanya MEMBACA (aturan b): berlangganan perubahan lewat Supabase Realtime
/// (postgres changes) dengan kunci publishable dan sesi login pengguna, lalu
/// membuang cache provider yang bersangkutan.
///
/// Realtime hanya mengirim perubahan untuk tabel yang terdaftar di publikasi
/// `supabase_realtime`. Pendaftaran itu perubahan database, jadi tidak
/// dilakukan dari kode ini (aturan k): lihat `docs/permintaan-skema.md`
/// bagian I. Sampai tabel terdaftar, berita tetap diperbarui lewat pemeriksaan
/// berkala (satu baris `fetched_at` terbaru, ringan), bukan membaca ulang
/// semuanya.
library;

import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show ProviderOrFamily;
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/berita/hari_bursa.dart';
import '../core/config/app_config.dart';
import '../core/status/sumber_status.dart';
import '../data/models/news_item.dart';
import '../data/repositories/providers.dart';
import '../data/supabase/supabase_client_provider.dart';
import '../features/berita/data_berita.dart';
import '../features/detail/broker/data_broker.dart';
import '../features/detail/broker_flow/data_broker_flow.dart';
import '../features/fundamental/data_fundamental.dart';
import '../features/ihsg/data_pasar.dart';
import '../features/ihsg/data_pemindai.dart';
import '../features/orbit/orbit_state.dart';
import '../features/swing/data_swing.dart';
import '../features/utama/chart/data_chart.dart';
import '../features/utama/data_utama.dart';
import '../features/utama/ml/data_ml.dart';
import '../features/buy_sell/data_calon.dart';
import '../features/utama/teknikal/data_teknikal.dart';
import '../features/watchlist/data_universe.dart';
import 'data_siang.dart';
import 'jam.dart';

/// Satu tabel yang diamati dan provider yang dibaca ulang bila isinya
/// berubah.
class SumberPembaruan {
  /// Membuat sumber.
  const SumberPembaruan(this.tabel, this.provider);

  /// Nama tabel di skema `public`.
  final String tabel;

  /// Provider (atau keluarga provider) yang dibuang cache-nya.
  final List<ProviderOrFamily> provider;
}

/// Tabel yang diamati. Menambah panel baru ke pembaruan otomatis cukup dengan
/// menambah baris di sini.
final List<SumberPembaruan> daftarSumberPembaruan = [
  SumberPembaruan(NewsItem.tabel, [beritaSemuaProvider, beritaKodeProvider]),
  SumberPembaruan(NewsItem.tabelTicker, [
    beritaSemuaProvider,
    beritaKodeProvider,
  ]),
  SumberPembaruan('news_fetch_log', [hariDiambilBeritaProvider]),
  SumberPembaruan('price_history', [
    barUtamaProvider,
    dataChartProvider,
    kesegaranProvider,
    orbitSnapshotProvider,
  ]),
  SumberPembaruan('ml_prediction', [prediksiMlProvider]),
  SumberPembaruan('ml_model', [
    modelMlProvider,
    kelompokModelProvider,
    rekamJejakProvider,
  ]),
  SumberPembaruan('swing_analisa', [swingDasarProvider]),
  SumberPembaruan('broker_capture_batch', [
    brokerRingkasanProvider,
    brokerRingkasanRentangProvider,
    seriFlowProvider,
    netHarianProvider,
    infoDataBrokerProvider,
    perluCekBrokerBProvider,
  ]),
];

/// Jeda penggabungan: pengambilan data menulis banyak baris sekaligus, jadi
/// perubahan beruntun pada satu tabel dibaca ulang satu kali.
const Duration jedaGabungPembaruan = Duration(seconds: 3);

/// Selang pemeriksaan berkala berita (cadangan selama tabel belum terdaftar
/// di Realtime).
const Duration selangPeriksaBerita = Duration(seconds: 60);

/// Selang pemeriksaan pergantian hari pada app yang dibiarkan terbuka.
const Duration selangPeriksaJam = Duration(minutes: 1);

/// Menit WIB sesudahnya job `kondisi-jenuh-harian` (sql/025, 21.35) sudah
/// selesai. USULAN: ikut diubah bila jadwal job berubah.
const int menitKondisiJenuhWib = 21 * 60 + 40;

bool _sesudahJobKondisi(DateTime t) {
  final w = t.toUtc().add(const Duration(hours: 7));
  return w.hour * 60 + w.minute >= menitKondisiJenuhWib;
}

/// Dibaca ulang lagi sesudah job kondisi: saat pergantian penanda hari (21.00)
/// tabelnya belum terisi.
final List<ProviderOrFamily> _sumberSesudahJobKondisi = [
  kondisiJenuhProvider,
  barisPemindaiProvider,
  // ST2: peringkat dihitung malam, sebelum jam ini.
  kekuatanHarianProvider,
];

/// Menit WIB sesudahnya job `titik_siang` (sql/034, 21.46) sudah selesai, jadi
/// tabel tab BUY SELL lengkap. USULAN.
const int menitCalonWib = 21 * 60 + 48;

bool _sesudahJobCalon(DateTime t) {
  final w = t.toUtc().add(const Duration(hours: 7));
  return w.hour * 60 + w.minute >= menitCalonWib;
}

final List<ProviderOrFamily> _sumberCalon = [
  calonHarianProvider,
  titikSiangProvider,
  malamCatatanProvider,
  terkuatCatatanProvider,
  ringkasCatatanProvider,
  ketepatanCatatanProvider,
  hitungCatatanProvider,
  halamanCatatanProvider,
];

/// Sumber yang tidak diamati Realtime, tetapi ikut dibaca ulang saat harinya
/// berganti.
final List<ProviderOrFamily> _sumberHarianSaja = [
  kategoriBrokerProvider,
  kelompokBrokerProvider,
  fundamentalProvider,
  pasarGlobalProvider,
  barisPemindaiProvider,
  kondisiJenuhProvider,
  barPemindaiProvider,
  sinyalPasarProvider,
  universeMentahProvider,
  watchlistProvider,
  swingStatusDasarProvider,
  kekuatanHarianProvider,
  siangProvider,
  ..._sumberCalon,
];

/// Penanda "hari": berubah saat tanggal WIB berganti dan saat data hari ini
/// seharusnya sudah masuk.
(DateTime, DateTime) _penandaHari(DateTime t) =>
    (tanggalWib(t), hariBursaSeharusnya(t));

/// Menjaga app yang dibiarkan terbuka tetap tahu hari ini: saat harinya
/// berganti, [waktuSekarangProvider] diganti dan data dibaca ulang. Ini juga
/// cadangan bila Realtime tidak mengirim apa pun.
final penjagaJamProvider = Provider<void>((ref) {
  final jam = ref.watch(sumberJamProvider);
  var terakhir = _penandaHari(jam());
  var sudahSesudahJob = _sesudahJobKondisi(jam());
  var sudahSesudahCalon = _sesudahJobCalon(jam());
  final pewaktu = Timer.periodic(selangPeriksaJam, (_) {
    final sekarang = jam();
    final kini = _penandaHari(sekarang);
    final sesudahJob = _sesudahJobKondisi(sekarang);
    final jobBaruLewat = sesudahJob && !sudahSesudahJob;
    sudahSesudahJob = sesudahJob;
    final sesudahCalon = _sesudahJobCalon(sekarang);
    final calonBaruLewat = sesudahCalon && !sudahSesudahCalon;
    sudahSesudahCalon = sesudahCalon;
    if (kini == terakhir) {
      if (calonBaruLewat) {
        for (final p in _sumberCalon) {
          ref.invalidate(p, asReload: true);
        }
      }
      if (jobBaruLewat) {
        for (final p in _sumberSesudahJobKondisi) {
          ref.invalidate(p, asReload: true);
        }
      }
      return;
    }
    terakhir = kini;
    ref.invalidate(waktuSekarangProvider);
    for (final p in {
      for (final s in daftarSumberPembaruan) ...s.provider,
      ..._sumberHarianSaja,
    }) {
      ref.invalidate(p, asReload: true);
    }
  });
  ref.onDispose(pewaktu.cancel);
});

/// Mengingat apakah saluran Realtime sempat terputus: perubahan selama
/// terputus tidak dikirim ulang, jadi sesudahnya data harus dibaca ulang.
class PemantauSaluran {
  bool _terputus = false;

  /// True bila [status] berarti baru tersambung lagi sesudah terputus.
  bool tersambungLagi(RealtimeSubscribeStatus status) {
    if (status != RealtimeSubscribeStatus.subscribed) {
      _terputus = true;
      return false;
    }
    final ya = _terputus;
    _terputus = false;
    return ya;
  }
}

/// Berlangganan perubahan database dan membaca ulang provider yang terkena.
/// Mode sample tidak melakukan apa pun.
final pembaruLiveProvider = Provider<void>((ref) {
  if (ref.watch(appConfigProvider).mode != ModeData.live) return;
  final SupabaseClient klien;
  try {
    klien = ref.watch(supabaseClientProvider);
  } on Object {
    // Klien belum dipasang (mis. uji): tidak ada yang diamati.
    return;
  }

  final penunda = <String, Timer>{};
  void jadwalkan(SumberPembaruan s) {
    penunda[s.tabel]?.cancel();
    penunda[s.tabel] = Timer(jedaGabungPembaruan, () {
      for (final p in s.provider) {
        ref.invalidate(p, asReload: true);
      }
    });
  }

  final saluran = klien.channel('zystock-pembaruan-data');
  for (final s in daftarSumberPembaruan) {
    saluran.onPostgresChanges(
      event: PostgresChangeEvent.all,
      schema: 'public',
      table: s.tabel,
      callback: (_) => jadwalkan(s),
    );
  }
  final pemantau = PemantauSaluran();
  saluran.subscribe((status, _) {
    if (!ref.mounted || !pemantau.tersambungLagi(status)) return;
    daftarSumberPembaruan.forEach(jadwalkan);
  });

  // Cadangan berita: bandingkan waktu ambil terbaru; baca ulang hanya bila
  // berubah.
  String? terakhir;
  var sedangPeriksa = false;
  Future<void> periksaBerita() async {
    if (sedangPeriksa) return;
    sedangPeriksa = true;
    try {
      final nilai = await ref.read(penandaBeritaRepositoryProvider).terbaru();
      if (terakhir != null && terakhir != nilai) {
        jadwalkan(daftarSumberPembaruan.first);
      }
      terakhir = nilai;
    } on Object {
      // Gagal sesaat: dicoba lagi pada putaran berikutnya.
    } finally {
      sedangPeriksa = false;
    }
  }

  unawaited(periksaBerita());
  final pewaktu = Timer.periodic(selangPeriksaBerita, (_) => periksaBerita());

  ref.onDispose(() {
    pewaktu.cancel();
    for (final t in penunda.values) {
      t.cancel();
    }
    unawaited(klien.removeChannel(saluran));
  });
});

/// SG3. Pemeriksaan berkala harga siang (desktop saja). Jendela yang
/// disembunyikan tidak memeriksa; mode sample tidak memeriksa.
final pemeriksaSiangProvider = Provider<void>((ref) {
  if (ref.watch(appConfigProvider).mode != ModeData.live) return;
  final pewaktu = Timer.periodic(selangPeriksaSiang, (_) {
    final hidup = WidgetsBinding.instance.lifecycleState;
    if (hidup == AppLifecycleState.hidden ||
        hidup == AppLifecycleState.paused) {
      return;
    }
    unawaited(ref.read(siangProvider.notifier).periksa());
  });
  ref.onDispose(pewaktu.cancel);
});

/// Menyalakan [pembaruLiveProvider], [penjagaJamProvider], dan
/// [pemeriksaSiangProvider] selama [child] tampil (shell setelah login).
class PembaruData extends ConsumerWidget {
  /// Membuat pembungkus.
  const PembaruData({required this.child, super.key});

  /// Isi.
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(pembaruLiveProvider);
    ref.watch(penjagaJamProvider);
    ref.watch(pemeriksaSiangProvider);
    return child;
  }
}
