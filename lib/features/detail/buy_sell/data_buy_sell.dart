/// Penyedia tanda BUY SELL untuk halaman Detail (IN1, HS10 sampai HS13).
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../bersama/data_siang.dart';
import '../../../core/buy_sell/indikator_buy_sell.dart' show kunciHari;
import '../../../core/buy_sell/saham_terkuat.dart';
import '../../../core/buy_sell/siang.dart';
import '../../../core/buy_sell/titik_balik.dart';
import '../../../core/idx/kode_saham.dart';
import '../../../data/models/price_bar.dart';
import '../../utama/chart/data_chart.dart';
import '../../utama/data_utama.dart';

/// IN1. Pilihan baris "Tanda".
enum PilihanTanda {
  mati('Mati'),
  titikBalik('Titik balik'),
  terkuat('Saham terkuat');

  const PilihanTanda(this.nama);

  final String nama;
}

/// Pilihan tersimpan saat app dibuka; `main` menimpanya. Bawaan Titik balik
/// (USULAN).
final pilihanTandaAwalProvider = Provider<PilihanTanda>(
  (ref) => PilihanTanda.titikBalik,
);

/// Penyimpan pilihan; `main` menimpanya.
final simpanPilihanTandaProvider = Provider<void Function(PilihanTanda)>(
  (ref) => (_) {},
);

class PilihanTandaNotifier extends Notifier<PilihanTanda> {
  @override
  PilihanTanda build() => ref.watch(pilihanTandaAwalProvider);

  void pilih(PilihanTanda p) {
    state = p;
    ref.read(simpanPilihanTandaProvider)(p);
  }
}

final pilihanTandaProvider =
    NotifierProvider<PilihanTandaNotifier, PilihanTanda>(
      PilihanTandaNotifier.new,
    );

/// Bar yang sudah tutup (SG4): sampai `ref_date`. Daftarnya stabil selama
/// harga harian tidak berubah, jadi hitungan di bawah dimemo olehnya.
final barTutupProvider = Provider.family<List<PriceBar>?, String>((ref, kode) {
  if (isIndeks(kode)) return null; // BT4.
  final data = ref.watch(dataChartProvider(kode)).value;
  if (data == null) return null;
  final batas = ref.watch(kesegaranProvider(kode)).value?.refDate;
  if (batas == null) return data.bar;
  final k = kunciHari(batas);
  return [
    for (final b in data.bar)
      if (kunciHari(b.tradeDate) <= k) b,
  ];
});

/// Titik balik dari penutupan.
final titikBalikProvider = Provider.family<HasilTitikBalik?, String>((
  ref,
  kode,
) {
  final bar = ref.watch(barTutupProvider(kode));
  return bar == null ? null : hitungTitikBalik(bar);
});

/// Tanda dari harga siang (HS10 sampai HS13). Kosong tanpa bar hari ini.
final tandaSementaraProvider = Provider.family<List<TandaSiang>, String>((
  ref,
  kode,
) {
  final bar = ref.watch(barTutupProvider(kode));
  if (bar == null) return const [];
  final (harga, status, hariIni) = ref.watch(
    siangProvider.select((s) => (s.harga[kode], s.status, s.hariIni)),
  );
  return tandaSiang(
    bar: bar,
    refDate: ref.watch(kesegaranProvider(kode)).value?.refDate,
    harga: harga,
    potret: ref.watch(potretSiangProvider(kode)).value ?? const [],
    hariIni: hariIni,
    status: status,
  );
});

/// ST9. Label yang dinyalakan saat app dibuka; `main` menimpanya. Awalnya
/// semua mati.
final labelAwalProvider = Provider<Set<LabelTerkuat>>((ref) => const {});

/// Penyimpan label; `main` menimpanya.
final simpanLabelProvider = Provider<void Function(Set<LabelTerkuat>)>(
  (ref) => (_) {},
);

class LabelNyalaNotifier extends Notifier<Set<LabelTerkuat>> {
  @override
  Set<LabelTerkuat> build() => ref.watch(labelAwalProvider);

  void ganti(LabelTerkuat l) {
    state = state.contains(l) ? ({...state}..remove(l)) : {...state, l};
    ref.read(simpanLabelProvider)(state);
  }
}

final labelNyalaProvider =
    NotifierProvider<LabelNyalaNotifier, Set<LabelTerkuat>>(
      LabelNyalaNotifier.new,
    );

/// Saham terkuat dari penutupan. Null bila bar belum 261 (ST1). Peringkat
/// yang belum terbaca = kosong: BUY tidak digambar (ST10).
final terkuatProvider = Provider.family<HasilSahamTerkuat?, String>((
  ref,
  kode,
) {
  final bar = ref.watch(barTutupProvider(kode));
  if (bar == null) return null;
  return hitungSahamTerkuat(
    bar,
    ref.watch(kekuatanHarianProvider(kode)).value ?? const {},
  );
});

/// HS13a, HS13b. SELL Saham terkuat yang lahir di bar hari ini.
final sellSementaraProvider = Provider.family<bool, String>((ref, kode) {
  final bar = ref.watch(barTutupProvider(kode));
  if (bar == null) return false;
  final (harga, status, hariIni) = ref.watch(
    siangProvider.select((s) => (s.harga[kode], s.status, s.hariIni)),
  );
  return sellTerkuatSementara(
    bar: bar,
    refDate: ref.watch(kesegaranProvider(kode)).value?.refDate,
    harga: harga,
    peringkat: ref.watch(kekuatanHarianProvider(kode)).value ?? const {},
    hariIni: hariIni,
    status: status,
  );
});

/// Hari pertama dan terakhir yang sedang tampil di chart Detail, supaya pita
/// "Keadaan per hari" selebar waktu yang sama (IN3).
typedef JendelaChart = ({String kode, DateTime awal, DateTime akhir});

class JendelaChartNotifier extends Notifier<JendelaChart?> {
  @override
  JendelaChart? build() => null;

  void lapor(JendelaChart j) {
    if (state != j) state = j;
  }
}

final jendelaChartProvider =
    NotifierProvider<JendelaChartNotifier, JendelaChart?>(
      JendelaChartNotifier.new,
    );
