/// Data halaman Saham bergerak (LS9 sampai LS12).
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../bersama/data_siang.dart';
import '../../core/buy_sell/calon.dart';
import '../../core/buy_sell/status_siang.dart';
import '../../core/buy_sell/tabel_peluang.dart' show SisiTitik;
import '../../core/buy_sell/teks_siang.dart' show jamWib;
import '../../core/status/freshness_status.dart';
import '../../data/models/harga_siang.dart';
import '../buy_sell/data_calon.dart';

import '../../core/pemindai/saham_bergerak.dart';

/// LS9. Batas terakhir yang tersimpan; diisi `main`.
final batasGerakAwalProvider = Provider<int>((_) => batasGerakBawaan);

/// Menyimpan batas; diisi `main`.
final simpanBatasGerakProvider = Provider<void Function(int)>((_) => (_) {});

/// Batas yang dipilih di halaman.
class BatasGerakNotifier extends Notifier<int> {
  @override
  int build() {
    final awal = ref.watch(batasGerakAwalProvider);
    return pilihanBatasGerak.contains(awal) ? awal : batasGerakBawaan;
  }

  /// Memilih dan menyimpan [batas].
  void pilih(int batas) {
    state = batas;
    ref.read(simpanBatasGerakProvider)(batas);
  }
}

/// Batas gerak yang dipakai.
final batasGerakProvider = NotifierProvider<BatasGerakNotifier, int>(
  BatasGerakNotifier.new,
);

/// LS12. Tanda paling banyak satu per saham.
typedef TandaGerak = ({SisiTitik sisi, bool sementara});

/// LS14. "◐ 9 saham belum terambil lagi sejak 11.58 WIB"; null bila tidak ada.
String? pesanSebagian(DataSiang siang, List<String> kode) {
  DateTime? sejak;
  var n = 0;
  for (final k in kode) {
    final h = siang.harga[k];
    final keadaan = keadaanSaham(
      kode: k,
      pilihan: true,
      harga: h,
      putaran: siang.putaran,
      status: siang.status,
      sekarang: siang.sekarang,
    );
    if (keadaan.jenis != JenisKeadaan.belumTerambil) continue;
    n++;
    if (sejak == null || h!.waktuHarga.isBefore(sejak)) {
      sejak = h!.waktuHarga;
    }
  }
  return sejak == null
      ? null
      : '${FreshnessStatus.sebagian.ikon} $n saham belum terambil lagi sejak '
            '${jamWib(sejak)} WIB';
}

/// LS12. Sementara didahulukan; tanpa itu hanya calon tadi malam yang gugur.
Map<String, TandaGerak> tandaGerak(
  WidgetRef ref,
  DataSiang siang,
  DateTime? refDate,
  List<String> kode,
) {
  final milik = kode.toSet();
  final hasil = <String, TandaGerak>{};
  for (final c in ref.watch(calonHarianProvider).value ?? const []) {
    if (!milik.contains(c.kode)) continue;
    final h = hargaDipakai(
      siang.harga[c.kode],
      refDate: refDate,
      hariIni: siang.hariIni,
      status: siang.status,
    );
    if (h == null) continue;
    if (keadaanTitik(c.sisi, c.hargaTitik, h, const []).gugur) {
      hasil[c.kode] = (sisi: c.sisi, sementara: false);
    }
  }
  final titik = ref.watch(titikSiangProvider).value;
  if (titik == null) return hasil;
  final sementara = barisSementara(
    titik: [
      for (final t in titik)
        if (milik.contains(t.kode)) t,
    ],
    refDate: refDate,
    harga: siang.harga,
    potret: {
      for (final t in titik)
        if (milik.contains(t.kode))
          t.kode:
              ref.watch(potretSiangProvider(t.kode)).value ??
              const <PotretSiang>[],
    },
    hariIni: siang.hariIni,
    status: siang.status,
  );
  for (final b in sementara ?? const <BarisSementara>[]) {
    if (b.gugur) continue;
    hasil[b.titik.kode] = (sisi: b.titik.sisi, sementara: true);
  }
  return hasil;
}
