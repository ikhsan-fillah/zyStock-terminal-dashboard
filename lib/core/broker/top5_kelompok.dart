/// Big player vs ritel: net top 5 per kelompok, dan net semua per hari (N6).
/// Tanpa Flutter.
///
/// Definisi net (K2, PUTUSAN Ikhsan 22 Nov 2026): aplikasi menjumlahkan lot
/// dari baris ringkasan broker (`broker_summary_row`), bukan memakai rumus
/// Python. Di tabel itu sisi `buy` adalah broker net beli dan sisi `sell`
/// broker net jual, sehingga lot satu baris adalah net broker itu.
library;

/// Peringatan bila ringkasan broker hanya sebagian terbaca.
const String peringatanSebagian =
    'Broker yang terbaca belum semua: urutan top 5 bisa berubah.';

/// Kelompok broker pada bar chart.
enum KelompokBroker {
  /// Broker berkelompok big player.
  big('BIG'),

  /// Broker berkelompok ritel.
  ritel('RITEL'),

  /// Broker yang belum diklasifikasi.
  belum('BELUM');

  const KelompokBroker(this.label);

  /// Label tampilan.
  final String label;
}

/// Satu baris broker pada satu sisi: kode dan lot (null = tidak terbaca).
typedef BarisNet = ({String kode, double? lot});

/// Hasil net top 5.
class HasilTop5 {
  /// Membuat hasil.
  const HasilTop5({
    required this.netPerKelompok,
    required this.beliPerKelompok,
    required this.jualPerKelompok,
    required this.totalBeli,
    required this.totalJual,
    required this.jumlahBeli,
    required this.jumlahJual,
  });

  /// Net lot per kelompok: jumlah top 5 beli dikurangi jumlah top 5 jual.
  /// Selalu memuat ketiga kelompok; kelompok tanpa broker di top 5 bernilai 0
  /// (nol sungguhan: broker kelompok itu memang tidak ada di top 5).
  final Map<KelompokBroker, double> netPerKelompok;

  /// Kode broker top 5 beli per kelompok, urut lot menurun.
  final Map<KelompokBroker, List<String>> beliPerKelompok;

  /// Kode broker top 5 jual per kelompok, urut lot menurun.
  final Map<KelompokBroker, List<String>> jualPerKelompok;

  /// Jumlah lot top 5 beli.
  final double totalBeli;

  /// Jumlah lot top 5 jual (positif).
  final double totalJual;

  /// Banyaknya broker yang masuk top 5 beli dan jual (paling banyak [n]).
  final int jumlahBeli, jumlahJual;

  /// Net kelompok [k] dalam lot bulat, atau null bila tidak ada broker kelompok
  /// itu di top 5 (ditulis "-", bukan 0). Aturan yang sama dengan kesimpulan di
  /// Detail desktop.
  double? netAda(KelompokBroker k) =>
      beliPerKelompok[k]!.isEmpty && jualPerKelompok[k]!.isEmpty
      ? null
      : netPerKelompok[k]!.roundToDouble();

  /// Tidak ada baris yang bisa dihitung (tampilan kosong, bukan nol).
  bool get kosong => jumlahBeli == 0 && jumlahJual == 0;
}

/// Menghitung net top [n] per kelompok. Baris tanpa lot dilewati (tidak
/// diperlakukan sebagai 0). [grup] memetakan kode broker ke kelompok; kode yang
/// tidak ada di peta masuk [KelompokBroker.belum].
HasilTop5 hitungTop5({
  required List<BarisNet> beli,
  required List<BarisNet> jual,
  required Map<String, KelompokBroker> grup,
  int n = 5,
}) {
  List<BarisNet> atas(List<BarisNet> baris) {
    final ada =
        [
          for (final b in baris)
            if (b.lot != null && b.lot!.isFinite) b,
        ]..sort((a, b) {
          final c = b.lot!.compareTo(a.lot!);
          return c != 0 ? c : a.kode.compareTo(b.kode);
        });
    return ada.length > n ? ada.sublist(0, n) : ada;
  }

  KelompokBroker kel(String kode) => grup[kode] ?? KelompokBroker.belum;

  final b5 = atas(beli);
  final j5 = atas(jual);
  final net = {for (final k in KelompokBroker.values) k: 0.0};
  final bl = {for (final k in KelompokBroker.values) k: <String>[]};
  final jl = {for (final k in KelompokBroker.values) k: <String>[]};
  var totalB = 0.0, totalJ = 0.0;
  for (final b in b5) {
    net[kel(b.kode)] = net[kel(b.kode)]! + b.lot!;
    bl[kel(b.kode)]!.add(b.kode);
    totalB += b.lot!;
  }
  for (final b in j5) {
    net[kel(b.kode)] = net[kel(b.kode)]! - b.lot!;
    jl[kel(b.kode)]!.add(b.kode);
    totalJ += b.lot!;
  }
  return HasilTop5(
    netPerKelompok: net,
    beliPerKelompok: bl,
    jualPerKelompok: jl,
    totalBeli: totalB,
    totalJual: totalJ,
    jumlahBeli: b5.length,
    jumlahJual: j5.length,
  );
}

/// Net semua broker satu hari: jumlah lot sisi beli dikurangi sisi jual.
/// Null bila tidak ada baris sama sekali atau ada lot yang tidak terbaca
/// (jumlahnya tidak bisa dipercaya; ditulis "-", bukan 0).
double? netSemuaLot(List<BarisNet> beli, List<BarisNet> jual) {
  if (beli.isEmpty && jual.isEmpty) return null;
  var total = 0.0;
  for (final b in beli) {
    final l = b.lot;
    if (l == null || !l.isFinite) return null;
    total += l;
  }
  for (final b in jual) {
    final l = b.lot;
    if (l == null || !l.isFinite) return null;
    total -= l;
  }
  return total;
}
