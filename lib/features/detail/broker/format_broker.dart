import '../../../core/broker/keadaan_broker.dart';
import '../../../core/format/format_angka.dart';
import '../../../core/format/format_tanggal.dart';
import '../../../core/idx/kode_saham.dart';
import '../../../data/models/broker_models.dart';
import '../../../ui/komponen/zy_change_text.dart';

export '../../../core/format/format_ringkas.dart' show teksRingkas;

/// Mode tabel broker: semua broker atau hanya broker asing.
enum ModeBroker {
  /// Semua broker.
  semua('Semua broker'),

  /// Hanya broker asing.
  asing('Asing');

  const ModeBroker(this.label);

  /// Label tombol toggle.
  final String label;
}

/// Lot tanpa tanda ("1.234"); null menjadi "-" (bukan 0).
String teksLot(double? lot) =>
    lot == null ? teksKosong : formatInt(lot.round());

/// Net lot bertanda dengan ▲ ▼ ◆ (warna bukan satu-satunya penanda):
/// "▲ +1.234", "▼ −1.234", "◆ 0", atau "-".
String teksNetLot(double? net) {
  if (net == null) return teksKosong;
  final bulat = net.round();
  final arah = ZyArah.dari(bulat);
  final besaran = formatInt(bulat.abs());
  return switch (arah) {
    ZyArah.naik => '${arah.simbol} +$besaran',
    ZyArah.turun => '${arah.simbol} −$besaran',
    ZyArah.nol || ZyArah.kosong => '${ZyArah.nol.simbol} $besaran',
  };
}

/// Arah net lot (untuk warna).
ZyArah arahNet(double? net) => ZyArah.dari(net?.round());

/// Tag kelengkapan: "7/10 broker terbaca", atau "-" bila tidak diketahui.
/// Tiga cek kualitas ini USULAN (belum diputuskan Ikhsan).
String tagKelengkapan(KualitasBroker k) {
  if (k.brokerTerbaca == null || k.brokerTotal == null) {
    return 'Kelengkapan broker: $teksKosong';
  }
  return '${formatInt(k.brokerTerbaca)}/${formatInt(k.brokerTotal)} broker terbaca';
}

/// Tag rekonsiliasi: "Total beli = total jual ✓", "Selisih beli–jual 2,1%",
/// atau keterangan bahwa cek belum bisa dilakukan.
String tagRekonsiliasi(KualitasBroker k) {
  final s = k.selisihBeliJualPersen;
  if (s == null) return 'Total beli = total jual: belum bisa dicek';
  if (s == 0) return 'Total beli = total jual ✓';
  return 'Selisih beli–jual ${formatDesimal(s.abs(), 1)}%';
}

/// Tag net asing: "Net asing terbaca" atau "Net asing belum ada".
String tagAsing(KualitasBroker k) =>
    k.netAsingTerbaca == true ? 'Net asing terbaca' : 'Net asing belum ada';

/// Baris tabel yang tampil untuk [mode]: semua baris, atau hanya yang
/// `asing == true`. Penanda asing yang tidak diketahui (null) tidak dianggap
/// asing, jadi tidak ikut mode Asing.
List<BrokerRow> barisUntukMode(List<BrokerRow> baris, ModeBroker mode) =>
    mode == ModeBroker.semua
        ? baris
        : [for (final b in baris) if (b.asing == true) b];

/// Apakah [data] punya penanda asing sama sekali (minimal satu baris
/// `asing != null`).
bool punyaPenandaAsing(BrokerRingkasan data) =>
    [...data.beli, ...data.jual].any((b) => b.asing != null);

/// Keterangan di bawah panel menurut [keadaan].
String keteranganBroker(
  KeadaanBroker keadaan, {
  required String kode,
  bool? brokerCollect,
  int hariTertinggal = 0,
  DateTime? tanggalData,
}) {
  final nama = labelKode(kode);
  switch (keadaan) {
    case KeadaanBroker.lengkap:
      return 'Data broker ${formatTanggal(tanggalData)}. Net semua dan net '
          'asing adalah hasil fungsi Python milik Ikhsan; aplikasi hanya '
          'menampilkan, tidak menghitung ulang.';
    case KeadaanBroker.sebagian:
      return 'Sebagian broker belum terbaca; barisnya ditulis "-", bukan 0. '
          'Hari yang tidak lengkap digambar sebagai batang kosong.';
    case KeadaanBroker.basi:
      return 'Data broker tertinggal ${formatInt(hariTertinggal)} hari bursa '
          '(${formatTanggal(tanggalData)}); tampilan diredupkan.';
    case KeadaanBroker.kosong:
      return 'Koleksi dimulai ulang 18 Nov 2026. Data broker $nama belum '
          'masuk, jadi semua nilai ditulis "-".'
          '${brokerCollect == null ? ' Penanda watchlist broker (kolom '
              'broker_collect) belum ada di database, jadi belum bisa '
              'dibedakan dari saham yang memang tidak dikoleksi '
              '(docs/permintaan-skema.md B5).' : ''}';
    case KeadaanBroker.bukanWatchlist:
      return isIndeks(kode)
          ? '$nama adalah indeks dan tidak punya data broker. Kolom ditulis "-".'
          : 'Saham ini tidak ada di watchlist broker, jadi tidak dikumpulkan '
              'datanya. Kolom ditulis "-". Tampilan sengaja sama dengan '
              'saham lain.';
  }
}
