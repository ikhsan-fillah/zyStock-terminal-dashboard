/// Keadaan cache untuk UI, dan pembacaan ulang data.
library;

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../bersama/data_status.dart' show waktuSekarangProvider;
import '../../bersama/pembaru_live.dart';
import '../../bersama/data_siang.dart';
import '../buy_sell/data_calon.dart';
import '../../core/idx/kode_saham.dart';
import '../../core/pemindai/pasar_global.dart';
import '../../data/seluler/lapisan_cache.dart';
import '../../data/seluler/providers_seluler.dart';
import '../berita/data_berita.dart';
import '../detail/broker/data_broker.dart';
import '../detail/broker_flow/data_broker_flow.dart';
import 'data_flow_hp.dart';
import 'data_permintaan_hp.dart';
import '../ihsg/data_pasar.dart' show ringkasanBrokerBProvider;
import '../ihsg/data_pemindai.dart' show kondisiJenuhProvider;
import '../orbit/orbit_state.dart' show orbitSnapshotProvider;
import '../swing/data_swing.dart';
import '../utama/chart/data_chart.dart' show dataChartProvider;
import '../utama/data_utama.dart';
import '../utama/ml/data_ml.dart';
import 'data_chat_hp.dart';
import '../watchlist/data_universe.dart' show universeMentahProvider;
import '../teknikal_saham/data_teknikal_saham.dart'
    show memoTeknikalSahamProvider;
import 'data_detail.dart';
import 'data_teknikal_hp.dart';
import 'panel_rekap_ihsg.dart';
import 'data_tab_ihsg.dart';

/// Yang perlu diketahui UI tentang cache.
typedef KeadaanCache = ({
  bool offline,
  bool galatServer,
  DateTime? diambilTertinggal,
});

/// Mengikuti [LapisanCache].
class KeadaanCacheNotifier extends Notifier<KeadaanCache> {
  @override
  KeadaanCache build() {
    final lapisan = ref.watch(lapisanCacheProvider);
    if (lapisan == null) {
      return (offline: false, galatServer: false, diambilTertinggal: null);
    }
    // Lapisan bisa berubah saat provider lain sedang membangun, jadi
    // pembaruannya ditunda satu microtask.
    void berubah() => scheduleMicrotask(() {
      if (ref.mounted) state = _dari(lapisan);
    });
    lapisan.addListener(berubah);
    ref.onDispose(() => lapisan.removeListener(berubah));
    return _dari(lapisan);
  }

  static KeadaanCache _dari(LapisanCache l) => (
    offline: l.offline,
    galatServer: l.galatServer,
    diambilTertinggal: l.diambilTertinggal,
  );
}

/// Keadaan cache.
final keadaanCacheProvider =
    NotifierProvider<KeadaanCacheNotifier, KeadaanCache>(
      KeadaanCacheNotifier.new,
    );

/// Membaca ulang provider yang datanya baru datang untuk [kunci] cache.
void bacaUlangKunci(WidgetRef ref, String kunci) {
  final bagian = kunci.split('|');
  switch (bagian.first) {
    case 'bar' || 'makro':
      // Satu kunci per saham (REV7): semua pembaca saham itu, apa pun
      // panjang barnya, mengambil dari simpanan yang sama.
      final kode = bagian[1];
      ref.invalidate(barUtamaProvider(kode));
      if (kode == kodeIhsgYahoo) {
        ref.invalidate(barIhsgProvider);
        ref.invalidate(barRekapIhsgProvider);
      }
      ref.invalidate(dataDetailProvider(kode));
      ref.invalidate(dataChartProvider(kode));
      for (final s in daftarPasarGlobal) {
        if (s.simbol == kode) ref.invalidate(barisGlobalProvider(s));
      }
    case 'kesegaran':
      ref.invalidate(kesegaranProvider(bagian[1]));
    case 'watchlist':
      ref.invalidate(watchlistProvider);
    case 'swing':
      ref.invalidate(swingDasarProvider);
    case 'swing_status':
      ref.invalidate(swingStatusDasarProvider);
  }
}

/// Membaca ulang analisa swing saja. Analisa disimpan dari laptop kapan saja,
/// juga di akhir pekan, jadi tidak bergantung pada tanggal bursa.
void bacaUlangAnalisa(ProviderContainer wadah) {
  wadah.read(lapisanCacheProvider)?.buangHasilTunggu();
  wadah.invalidate(swingDasarProvider);
  wadah.invalidate(swingStatusDasarProvider);
}

