import '../../../core/broker/keadaan_broker.dart';
import '../../../core/format/format_angka.dart';
import '../../../core/format/format_tanggal.dart';
import '../../../core/idx/kode_saham.dart';
import '../../../data/models/broker_models.dart';
import '../../../ui/komponen/zy_change_text.dart';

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

/// Tag mutu batch dari server: null bila `ok` atau tidak diketahui, selain
/// itu "Perlu dicek: alasan" / "Janggal: alasan".
String? tagMutu(KualitasBroker k) => switch (k.mutu) {
      'perlu_cek' => 'Perlu dicek: ${k.catatanMutu ?? teksKosong}',
      'janggal' => 'Janggal: ${k.catatanMutu ?? teksKosong}',
      _ => null,
    };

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

/// Baris satu sisi yang tampil untuk [mode]. Data live memakai bacaan
/// investor Foreign (`beliAsing`/`jualAsing`) untuk mode Asing; data tanpa
/// bacaan itu memakai penanda `asing` per baris ([barisUntukMode]).
List<BrokerRow> barisSisi(BrokerRingkasan data, SisiBroker sisi, ModeBroker mode) {
  final beli = sisi == SisiBroker.beli;
  if (mode == ModeBroker.asing) {
    final asing = beli ? data.beliAsing : data.jualAsing;
    if (asing != null) return asing;
  }
  return barisUntukMode(beli ? data.beli : data.jual, mode);
}

/// Apakah mode Asing bisa dipilah: ada bacaan Foreign, atau ada penanda per
/// baris.
bool bisaMemilahAsing(BrokerRingkasan data) =>
    data.beliAsing != null || data.jualAsing != null || punyaPenandaAsing(data);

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
      return 'Data broker ${formatTanggal(tanggalData)} dari terminal Stockbit '
          '(Net, Regular). Net semua dan net asing adalah Net Volume di kotak '
          'ringkasan terminal; Asing = filter Foreign terminal, bukan '
          'klasifikasi broker. Aplikasi hanya menampilkan.';
    case KeadaanBroker.sebagian:
      return 'Sebagian broker belum terbaca; barisnya ditulis "-", bukan 0. '
          'Hari yang tidak lengkap digambar sebagai batang kosong.';
    case KeadaanBroker.basi:
      return 'Data broker tertinggal ${formatInt(hariTertinggal)} hari bursa '
          '(${formatTanggal(tanggalData)}); tampilan diredupkan.';
    case KeadaanBroker.kosong:
      return 'Data broker $nama belum masuk (pengambilan harian setelah '
          'bursa tutup), jadi semua nilai ditulis "-".'
          '${brokerCollect == null ? ' Penanda watchlist broker (kolom '
              'broker_collect) tidak terbaca, jadi belum bisa dibedakan dari '
              'saham yang memang tidak dikoleksi.' : ''}';
    case KeadaanBroker.bukanWatchlist:
      return isIndeks(kode)
          ? '$nama adalah indeks dan tidak punya data broker. Kolom ditulis "-".'
          : 'Saham ini tidak ada di watchlist broker, jadi tidak dikumpulkan '
              'datanya. Kolom ditulis "-". Tampilan sengaja sama dengan '
              'saham lain.';
  }
}
