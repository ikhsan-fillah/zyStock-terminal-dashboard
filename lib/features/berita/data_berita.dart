import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../bersama/jam.dart';
import '../../core/berita/hari_bursa.dart';
import '../../core/config/app_config.dart';
import '../../core/config/fitur.dart';
import '../../core/idx/kode_saham.dart';
import '../../core/status/freshness_status.dart';
import '../../data/models/news_item.dart';
import '../../data/repositories/providers.dart';
import '../utama/data_utama.dart';
import 'logika_berita.dart';

/// Apakah pengambilan berita menyala (USULAN, `beritaDinyalakan`). Uji
/// menimpanya untuk memeriksa tiap status.
final beritaDinyalakanProvider = Provider<bool>((ref) => beritaDinyalakan);

/// Apakah panel berita boleh membaca data. Mode sample selalu memakai berita
/// contoh; mode live mengikuti [beritaDinyalakanProvider], dan selama
/// dimatikan aplikasi tidak membaca `news_item` sama sekali.
final beritaAktifProvider = Provider<bool>((ref) {
  final sample = ref.watch(appConfigProvider).mode == ModeData.sample;
  return sample || ref.watch(beritaDinyalakanProvider);
});

/// Jumlah berita yang dimuat untuk halaman dan panel.
const int batasBeritaDimuat = 300;

/// Semua berita (terbaru dulu). Kosong tanpa membaca database bila fitur
/// dimatikan. Tanpa pengulangan otomatis: galat ditampilkan di panel.
final beritaSemuaProvider = FutureProvider<List<NewsItem>>((ref) async {
  if (!ref.watch(beritaAktifProvider)) return const [];
  return ref.watch(beritaRepositoryProvider).berita(batas: batasBeritaDimuat);
}, retry: (_, _) => null);

/// Berita bertag satu kode, terbaru dulu (dipakai HP): tidak ikut terpotong
/// oleh batas [beritaSemuaProvider] yang dibagi semua saham.
final beritaKodeProvider = FutureProvider.family<List<NewsItem>, String>((
  ref,
  kode,
) async {
  if (!ref.watch(beritaAktifProvider)) return const [];
  return ref
      .watch(beritaRepositoryProvider)
      .berita(kodeSaham: kode, batas: batasBeritaDimuat);
}, retry: (_, _) => null);

/// Tanggal acuan hari bursa: tanggal bar IHSG terbaru bila ada; selain itu
/// tanggal terbit berita terbaru (WIB); selain itu hari kerja terakhir sebelum
/// hari ini (WIB). Libur bursa tidak diperhitungkan.
final tanggalAcuanBeritaProvider = Provider<DateTime>((ref) {
  final bar = ref.watch(barUtamaProvider(kodeIhsgYahoo)).value;
  if (bar != null && bar.isNotEmpty) return bar.last.tradeDate;
  final berita = ref.watch(beritaSemuaProvider).value;
  if (berita != null) {
    for (final b in berita) {
      final t = tanggalTerbit(b);
      if (t != null) return t;
    }
  }
  return hariKerjaTerakhir(tanggalWib(ref.watch(waktuSekarangProvider)));
});

/// Status sumber berita untuk semua panel berita.
final statusBeritaProvider = Provider<AsyncValue<FreshnessStatus>>((ref) {
  final dinyalakan = ref.watch(beritaAktifProvider);
  final acuan = ref.watch(tanggalAcuanBeritaProvider);
  return ref
      .watch(beritaSemuaProvider)
      .whenData(
        (semua) =>
            statusBerita(dinyalakan: dinyalakan, semua: semua, acuan: acuan),
      );
});

/// Pembuka tautan. Bawaannya membuka di browser sistem (mode eksternal,
/// tanpa WebView). Uji menimpanya agar tidak membuka apa pun.
final bukaTautanProvider = Provider<Future<bool> Function(Uri)>(
  (ref) =>
      (uri) => launchUrl(uri, mode: LaunchMode.externalApplication),
);

/// Tanggal yang tercatat diambil di log pengambilan berita untuk satu kode. Gagal baca atau
/// berita dimatikan: himpunan kosong, jadi hari tanpa berita ditulis "-".
final hariDiambilBeritaProvider = FutureProvider.family<Set<DateTime>, String>((
  ref,
  kode,
) async {
  if (!ref.watch(beritaAktifProvider)) return const {};
  try {
    return await ref.watch(logBeritaRepositoryProvider).hariDiambil(kode);
  } on Object {
    return const {};
  }
}, retry: (_, _) => null);
