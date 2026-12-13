/// Kalimat ringkasan malam untuk layar dan notifikasi. Murni Dart.
///
/// Teks memakai tanggal data ("data Jum, 5 Des"), bukan "hari ini", dan tidak
/// memuat token atau rincian broker.
library;

import '../format/format_angka.dart';
import '../format/format_tanggal.dart';
import '../status/freshness_status.dart';
import '../swing/status_sentuh.dart';
import 'ringkasan_malam.dart';

/// "Jum, 5 Des".
String tanggalData(DateTime t) =>
    '${namaHariSingkat(t)}, ${t.day} ${namaBulanSingkat(t.month)}';

/// Harga atau level: bulat tanpa desimal, selain itu dua desimal.
String teksHarga(double? v) {
  if (v == null || !v.isFinite) return teksKosong;
  return v == v.roundToDouble() ? formatInt(v) : formatDesimal(v, 2);
}

/// Nama pendek status untuk label ("Menunggu", "Batal", "TP1").
String namaStatusPendek(StatusSentuh? s) => switch (s) {
  StatusSentuh.menungguEntry => 'Menunggu',
  StatusSentuh.entryTersentuh => 'Entry',
  StatusSentuh.tp1Tersentuh => 'TP1',
  StatusSentuh.tp2Tersentuh => 'TP2',
  StatusSentuh.slTersentuh => 'SL',
  StatusSentuh.terlewat => 'Terlewat',
  StatusSentuh.batalSebelumEntry => 'Batal',
  StatusSentuh.ambigu => 'Ambigu',
  StatusSentuh.kedaluwarsa => 'Kedaluwarsa',
  StatusSentuh.tidakDikenal || null => teksKosong,
};

String _statusKalimat(StatusSentuh? s) => switch (s) {
  StatusSentuh.menungguEntry => 'menunggu entry',
  StatusSentuh.entryTersentuh => 'masuk zona entry',
  StatusSentuh.tp1Tersentuh => 'menyentuh TP1',
  StatusSentuh.tp2Tersentuh => 'menyentuh TP2',
  StatusSentuh.slTersentuh => 'menyentuh SL',
  StatusSentuh.terlewat => 'terlewat',
  StatusSentuh.batalSebelumEntry => 'batal',
  StatusSentuh.ambigu => 'ambigu',
  StatusSentuh.kedaluwarsa => 'kedaluwarsa',
  StatusSentuh.tidakDikenal || null => 'berubah',
};

/// "9.250, tinggal 1,6% ke TP1 9.400". Tanpa harga: "mendekati level".
String kalimatMendekati(ButirRingkasan b) {
  final persen = b.persen;
  if (persen == null || b.level == null) return 'mendekati level';
  return '${teksHarga(b.tutup)}, tinggal ${formatDesimal(persen, 1)}% ke '
      '${b.level} ${teksHarga(b.nilaiLevel)}';
}

/// "BIG kini konsisten distribusi".
String kalimatBroker(ButirRingkasan b) =>
    '${b.kelompok} kini konsisten '
    '${b.arah == ArahKelompok.akum ? 'akumulasi' : 'distribusi'}';

/// Potongan singkat per saham, mis. "MMIX batal", "BBCA 1,6% ke TP1", atau
/// "CUAN perhatian baru". Soal level lebih dulu; perhatian satu potongan per
/// saham, rinciannya ada di teks lengkap.
List<String> potonganHal(RingkasanMalam r) => [
  ..._potonganLevel(r),
  for (final kode in {
    for (final b
        in r.bagian[BagianRingkasan.perhatian] ?? const <ButirRingkasan>[])
      b.kode,
  })
    '$kode perhatian baru',
];

/// Potongan soal level swing: status, mendekati, dan akan kedaluwarsa.
List<String> _potonganLevel(RingkasanMalam r) => [
  for (final b in r.bagian[BagianRingkasan.status] ?? const <ButirRingkasan>[])
    '${b.kode} ${_statusKalimat(b.ke)}',
  for (final b
      in r.bagian[BagianRingkasan.mendekati] ?? const <ButirRingkasan>[])
    b.persen == null || b.level == null
        ? '${b.kode} mendekati level'
        : '${b.kode} ${formatDesimal(b.persen!, 1)}% ke ${b.level}',
  for (final b
      in r.bagian[BagianRingkasan.kedaluwarsaBesok] ?? const <ButirRingkasan>[])
    '${b.kode} akan kedaluwarsa',
];

/// Kalimat kesegaran harga, mis. "Data harga segar".
String _kalimatHarga(KesegaranRingkasan k) => switch (k.harga) {
  FreshnessStatus.segar => 'Data harga segar',
  FreshnessStatus.sebagian => 'Data harga sebagian',
  FreshnessStatus.basi => 'Data harga basi',
  FreshnessStatus.kosong => 'Data harga kosong',
  FreshnessStatus.dimatikan => 'Data harga dimatikan',
};

/// "Broker 7 dari 10", atau null bila tidak ada saham B.
String? kalimatBrokerMasuk(KesegaranRingkasan k) => k.brokerTotal == 0
    ? null
    : 'Broker ${k.brokerMasuk ?? teksKosong} dari ${k.brokerTotal}';

