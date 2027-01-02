import '../../../core/format/format_angka.dart';
import '../../../core/format/format_tanggal.dart';
import '../../../core/format/perubahan.dart';
import '../../../core/pemindai/jenuh_bawah.dart' show KondisiJenuh;
import '../../../ui/komponen/penanda_jenuh.dart';
import '../../../ui/komponen/zy_change_text.dart';
import 'data_chart.dart';

/// Isi tooltip hover satu bar: tanggal, B/T/R/P, volume lot, dan perubahan
/// dengan ▲▼ serta tanda. Angka tidak bergantung pada warna.
class IsiTooltip {
  /// Membuat isi tooltip.
  const IsiTooltip({
    required this.tanggal,
    required this.barisHarga,
    required this.volume,
    required this.arah,
    required this.perubahan,
    this.jenuh,
  });

  /// Menyusun isi untuk bar ke-[indeks] pada [data]. Nilai kosong ditulis "-".
  factory IsiTooltip.dari(DataChart data, int indeks, {KondisiJenuh? kondisi}) {
    final b = data.bar[indeks];
    String h(double? v) => formatHargaKode(data.kode, v);
    final persen = bulatkanUntukTampil(data.perubahanPersen(indeks), 2);
    final arah = ZyArah.dari(persen);
    return IsiTooltip(
      tanggal: formatTanggalHari(b.tradeDate),
      barisHarga: [
        'B ${h(b.open)}   T ${h(b.high)}',
        'R ${h(b.low)}   P ${h(b.close)}',
      ],
      volume: 'Vol ${formatVolumeLot(data.kode, b.volume)} lot',
      arah: arah,
      perubahan: teksPerubahan(arah, persen),
      jenuh: kondisi == null ? null : '${kondisi.simbol} ${kondisi.kata}',
    );
  }

  /// "Sel 17 Nov 2026".
  final String tanggal;

  /// Dua baris: "B … T …" dan "R … P …".
  final List<String> barisHarga;

  /// "Vol 12.345 lot".
  final String volume;

  /// Arah perubahan terhadap tutup sebelumnya.
  final ZyArah arah;

  /// "▲ +0,25%", "▼ −0,80%", "◆ 0,00%", atau "-".
  final String perubahan;

  /// JB10. "◇ Pantau" pada bar berkondisi (chart Detail), selain itu null.
  final String? jenuh;

  /// Semua baris berurutan; perubahan selalu paling bawah.
  List<String> get semuaBaris => [
    tanggal,
    ...barisHarga,
    volume,
    ?jenuh,
    perubahan,
  ];
}

/// Teks perubahan persen: simbol arah, tanda, lalu besaran. "-" bila kosong.
String teksPerubahan(ZyArah arah, double? persen) {
  if (arah == ZyArah.kosong || persen == null) return teksKosong;
  final besaran = '${formatDesimal(persen.abs(), 2)}%';
  return arah == ZyArah.nol
      ? '${arah.simbol} $besaran'
      : '${arah.simbol} ${arah.tanda}$besaran';
}
