/// Aturan tampilan broker di HP (A7). Murni Dart. Angkanya sama dengan Detail
/// desktop; yang berbeda hanya satuan ringkas ("rb", "jt") dan jumlah baris.
library;

import '../../data/models/broker_models.dart';
import '../broker/mode_broker.dart';
import '../broker/grafik_net.dart';
import '../broker/sel_net.dart';
import '../broker/top5_kelompok.dart';
import '../format/format_angka.dart';
import '../format/format_tanggal.dart';
import 'tab_ihsg.dart' show teksRingkasHp;

/// Baris teratas per sisi di Broker summary HP.
const int barisTeratasHp = 5;

/// HB5. Pilihan rentang Net per hari dan bawaannya (USULAN).
const List<int> pilihanHariNetHp = [5, 15, 30];

/// HB5. Rentang bawaan (USULAN).
const int hariNetHpBawaan = 15;

/// Lima baris pertama tiap sisi untuk [mode], dalam urutan sumber
/// (`rank_in_side`), sama dengan baris teratas tabel desktop.
({List<BrokerRow> beli, List<BrokerRow> jual}) teratasBroker(
  BrokerRingkasan data,
  ModeBroker mode,
) => (
  beli: barisUntukMode(data.beli, mode).take(barisTeratasHp).toList(),
  jual: barisUntukMode(data.jual, mode).take(barisTeratasHp).toList(),
);

/// Net lot bertanda: "+12,3 rb", "−850", "0", atau "-".
String teksNetHp(double? net) {
  if (net == null || !net.isFinite) return teksKosong;
  final bulat = net.roundToDouble();
  if (bulat == 0) return '0';
  return bulat > 0 ? '+${teksRingkasHp(bulat)}' : teksRingkasHp(bulat);
}

/// Panjang batang 0 sampai 1 terhadap [terbesar]. Tanpa data atau nol: 0.
double bagianBatang(double? nilai, double terbesar) {
  if (nilai == null || !nilai.isFinite || terbesar <= 0) return 0;
  return (nilai.abs() / terbesar).clamp(0, 1).toDouble();
}

/// HB3. Satu balok Big player vs ritel. [tinggi] diukur dari garis nol.
typedef BalokNet = ({
  double? net,
  double tinggi,
  bool keAtas,
  bool angkaDiDalam,
});

/// Tinggi terkecil balok yang angkanya bukan nol, supaya tetap terlihat.
const double _balokTerkecil = 4;

/// HB3. Balok untuk tiap [net], satu skala: |net| terbesar setinggi
/// [tinggiMaks]. Net beli ke atas, net jual ke bawah. Tanpa data dan nol tidak
/// punya balok. Balok yang lebih pendek dari [tinggiAngka] menaruh angkanya di
/// luar.
List<BalokNet> susunBalokNet(
  List<double?> net, {
  required double tinggiMaks,
  required double tinggiAngka,
}) {
  var terbesar = 0.0;
  for (final n in net) {
    if (n != null && n.abs() > terbesar) terbesar = n.abs();
  }
  return [
    for (final n in net)
      () {
        var tinggi = 0.0;
        if (n != null && n != 0) {
          tinggi = n.abs() / terbesar * tinggiMaks;
          if (tinggi < _balokTerkecil) tinggi = _balokTerkecil;
        }
        return (
          net: n,
          tinggi: tinggi,
          keAtas: n == null || n >= 0,
          angkaDiDalam: tinggi > 0 && tinggi >= tinggiAngka,
        );
      }(),
  ];
}

/// HB3. Satu kalimat arah di atas balok. [hasil] null: rentang itu belum
/// punya tangkapan.
String kalimatArahBigRitel(HasilTop5? hasil, String rentang) {
  if (hasil == null) return 'Belum ada data $rentang.';
  if (hasil.kosong) return 'Lot broker belum terbaca.';
  String arah(KelompokBroker k) => switch (hasil.netAda(k)) {
    null => teksKosong,
    > 0 => 'net beli',
    < 0 => 'net jual',
    _ => 'net 0',
  };
  return 'Big player ${arah(KelompokBroker.big)}, '
      'ritel ${arah(KelompokBroker.ritel)}.';
}

/// HB4. Kalimat saat broker terbaca belum semua; null bila sudah semua atau
/// jumlahnya tidak diketahui.
String? kalimatBrokerSebagian(int? terbaca, int? total) =>
    terbaca == null || total == null || terbaca >= total
    ? null
    : 'Baru $terbaca dari $total broker terbaca, angkanya bisa berubah.';