/// Setelah sesi berakhir: hentikan pembaruan otomatis, dan buang data akun itu
/// dari memori supaya masuk lagi selalu membaca ulang.
void akhiriSesiData(ProviderContainer wadah) {
  try {
    wadah.invalidate(pembaruLiveProvider);
    wadah.read(lapisanCacheProvider)?.lupakanSesi();
    wadah.invalidate(barUtamaProvider);
    wadah.invalidate(kesegaranProvider);
    wadah.invalidate(watchlistProvider);
    wadah.invalidate(swingDasarProvider);
    wadah.invalidate(swingStatusDasarProvider);
    wadah.invalidate(dataDetailProvider);
    wadah.invalidate(dataChartProvider);
    wadah.invalidate(kondisiJenuhProvider);
    wadah.invalidate(memoTeknikalSahamProvider);
    wadah.invalidate(hasilTeknikalHpProvider);
    _buangDataBrokerDanMl(wadah);
    _buangDataTabIhsg(wadah);
    wadah.invalidate(chatHpHpProvider);
    // Harga siang dan BUY SELL milik sesi lama tidak terbawa.
    wadah.invalidate(pemeriksaSiangProvider);
    wadah.invalidate(siangProvider);
    wadah.invalidate(potretSiangProvider);
    wadah.invalidate(kekuatanHarianProvider);
    _buangDataBuySell(wadah);
  } on StateError {
    // Seluruh app sedang dibongkar; tidak ada yang perlu dibersihkan.
  }
}

/// Broker dan ML di tab Detail: tidak disimpan di HP, hanya di memori.
void _buangDataBrokerDanMl(ProviderContainer wadah) {
  wadah.invalidate(brokerRingkasanProvider);
  wadah.invalidate(brokerRingkasanRentangProvider);
  wadah.invalidate(kelompokBrokerProvider);
  wadah.invalidate(netHarianProvider);
  wadah.invalidate(seriFlowProvider);
  wadah.invalidate(namaBrokerProvider);
  wadah.invalidate(infoDataBrokerProvider);
  wadah.invalidate(modelMlProvider);
  wadah.invalidate(prediksiMlProvider);
  wadah.invalidate(rekamJejakProvider);
}

/// Data BUY SELL hanya di memori.
void _buangDataBuySell(ProviderContainer wadah) {
  wadah.invalidate(calonHarianProvider);
  wadah.invalidate(titikSiangProvider);
  wadah.invalidate(malamCatatanProvider);
  wadah.invalidate(terkuatCatatanProvider);
  wadah.invalidate(ringkasCatatanProvider);
  wadah.invalidate(ketepatanCatatanProvider);
  wadah.invalidate(hitungCatatanProvider);
  wadah.invalidate(halamanCatatanProvider);
}

/// Data tab IHSG yang tidak lewat cache berkas.
void _buangDataTabIhsg(ProviderContainer wadah) {
  wadah.invalidate(barIhsgProvider);
  wadah.invalidate(barRekapIhsgProvider);
  wadah.invalidate(barisGlobalProvider);
  wadah.invalidate(kategoriBrokerProvider);
  wadah.invalidate(ringkasanBrokerBProvider);
  wadah.invalidate(sinyalPasarProvider);
  wadah.invalidate(beritaSemuaProvider);
  wadah.invalidate(beritaKodeProvider);
  wadah.invalidate(hariDiambilBeritaProvider);
  wadah.invalidate(universeMentahProvider);
  wadah.invalidate(orbitSnapshotProvider);
}

/// Membaca ulang semua data (tarik ke bawah, "Coba lagi", app dibuka lagi).
Future<void> segarkanSemua(ProviderContainer wadah) async {
  final lapisan = wadah.read(lapisanCacheProvider);
  // Tanda gagal lama dihapus SEBELUM permintaan dikirim (REV3, 9 Des 2026),
  // jadi banner mengikuti hasil percobaan terbaru, bukan yang lama.
  lapisan?.hapusTandaGagal();
  lapisan?.buangHasilTunggu();
  wadah.invalidate(waktuSekarangProvider);
  wadah.invalidate(barUtamaProvider);
  wadah.invalidate(kesegaranProvider);
  wadah.invalidate(watchlistProvider);
  wadah.invalidate(swingDasarProvider);
  wadah.invalidate(swingStatusDasarProvider);
  wadah.invalidate(permintaanAnalisaProvider);
  wadah.invalidate(dataDetailProvider);
  // Jenuh bawah memakai 1.300 bar dan hitungan server.
  wadah.invalidate(dataChartProvider);
  wadah.invalidate(kondisiJenuhProvider);
  _buangDataBrokerDanMl(wadah);
  _buangDataTabIhsg(wadah);
  _buangDataBuySell(wadah);
  // MS1. muat() mempertahankan data lama bila gagal (MS5).
  unawaited(wadah.read(siangProvider.notifier).muat());
  // Tunggu data IHSG supaya indikator tarik tidak hilang terlalu cepat.
  try {
    await wadah.read(barUtamaProvider(kodeIhsgYahoo).future);
  } on Object {
    // Galatnya ditampilkan kartu dan spanduk.
  }
}