/// Yang belum masuk untuk tanggal data, atau null bila lengkap.
String? kalimatBelumMasuk(RingkasanMalam r) {
  final k = r.kesegaran;
  final belum = [
    if (k.hargaBelumLengkap) 'harga',
    if (k.statusBelumLengkap) 'status swing',
    if (k.brokerTotal > 0 && (k.brokerMasuk ?? 0) < k.brokerTotal) 'broker',
    if (!k.angkaMasuk) 'angka harian',
  ];
  if (belum.isEmpty) return null;
  return 'Data ${tanggalData(r.tanggal)} belum lengkap: ${belum.join(', ')}';
}

/// Judul pendek: "3 hal perlu dilihat", dst.
String judulRingkasan(RingkasanMalam r) {
  final k = r.kesegaran;
  final statusKosong =
      r.bagian.containsKey(BagianRingkasan.status) &&
      r.bagian[BagianRingkasan.status] == null;
  if (r.jumlahHal > 0) return '${r.jumlahHal} hal perlu dilihat';
  if (!k.ihsgMasuk || k.statusSwing == FreshnessStatus.basi) {
    return 'Data ${tanggalData(r.tanggal)} belum masuk';
  }
  if (statusKosong && k.statusSwing == FreshnessStatus.sebagian) {
    return 'Status swing belum lengkap';
  }
  // Ringkasan pertama belum punya pembanding.
  if (statusKosong) return 'Ringkasan pertama';
  // Saklar status mati: perubahan tidak dinilai, jangan disebut "tidak ada".
  if (!r.bagian.containsKey(BagianRingkasan.status)) {
    // USULAN: baris singkat notifikasi menyebut perhatian baru, jadi judulnya
    // tidak boleh berkata tidak ada hal baru.
    final adaPerhatian =
        r.bagian[BagianRingkasan.perhatian]?.isNotEmpty ?? false;
    return adaPerhatian ? 'Perhatian baru' : 'Tidak ada hal baru';
  }
  return 'Tidak ada perubahan status';
}

/// Kalimat pengantar di kartu utama.
String pengantarRingkasan(RingkasanMalam r) {
  String hitung(BagianRingkasan b, String akhir) {
    final n = r.bagian[b]?.length ?? 0;
    return n == 0 ? '' : '$n $akhir';
  }

  final hal = [
    hitung(BagianRingkasan.status, 'status level berubah'),
    hitung(BagianRingkasan.mendekati, 'saham mendekati level'),
    hitung(BagianRingkasan.kedaluwarsaBesok, 'analisa akan kedaluwarsa'),
    hitung(BagianRingkasan.bigRitel, 'perubahan BIG atau RITEL'),
    hitung(BagianRingkasan.perhatian, 'perhatian baru'),
    hitung(BagianRingkasan.analisaBaru, 'analisa baru'),
  ].where((t) => t.isNotEmpty).join(', ');
  final keputusan = r.jumlahPerluKeputusan;
  return [
    if (hal.isNotEmpty) '$hal.',
    if (keputusan != null) '$keputusan analisa menunggu keputusan.',
    if (kalimatBelumMasuk(r) case final belum?)
      '$belum.'
    else if (r.tampilKesegaran)
      '${_kalimatHarga(r.kesegaran)}.',
  ].join(' ');
}

/// Isi notifikasi: judul, satu baris saat tertutup, dan teks saat dibuka.
({String judul, String singkat, String panjang}) teksNotifikasi(
  RingkasanMalam r,
) {
  final potongan = potonganHal(r);
  final level = _potonganLevel(r);
  final tanggal = 'data ${tanggalData(r.tanggal)}';
  final belum = kalimatBelumMasuk(r);
  final keputusan = r.jumlahPerluKeputusan;
  final broker = kalimatBrokerMasuk(r.kesegaran);
  final judul = judulRingkasan(r);

  final tanpaHal = [
    judul,
    if (r.tampilKesegaran) _kalimatHarga(r.kesegaran).toLowerCase(),
  ].join('; ');
  final singkat = potongan.isNotEmpty
      ? potongan.take(3).join(', ')
      : belum ?? '$tanpaHal ($tanggal)';

  final panjang = [
    ...level.take(5),
    if (level.length > 5) 'dan ${level.length - 5} lainnya',
    for (final b
        in r.bagian[BagianRingkasan.bigRitel] ?? const <ButirRingkasan>[])
      '${b.kode}: ${kalimatBroker(b)}',
    for (final b
        in r.bagian[BagianRingkasan.perhatian] ?? const <ButirRingkasan>[])
      '${b.kode}: ${b.perhatian?.teks ?? teksKosong}',
    if (keputusan != null && keputusan > 0)
      '$keputusan analisa menunggu keputusan',
    ?belum,
    if (r.tampilKesegaran) [_kalimatHarga(r.kesegaran), ?broker].join('. '),
    'Dari bar harian, $tanggal.',
  ].join('\n');

  return (
    judul: 'Ringkasan malam: ${judul[0].toLowerCase()}${judul.substring(1)}',
    singkat: singkat,
    panjang: panjang,
  );
}