const List<String> _hariPenuh = [
  'Senin', 'Selasa', 'Rabu', 'Kamis', 'Jumat', 'Sabtu', 'Minggu', //
];

/// "Rabu, 23 Des 2026".
String tanggalPanjangHp(DateTime t) =>
    '${_hariPenuh[t.weekday - 1]}, ${formatTanggal(t)}';

/// HB5. Empat grafik net per hari, urut dari atas. Kolom yang dibaca sama
/// dengan desktop; persen kelompok tidak ikut janggal (USULAN, angka server
/// belum divalidasi).
enum SeriNetHp {
  /// Net semua broker, lot.
  semua('Semua broker', persen: false),

  /// Net broker asing, lot.
  asing('Asing', persen: false),

  /// Net kelompok BIG, persen dari transaksi.
  big('Big player', persen: true),

  /// Net kelompok RITEL, persen dari transaksi.
  ritel('Ritel', persen: true);

  const SeriNetHp(this.judul, {required this.persen});

  /// Judul grafik.
  final String judul;

  /// Apakah nilainya persen.
  final bool persen;

  /// Satuan di samping judul.
  String get satuan => persen ? '% transaksi' : 'lot';

  /// Kolom yang dibaca dan kapan harinya janggal.
  GrafikNet get grafik => switch (this) {
    semua => (nilai: (d) => d.netSemuaLot, janggal: (d) => d.janggal),
    asing => (nilai: (d) => d.netAsingLot, janggal: (d) => d.asingJanggal),
    big => (nilai: (d) => d.netBigPct, janggal: (_) => false),
    ritel => (nilai: (d) => d.netRitelPct, janggal: (_) => false),
  };
}

/// HB8. Penanda satu hari pada satu grafik.
enum TandaNetHp {
  /// Tidak ada data hari itu.
  bolong,

  /// Tidak dihitung.
  janggal,

  /// Tetap dihitung, tetapi perlu dicek.
  perluCek,
}

/// HB8. Penanda hari [s] pada [seri]; null bila tidak ada.
TandaNetHp? tandaNetHp(SelNet s, SeriNetHp seri) {
  final d = s.data;
  if (d == null) return TandaNetHp.bolong;
  if (selJanggal(s, seri.grafik.janggal)) return TandaNetHp.janggal;
  return !d.lengkap && seri.grafik.nilai(d) != null
      ? TandaNetHp.perluCek
      : null;
}

/// HB8. Nilai hari terpilih. Bolong dan janggal ditulis katanya, tidak pernah
/// 0; kolom kosong "-".
String teksNilaiNetHp(SelNet? s, SeriNetHp seri) {
  if (s == null) return teksKosong;
  switch (tandaNetHp(s, seri)) {
    case TandaNetHp.bolong:
      return 'bolong';
    case TandaNetHp.janggal:
      return 'janggal';
    case TandaNetHp.perluCek || null:
      final v = nilaiSelNet(s, seri.grafik);
      if (v == null) return teksKosong;
      if (!seri.persen) return formatTanda(v, 0);
      final bulat = (v * 10).round() / 10;
      return bulat == 0 ? '0%' : '${formatTanda(bulat, 1)}%';
  }
}

/// HB9. Kalimat pembaca layar grafik [seri] pada hari terpilih [s].
String labelGrafikNetHp(SelNet s, SeriNetHp seri) {
  final tanda = tandaNetHp(s, seri);
  final isi = switch (tanda) {
    TandaNetHp.bolong => 'bolong',
    TandaNetHp.janggal => 'janggal, tidak dihitung',
    _ when nilaiSelNet(s, seri.grafik) == null => 'tidak ada data',
    _ =>
      '${teksNilaiNetHp(s, seri)}${seri.persen ? '' : ' lot'}'
          '${tanda == TandaNetHp.perluCek ? ', perlu cek' : ''}',
  };
  return 'Grafik ${seri.judul}, ${tanggalPanjangHp(s.tanggal)}: $isi';
}

/// HB7. Kalimat skala di bawah grafik. Skala 0 (tidak ada angka selain nol)
/// ditulis "-".
String teksSkalaNetHp(double lot, double persen) {
  String angka(double v, String akhiran) {
    if (v <= 0) return teksKosong;
    final digit = v == v.roundToDouble()
        ? 0
        : (v * 10 == (v * 10).roundToDouble() ? 1 : 2);
    return '±${formatDesimal(v, digit)}$akhiran';
  }

  return 'Skala lot sama untuk dua grafik pertama (${angka(lot, '')}), skala '
      'persen sama untuk dua berikutnya (${angka(persen, '%')}).';
}
