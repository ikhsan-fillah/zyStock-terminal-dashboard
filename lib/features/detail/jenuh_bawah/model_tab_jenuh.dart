/// Isi tab Jenuh bawah sebagai data (JB12, JB20): status, teks, syarat, dan
/// riwayat. Murni Dart, supaya bisa dites tanpa widget.
library;

import '../../../core/berita/hari_bursa.dart';
import '../../../core/format/format_angka.dart';
import '../../../core/format/format_tanggal.dart';
import '../../../core/pemindai/jenuh_bawah.dart';
import '../../../core/status/freshness_status.dart';

/// JB12. Jendela riwayat (hari bursa).
const int jendelaRiwayatJenuh = 60;

/// JB20. Status tab. Urutan: dimatikan, kosong, basi, sebagian, segar.
/// USULAN: basi = bar terakhir tertinggal dari [hariBursaTerakhir] (sama dengan
/// Teknikal saham); sebagian = riwayat belum [jendelaRiwayatJenuh] hari atau ada
/// angka syarat yang tidak ada.
FreshnessStatus statusJenuh(
  HasilJenuh hasil, {
  required DateTime hariBursaTerakhir,
  bool dimatikan = false,
}) {
  if (dimatikan) return FreshnessStatus.dimatikan;
  final h = hasil.terakhir;
  if (h == null) return FreshnessStatus.kosong;
  if (selisihHariBursa(h.tanggal, hariBursaTerakhir) >= 1) {
    return FreshnessStatus.basi;
  }
  final n = h.nilai;
  final bolong = [
    n.stochK,
    n.hn,
    n.p10,
    n.supportCalon,
    n.hist,
    n.hist1,
    n.hist2,
    n.highSebelum,
    n.volume,
    n.volumeRata,
  ].contains(null);
  return bolong || hasil.hari.length < jendelaRiwayatJenuh
      ? FreshnessStatus.sebagian
      : FreshnessStatus.segar;
}

/// JB20. Alasan "belum dihitung".
String teksBelumDihitung(HasilJenuh hasil) => switch (hasil.alasan) {
  null => teksKosong,
  AlasanBelumDihitung.kurangData =>
    'Butuh ${formatInt(minimalBarJenuh)} hari data, baru ada '
        '${formatInt(hasil.jumlahBar)}.',
  AlasanBelumDihitung.lonjakanHarga =>
    'Ada perubahan tutup lebih dari ${formatDesimal(batasLonjakan * 100, 0)}% '
        '(atau tutup 0) dalam $jendelaLonjakan hari bursa terakhir, '
        'kemungkinan aksi korporasi.',
};

/// JB12. Kalimat arti satu kondisi.
String artiKondisiJenuh(KondisiJenuh? k) => switch (k) {
  KondisiJenuh.pantau =>
    'Harga jenuh bawah dan dekat support. Belum ada tanda berbalik.',
  KondisiJenuh.berbalik =>
    'Tekanan jual mereda dan harga menutup di atas high hari sebelumnya.',
  KondisiJenuh.batal =>
    'Harga menutup di bawah support. Hitungan mulai lagi dari awal.',
  null => 'Syarat Pantau belum terpenuhi, atau masa berlakunya sudah lewat.',
};

/// JB12. "mulai hari ini" / "hari ke-n dari 5" / "sejak n hari bursa lalu".
/// Saat [basi], "hari ini" diganti tanggalnya. Kosong bila tanpa kondisi.
/// [diperbarui]: Pantau yang syaratnya terpenuhi lagi (JB6), supaya tidak
/// terbaca seolah baru mulai, karena chart dan riwayat menunjuk hari
/// pertamanya. USULAN.
String teksSejakJenuh(
  HariJenuh h, {
  required bool basi,
  bool diperbarui = false,
}) {
  final k = h.kondisi;
  if (k == null) return '';
  final umur = h.umurBar ?? 0;
  if (umur == 0) {
    final awalan = diperbarui ? 'diperbarui' : 'mulai';
    return '$awalan ${basi ? formatTanggal(h.mulai) : 'hari ini'}';
  }
  return teksUmurJenuh(k, umur);
}

/// Umur kondisi yang sudah lewat hari mulainya.
String teksUmurJenuh(KondisiJenuh k, int umur) => k == KondisiJenuh.pantau
    ? 'hari ke-$umur dari $masaPantau'
    : 'sejak $umur hari bursa lalu';

/// Apakah Pantau pada bar terakhir adalah pembaruan Pantau yang sudah ada.
bool pantauDiperbarui(HasilJenuh hasil) {
  final hari = hasil.hari;
  return hari.length > 1 &&
      hari.last.kondisi == KondisiJenuh.pantau &&
      hari.last.umurBar == 0 &&
      hari[hari.length - 2].kondisi == KondisiJenuh.pantau;
}

/// Satu baris syarat.
typedef BarisSyarat = ({
  bool terpenuhi,
  String judul,
  String ambang,
  String nilai,
});

/// Satu kelompok syarat (Pantau atau Berbalik).
typedef KelompokSyarat = ({
  String judul,
  String keterangan,
  List<BarisSyarat> baris,
});

/// Angka yang dipakai kelompok Pantau: hari terpenuhinya bila sudah, selain
/// itu bar terakhir.
NilaiJenuh nilaiPantauDipakai(HariJenuh h) =>
    h.tanggalPantau != null && h.nilaiPantau != null ? h.nilaiPantau! : h.nilai;

