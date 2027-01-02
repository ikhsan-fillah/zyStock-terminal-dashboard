/// Harga siang untuk app desktop dan HP (SG3, SG6, MS1): satu keadaan, satu
/// status, dipakai semua halaman. Hanya membaca. Tidak disimpan ke cache
/// (MS5, USULAN).
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/buy_sell/indikator_buy_sell.dart' show kunciHari;
import '../core/buy_sell/status_siang.dart';
import '../core/status/freshness_status.dart';
import '../data/models/harga_siang.dart';
import '../data/repositories/providers.dart';
import 'jam.dart';

/// SG3 (U). Selang pemeriksaan berkala.
const Duration selangPeriksaSiang = Duration(seconds: 60);

DateTime _wib(DateTime t) => t.toUtc().add(const Duration(hours: 7));

/// SG3. Pemeriksaan berkala hanya 09.05 sampai 16.45 WIB hari kerja.
bool dalamJamPeriksaSiang(DateTime sekarang) {
  final w = _wib(sekarang);
  final m = w.hour * 60 + w.minute;
  return w.weekday <= DateTime.friday && m >= 9 * 60 + 5 && m <= 16 * 60 + 45;
}

/// Awal hari (00.00 WIB) sebagai instan.
DateTime awalHariWib(DateTime sekarang) {
  final w = _wib(sekarang);
  return DateTime.utc(w.year, w.month, w.day, -7);
}

/// Yang sudah dibaca, plus waktu pemeriksaan terakhir.
class DataSiang {
  const DataSiang({
    required this.sekarang,
    this.tabelAda = true,
    this.putaran = const [],
    this.harga = const {},
    this.idTerakhir,
  });

  final DateTime sekarang;
  final bool tabelAda;

  /// Putaran hari ini.
  final List<PutaranSiang> putaran;

  /// Per kode.
  final Map<String, HargaSiang> harga;

  /// Putaran terakhir yang sudah diolah dan sudah dibaca.
  final int? idTerakhir;

  /// SG6.
  FreshnessStatus get status =>
      statusSiang(tabelAda: tabelAda, putaran: putaran, sekarang: sekarang);

  /// Tanggal hari ini di WIB.
  DateTime get hariIni {
    final w = _wib(sekarang);
    return DateTime.utc(w.year, w.month, w.day);
  }

  DataSiang saat(DateTime t) => DataSiang(
    sekarang: t,
    tabelAda: tabelAda,
    putaran: putaran,
    harga: harga,
    idTerakhir: idTerakhir,
  );
}

class SiangNotifier extends Notifier<DataSiang> {
  Future<void>? _berjalan;

  @override
  DataSiang build() {
    final jam = ref.watch(sumberJamProvider);
    Future.microtask(muat);
    return DataSiang(sekarang: jam());
  }

  /// Membaca semuanya. Galat jaringan mempertahankan data terakhir (SG6).
  Future<void> muat() => _berjalan ??= _muat().whenComplete(() {
    _berjalan = null;
  });

  Future<void> _muat() async {
    if (!ref.mounted) return;
    final sekarang = ref.read(sumberJamProvider)();
    try {
      final repo = ref.read(hargaSiangRepositoryProvider);
      final putaran = await repo.putaranSejak(awalHariWib(sekarang));
      final harga = putaran == null ? null : await repo.harga();
      final terakhir = putaran == null ? null : await repo.putaranTerakhir();
      if (!ref.mounted) return;
      state = DataSiang(
        sekarang: sekarang,
        tabelAda: putaran != null,
        putaran: putaran ?? const [],
        harga: {for (final h in harga ?? const <HargaSiang>[]) h.kode: h},
        idTerakhir: terakhir?.id,
      );
    } on Object {
      if (ref.mounted) state = state.saat(sekarang);
    }
  }

  /// SG3. Satu pemeriksaan: waktu maju, dan bila ada putaran baru yang sudah
  /// diolah, baca ulang. Di luar jam tidak ada permintaan.
  Future<void> periksa() async {
    final sekarang = ref.read(sumberJamProvider)();
    state = state.saat(sekarang);
    if (!dalamJamPeriksaSiang(sekarang)) return;
    try {
      final terakhir = await ref
          .read(hargaSiangRepositoryProvider)
          .putaranTerakhir();
      if (!ref.mounted || terakhir == null) return;
      if (terakhir.id != state.idTerakhir) await muat();
    } on Object {
      // Dicoba lagi pada pemeriksaan berikutnya.
    }
  }
}

final siangProvider = NotifierProvider<SiangNotifier, DataSiang>(
  SiangNotifier.new,
);

/// Harga siang satu saham, null bila tidak ada barisnya.
final hargaSiangProvider = Provider.family<HargaSiang?, String>(
  (ref, kode) => ref.watch(siangProvider.select((s) => s.harga[kode])),
);

final _cachePotretProvider = Provider<Map<String, List<PotretSiang>>>((ref) {
  ref.watch(hargaSiangRepositoryProvider);
  return {};
});

/// SG3, LB6. Potret hari ini satu saham; sesudah pembacaan pertama hanya yang
/// lebih baru yang diambil. Galat mempertahankan yang sudah ada.
final potretSiangProvider = FutureProvider.family<List<PotretSiang>, String>((
  ref,
  kode,
) async {
  final (id, hari) = ref.watch(
    siangProvider.select((s) => (s.idTerakhir, kunciHari(s.hariIni))),
  );
  if (id == null) return const [];
  final repo = ref.watch(hargaSiangRepositoryProvider);
  final cache = ref.watch(_cachePotretProvider);
  final awal = awalHariWib(ref.read(siangProvider).sekarang);
  final lama = [
    for (final p in cache[kode] ?? const <PotretSiang>[])
      if (kunciHari(_wib(p.waktuHarga)) == hari) p,
  ];
  try {
    final baru = await repo.potret(
      kode,
      sesudah: lama.isEmpty ? awal : lama.last.waktuHarga,
    );
    return cache[kode] = [...lama, ...baru];
  } on Object {
    return lama;
  }
}, retry: (_, _) => null);

/// ST2. Peringkat kekuatan satu saham.
final kekuatanHarianProvider =
    FutureProvider.family<Map<DateTime, double>, String>(
      (ref, kode) => ref.watch(hargaSiangRepositoryProvider).peringkat(kode),
      retry: (_, _) => null,
    );
