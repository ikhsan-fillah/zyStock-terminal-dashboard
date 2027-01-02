/// Teks badge di ikon tab dock (UX1d). Murni Dart.
library;

/// Angka terbesar yang ditulis apa adanya; di atasnya "9+".
const int batasLencana = 9;

/// Teks badge untuk [jumlah]. Null (belum terbaca) dan 0 tidak menampilkan
/// badge; lebih dari [batasLencana] ditulis "9+".
String? teksLencana(int? jumlah) {
  if (jumlah == null || jumlah <= 0) return null;
  return jumlah > batasLencana ? '$batasLencana+' : '$jumlah';
}

/// Label pembaca layar tab [nama]; bila ada [jumlah] perlu keputusan,
/// jumlahnya ikut dibacakan (angka sebenarnya, bukan "9+").
String labelTab(String nama, int? jumlah) =>
    teksLencana(jumlah) == null ? nama : '$nama, $jumlah perlu keputusan';
