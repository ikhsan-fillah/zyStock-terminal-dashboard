/// Broker flow: peringkat dan pilihan garis (D2). Murni Dart. USULAN sesuai
/// `docs/fase2/implementasi-tab-broker-2026-11-25.md` bagian 5.4 dan 5.5.
library;

import '../top5_kelompok.dart' show KelompokBroker;
import 'seri_flow.dart';

/// Garis terbanyak di chart.
const int maksGaris = 8;

/// Banyak warna pada palet garis broker.
const int jumlahWarnaBroker = 8;

/// Pesan bila garis sudah penuh.
const String pesanGarisPenuh = 'Maksimal 8 garis. Hapus satu dulu.';

/// Satu broker beserta net rentangnya.
typedef NetBrokerRentang = ({String kode, double net});

/// Broker net beli dan net jual pada rentang. Broker bernet tepat 0 tidak masuk
/// keduanya (belum diputuskan, PERLU DICEK).
class PeringkatFlow {
  /// Membuat peringkat.
  const PeringkatFlow({required this.akumulasi, required this.distribusi});

  /// Net beli, dari yang terbesar.
  final List<NetBrokerRentang> akumulasi;

  /// Net jual, dari yang paling negatif.
  final List<NetBrokerRentang> distribusi;
}

/// Menyusun peringkat dari [seri]. Angka sama diurut menurut kode.
PeringkatFlow peringkatFlow(SeriBrokerFlow seri) {
  final semua = <NetBrokerRentang>[
    for (final kode in seri.kodeBroker)
      (kode: kode, net: netRentang(seri.netBroker(kode)) ?? 0),
  ];
  int urutKode(NetBrokerRentang a, NetBrokerRentang b) =>
      a.kode.compareTo(b.kode);
  final beli = [
    for (final b in semua)
      if (b.net > 0) b,
  ]..sort((a, b) {
    final c = b.net.compareTo(a.net);
    return c != 0 ? c : urutKode(a, b);
  });
  final jual = [
    for (final b in semua)
      if (b.net < 0) b,
  ]..sort((a, b) {
    final c = a.net.compareTo(b.net);
    return c != 0 ? c : urutKode(a, b);
  });
  return PeringkatFlow(akumulasi: beli, distribusi: jual);
}

/// Satu garis terpilih: kelompok atau broker.
class GarisFlow {
  const GarisFlow._({
    required this.kunci,
    required this.nama,
    this.kelompok,
    this.kode,
    this.warna,
  });

  /// Garis kelompok Big atau Ritel (warnanya tetap). [KelompokBroker.belum]
  /// tidak pernah menjadi garis.
  factory GarisFlow.kelompok(KelompokBroker k) {
    assert(k != KelompokBroker.belum, 'belum diklasifikasi bukan garis');
    return GarisFlow._(
      kunci: kunciKelompok(k),
      nama: k == KelompokBroker.big ? 'Big' : 'Ritel',
      kelompok: k,
    );
  }

  /// Garis satu broker dengan [warna] = indeks palet.
  factory GarisFlow.broker(String kode, int warna) => GarisFlow._(
    kunci: kunciBroker(kode),
    nama: kode,
    kode: kode,
    warna: warna,
  );

  /// Kunci kelompok: `G:big` atau `G:rit`.
  static String kunciKelompok(KelompokBroker k) =>
      k == KelompokBroker.big ? 'G:big' : 'G:rit';

  /// Kunci broker: `B:<kode>`.
  static String kunciBroker(String kode) => 'B:$kode';

  /// Pengenal unik garis.
  final String kunci;

  /// Nama pada chip: `Big`, `Ritel`, atau kode broker.
  final String nama;

  /// Kelompok, null untuk garis broker.
  final KelompokBroker? kelompok;

  /// Kode broker, null untuk garis kelompok.
  final String? kode;

  /// Indeks palet broker (0 sampai [jumlahWarnaBroker] - 1); null untuk
  /// kelompok.
  final int? warna;

  /// Net harian garis ini pada [seri].
  List<double?> netHarian(SeriBrokerFlow seri) => kelompok != null
      ? seri.netKelompok(kelompok!)
      : seri.netBroker(kode!);

  @override
  bool operator ==(Object other) =>
      other is GarisFlow && other.kunci == kunci && other.warna == warna;

  @override
  int get hashCode => Object.hash(kunci, warna);
}

/// Garis terpilih, urut penambahan. Tidak berubah di tempat.
class PilihanFlow {
  /// Membuat pilihan.
  const PilihanFlow([this.garis = const []]);

  /// Bawaan: Big, Ritel, 3 broker net beli terbesar, 2 net jual terbesar. Bila
  /// brokernya kurang, yang ada saja (tidak diisi broker lain).
  factory PilihanFlow.bawaan(SeriBrokerFlow seri) {
    final p = peringkatFlow(seri);
    final broker = [
      for (final b in p.akumulasi.take(3)) b.kode,
      for (final b in p.distribusi.take(2)) b.kode,
    ];
    return PilihanFlow([
      GarisFlow.kelompok(KelompokBroker.big),
      GarisFlow.kelompok(KelompokBroker.ritel),
      for (var i = 0; i < broker.length; i++) GarisFlow.broker(broker[i], i),
    ]);
  }

  /// Garis terpilih.
  final List<GarisFlow> garis;

  /// Apakah garis sudah [maksGaris].
  bool get penuh => garis.length >= maksGaris;

  /// Apakah garis [kunci] terpilih.
  bool memuat(String kunci) => garis.any((g) => g.kunci == kunci);

  /// Pilihan tanpa garis [kunci]; warnanya ikut dilepas.
  PilihanFlow hapus(String kunci) => PilihanFlow([
    for (final g in garis)
      if (g.kunci != kunci) g,
  ]);

  /// Menambah garis [kunci] (`G:big`, `G:rit`, `B:<kode>`) bila belum ada,
  /// menghapusnya bila sudah ada. Saat penuh, penambahan ditolak: pilihan tetap
  /// dan `ditolak` true.
  ({PilihanFlow pilihan, bool ditolak}) alih(String kunci) {
    if (memuat(kunci)) return (pilihan: hapus(kunci), ditolak: false);
    if (penuh) return (pilihan: this, ditolak: true);
    final GarisFlow baru;
    if (kunci == GarisFlow.kunciKelompok(KelompokBroker.big)) {
      baru = GarisFlow.kelompok(KelompokBroker.big);
    } else if (kunci == GarisFlow.kunciKelompok(KelompokBroker.ritel)) {
      baru = GarisFlow.kelompok(KelompokBroker.ritel);
    } else {
      baru = GarisFlow.broker(kunci.substring(2), _warnaBebas());
    }
    return (pilihan: PilihanFlow([...garis, baru]), ditolak: false);
  }

  /// Indeks palet bebas terkecil. Selalu ada, karena [maksGaris] tidak melebihi
  /// [jumlahWarnaBroker].
  int _warnaBebas() {
    final dipakai = {for (final g in garis) ?g.warna};
    var i = 0;
    while (dipakai.contains(i)) {
      i++;
    }
    return i;
  }
}
