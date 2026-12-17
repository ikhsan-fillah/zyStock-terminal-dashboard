/// Aturan tampilan broker di HP (A7). Murni Dart. Angkanya sama dengan Detail
/// desktop; yang berbeda hanya satuan ringkas ("rb", "jt") dan jumlah baris.
library;

import '../../data/models/broker_models.dart';
import '../broker/mode_broker.dart';
import '../broker/sel_net.dart';
import '../format/format_angka.dart';
import '../format/format_tanggal.dart';
import 'tab_ihsg.dart' show teksRingkasHp;

/// Baris teratas per sisi di Broker summary HP.
const int barisTeratasHp = 5;

/// Hari bursa pada grafik net per hari (artboard 3).
const int hariNetHp = 5;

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

const List<String> _hari = ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'];

/// "Sel 17".
String labelHariNet(DateTime t) => '${_hari[t.weekday - 1]} ${t.day}';

/// Ringkasan grafik untuk pembaca layar. Hari bolong dan janggal disebut,
/// tidak diisi 0.
String ringkasanNetHarian(
  List<SelNet> sel, {
  required String judul,
  required double? Function(NetHarianBroker) nilai,
  required bool Function(NetHarianBroker) janggal,
}) {
  final bagian = [
    for (final s in sel)
      () {
        final tanggal = '${s.tanggal.day} ${namaBulanSingkat(s.tanggal.month)}';
        final d = s.data;
        if (d == null) return '$tanggal bolong';
        if (janggal(d)) return '$tanggal janggal, tidak dihitung';
        final v = nilai(d);
        final cek = d.lengkap ? '' : ', perlu cek';
        return v == null
            ? '$tanggal tidak ada data'
            : '$tanggal ${teksNetHp(v)} lot$cek';
      }(),
  ];
  return '$judul: ${bagian.join('; ')}';
}