/// JB12. Dua kelompok syarat untuk hari [h] saham [kode]. Kelompok yang sudah
/// terpenuhi memakai angka hari terpenuhinya; selain itu angka bar terakhir.
List<KelompokSyarat> kelompokSyaratJenuh(
  String kode,
  HariJenuh h, {
  required bool basi,
}) {
  final dihitung = basi
      ? 'dihitung ${formatTanggal(h.tanggal)}'
      : 'dihitung hari ini';
  String persen(double? x, int digit) =>
      x == null ? teksKosong : '${formatDesimal(x, digit)}%';

  // Pantau.
  final pantauDipenuhi = h.tanggalPantau != null && h.nilaiPantau != null;
  final p = nilaiPantauDipakai(h);
  final sp = h.syaratPantau;
  final jarak = p.supportCalon == null || p.supportCalon == 0
      ? null
      : (p.tutup / p.supportCalon! - 1) * 100;
  final pantau = <BarisSyarat>[
    (
      terpenuhi: pantauDipenuhi || sp.stoch,
      judul: 'StochRSI %K jenuh bawah',
      ambang: 'di bawah ${formatDesimal(batasStochJenuh, 0)}',
      nilai: formatDesimal(p.stochK, 1),
    ),
    (
      terpenuhi: pantauDipenuhi || sp.histogram,
      judul: 'Histogram MACD merah dalam',
      ambang: p.p10 == null
          ? teksKosong
          : p.p10! < 0
          ? 'ambang saham ini ${formatDesimal(p.p10, 2)}% dari harga'
          : 'di bawah nol',
      nilai: persen(p.hn, 2),
    ),
    (
      terpenuhi: pantauDipenuhi || sp.support,
      judul: 'Tutup dekat support',
      ambang:
          '0 sampai ${formatDesimal((batasDekatSupport - 1) * 100, 0)}% '
          'di atasnya',
      nilai: jarak == null ? teksKosong : formatPersen(jarak, 1),
    ),
  ];

  // Berbalik (JB7: dibekukan pada hari berbalik).
  final berbalikDipenuhi =
      h.kondisi == KondisiJenuh.berbalik && h.mulai != null;
  final b = h.nilaiBerbalik;
  final sb = h.syaratBerbalik;
  final rata = b.volumeRata;
  final kali = b.volume == null || rata == null || rata == 0
      ? null
      : b.volume! / rata;
  final berbalik = <BarisSyarat>[
    (
      terpenuhi: sb.momentum,
      judul: 'Histogram MACD membaik',
      ambang: 'naik 2 hari berturut-turut',
      // Dua desimal, sama dengan legenda chart.
      nilai: b.hist == null || b.hist1 == null || b.hist2 == null
          ? teksKosong
          : '${formatDesimal(b.hist2, 2)} → ${formatDesimal(b.hist1, 2)} → '
                '${formatDesimal(b.hist, 2)}',
    ),
    (
      terpenuhi: sb.harga,
      judul: 'Tutup menembus high kemarin',
      ambang: b.highSebelum == null
          ? teksKosong
          : 'di atas ${formatHargaKode(kode, b.highSebelum)}',
      nilai: formatHargaKode(kode, b.tutup),
    ),
    (
      terpenuhi: sb.volume,
      judul: 'Volume di atas biasanya',
      ambang:
          'lebih dari ${formatDesimal(faktorVolume, 1)} kali rata-rata '
          '$jendelaVolume hari',
      nilai: kali == null ? teksKosong : '${formatDesimal(kali, 2)} kali',
    ),
  ];

  return [
    (
      judul: 'Pantau',
      keterangan: pantauDipenuhi
          ? 'terpenuhi ${formatTanggal(h.tanggalPantau)}'
          : dihitung,
      baris: pantau,
    ),
    (
      judul: 'Berbalik',
      keterangan: berbalikDipenuhi
          ? 'terpenuhi ${formatTanggal(h.mulai)}'
          : dihitung,
      baris: berbalik,
    ),
  ];
}

/// Satu kelompok hari berurutan dengan kondisi yang sama.
typedef BarisRiwayatJenuh = ({
  DateTime mulai,
  KondisiJenuh kondisi,
  int lama,
  double tutup,
  double? support,
});

/// JB12. Riwayat [jendelaRiwayatJenuh] hari bursa, terbaru dulu. Tutup dan
/// support diambil dari hari pertama. Kelompok yang mulai sebelum jendela dan
/// masih berlaku di dalamnya ditulis utuh, supaya tanggal mulainya benar.
List<BarisRiwayatJenuh> riwayatJenuh(List<HariJenuh> hari) {
  final batas = hari.length - jendelaRiwayatJenuh;
  final hasil = <BarisRiwayatJenuh>[];
  var i = 0;
  while (i < hari.length) {
    final k = hari[i].kondisi;
    var j = i + 1;
    while (j < hari.length && hari[j].kondisi == k) {
      j++;
    }
    if (k != null && j - 1 >= batas) {
      hasil.add((
        mulai: hari[i].tanggal,
        kondisi: k,
        lama: j - i,
        tutup: hari[i].tutup,
        support: hari[i].support,
      ));
    }
    i = j;
  }
  return hasil.reversed.toList();
}
