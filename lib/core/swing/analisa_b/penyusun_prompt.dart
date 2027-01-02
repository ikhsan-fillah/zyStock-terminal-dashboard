/// Penyusun teks prompt data per saham untuk analisa swing versi B. Murni Dart.
///
/// Mengikuti format `docs/2026-12-15/analisa-b/contoh/prompt_*.txt`: judul,
/// ringkasan teknikal, indikator 15 bar, harga 120 bar, skor ML, broker 7D,
/// bagian "tidak tersedia", dan kalimat penutup. Angka memakai format
/// Indonesia (`lib/core/format/format_angka.dart`); data yang tidak ada
/// ditulis "-" (aturan d), bukan 0.
///
/// Pilihan yang belum diputuskan Ikhsan (USULAN, jawaban bawaan laporan-b0
/// bagian 5):
/// - Volume masuk dalam LEMBAR, tampil dalam LOT (bagi 100). Volume bar
///   dibulatkan ke BAWAH (sama dengan `formatLot`); VMA20 dihitung dari lot
///   pecahan lalu dibulatkan ke bilangan bulat terdekat.
/// - Tanggal acuan = tanggal bar terakhir (jawaban 1).
/// - Skor ML yang tanggalnya bukan tanggal acuan, atau tidak ada, ditulis
///   "-" dan analisa lanjut (jawaban 9).
/// - Broker 7D yang tidak berakhir di tanggal acuan ditulis "-" (jawaban 8).
library;

import '../../format/format_angka.dart';
import '../../format/format_tanggal.dart';
import '../../indikator/gap_harga.dart';
import 'bagian_berita.dart';
import 'bagian_gap.dart';
import 'bagian_teknikal.dart';
import 'indikator_analisa_b.dart';

/// Skor ML satu saham pada satu tanggal. Pecahan 0-1 seperti di
/// `ml_prediction`; `prob_up` BUKAN peluang naik (peluang menyentuh batas atas
/// lebih dulu), bandingkan dengan [baseRate].
class PrediksiMlB {
  /// Membuat skor ML.
  const PrediksiMlB({
    required this.modelVersion,
    required this.tanggal,
    this.horizonHariBursa,
    this.probUp,
    this.baseRate,
    this.sinyal,
    this.jarakAtas,
    this.jarakBawah,
  });

  /// Versi model, mis. `ml-logit-ta-tb10-2026-11-01`.
  final String modelVersion;

  /// Tanggal bursa skor.
  final DateTime tanggal;

  /// Horizon dalam hari bursa.
  final int? horizonHariBursa;

  /// `prob_up` (pecahan).
  final double? probUp;

  /// `base_rate` (pecahan).
  final double? baseRate;

  /// Teks sinyal kontrak: `peluang`, `netral`, atau `risiko`.
  final String? sinyal;

  /// Jarak batas atas dari harga tutup, pecahan positif (0,0727 = +7,27%).
  /// PERLU DICEK: B5 memetakan dari `upper_pct`; tanda dan satuan kolom itu
  /// belum diverifikasi terhadap database.
  final double? jarakAtas;

  /// Jarak batas bawah dari harga tutup, pecahan; tandanya diabaikan (nilai
  /// mutlak dipakai, ditulis negatif). PERLU DICEK seperti [jarakAtas].
  final double? jarakBawah;
}

/// Kelompok broker pada ringkasan 7D.
enum KelompokBrokerB {
  /// Big player.
  bigPlayer('big player'),

  /// Ritel.
  ritel('ritel'),

  /// Belum diklasifikasi.
  belumDiklasifikasi('belum diklasifikasi');

  const KelompokBrokerB(this.label);

  /// Label di prompt.
  final String label;
}

/// Sisi transaksi satu baris broker.
enum SisiBrokerB {
  /// Net beli.
  beli,

  /// Net jual.
  jual,
}

/// Satu baris broker mentah (masukan [agregasiBrokerB]); pemetaan dari baris
/// database dikerjakan B5.
class BarisBrokerB {
  /// Membuat baris.
  const BarisBrokerB({
    required this.kelompok,
    required this.sisi,
    required this.lot,
    this.asing,
  });

  /// Kelompok broker.
  final KelompokBrokerB kelompok;

  /// Sisi.
  final SisiBrokerB sisi;

  /// Lot; null = tidak ada angka. Baris seperti ini membuat total sisi
  /// kelompoknya null di [agregasiBrokerB] (bukan dilewati sebagai 0).
  final double? lot;

  /// Apakah baris asing; null = tidak diketahui (tidak masuk total asing;
  /// bila tidak ada satu pun baris yang diketahui, seluruh total asing null).
  final bool? asing;
}

/// Total satu kelompok. Null = tidak ada data (ditulis "-").
class NetBrokerB {
  /// Membuat total.
  const NetBrokerB({this.netBeliLot, this.netJualLot});

  /// Total net beli dalam lot.
  final double? netBeliLot;

  /// Total net jual dalam lot.
  final double? netJualLot;

  /// Net beli dikurangi net jual; null bila salah satunya tidak ada.
  double? get selisih => netBeliLot == null || netJualLot == null
      ? null
      : netBeliLot! - netJualLot!;
}

/// Hasil agregasi per kelompok untuk semua investor dan untuk asing.
typedef AgregatBrokerB = ({
  Map<KelompokBrokerB, NetBrokerB> semuaInvestor,
  Map<KelompokBrokerB, NetBrokerB> asing,
});

/// Agregasi baru broker 7D: jumlah lot sisi beli dan sisi jual per kelompok,
/// untuk semua investor dan untuk baris bertanda asing. Aturan d:
/// - Kelompok tanpa baris sama sekali pada batch yang ada bernilai 0 (nol
///   sungguhan). Pemanggil harus memakai [RingkasanBrokerB] null (bukan agregat
///   kosong) bila batch tidak ada.
/// - Baris dengan `lot` null atau tidak finite pada suatu (peta, kelompok,
///   sisi) membuat total sisi itu null ("-"): jumlah parsial tidak disajikan
///   sebagai total.
/// - Peta `asing`: bila TIDAK ada satu pun baris dengan `asing != null`, tanda
///   asing tidak diketahui sama sekali dan seluruh nilainya null. Bila ada
///   yang diketahui, hanya baris `asing == true` yang dijumlah; kelompok tanpa
///   baris asing tetap 0. Baris `asing == null` di antara yang diketahui tidak
///   masuk total asing.
/// USULAN (jawaban 8).
AgregatBrokerB agregasiBrokerB(Iterable<BarisBrokerB> baris) {
  final semua = baris.toList();
  final asingDiketahui = semua.any((b) => b.asing != null);

  double? total(
    KelompokBrokerB k,
    SisiBrokerB sisi,
    bool Function(BarisBrokerB) ikut,
  ) {
    var jumlah = 0.0;
    for (final b in semua) {
      if (b.kelompok != k || b.sisi != sisi || !ikut(b)) continue;
      final lot = b.lot;
      if (lot == null || !lot.isFinite) return null;
      jumlah += lot;
    }
    return jumlah;
  }

  Map<KelompokBrokerB, NetBrokerB> rakit(bool Function(BarisBrokerB) ikut) => {
    for (final k in KelompokBrokerB.values)
      k: NetBrokerB(
        netBeliLot: total(k, SisiBrokerB.beli, ikut),
        netJualLot: total(k, SisiBrokerB.jual, ikut),
      ),
  };

  return (
    semuaInvestor: rakit((_) => true),
    asing: asingDiketahui
        ? rakit((b) => b.asing == true)
        : {for (final k in KelompokBrokerB.values) k: const NetBrokerB()},
  );
}

/// Ringkasan broker satu rentang (mis. 7D) yang sudah diagregasi.
class RingkasanBrokerB {
  /// Membuat ringkasan.
  const RingkasanBrokerB({
    required this.tanggalMulai,
    required this.tanggalAkhir,
    required this.semuaInvestor,
    required this.asing,
    this.rentang = '7D',
    this.sumber = 'Stockbit',
    this.board = 'regular',
    this.basis = 'net',
    this.kualitas,
  });

  /// Tanggal awal rentang.
  final DateTime tanggalMulai;

  /// Tanggal akhir rentang; harus sama dengan tanggal acuan agar dipakai.
  final DateTime tanggalAkhir;

  /// Total per kelompok, semua investor.
  final Map<KelompokBrokerB, NetBrokerB> semuaInvestor;

  /// Total per kelompok, investor asing.
  final Map<KelompokBrokerB, NetBrokerB> asing;

  /// Label rentang.
  final String rentang;

  /// Sumber data.
  final String sumber;

  /// Board.
  final String board;

  /// Basis.
  final String basis;

  /// Kualitas batch, mis. `perlu_cek`; null = tidak diketahui.
  final String? kualitas;
}

/// Seluruh masukan prompt satu saham.
class DataPromptB {
  /// Membuat masukan.
  const DataPromptB({
    required this.kode,
    required this.bar,
    this.ml,
    this.broker,
    this.teknikal,
    this.berita,
    this.denganGap = false,
  });

  /// Kode saham 4 huruf.
  final String kode;

  /// Bar harian; sebaiknya SEMUA bar yang tersedia (lihat catatan di
  /// [hitungIndikatorAnalisaB]). Hanya 120 bar terakhir ditampilkan.
  final List<BarHargaB> bar;

  /// Skor ML pada tanggal acuan, bila ada.
  final PrediksiMlB? ml;

  /// Ringkasan broker 7D yang berakhir di tanggal acuan, bila ada.
  final RingkasanBrokerB? broker;

  /// Level dan pola tab Teknikal saham pada tanggal acuan. Null = bagian ini
  /// tidak ditulis (prompt v1).
  final TeknikalPromptB? teknikal;

  /// Berita saham dan IHSG sampai tanggal acuan. Null = tidak ditulis dan
  /// prompt tetap menyebut berita dimatikan (prompt v1).
  final BeritaPromptB? berita;

  /// Menulis bagian gap harga yang belum tertutup (prompt v3). False = tidak
  /// ditulis (prompt v1 dan v2 tidak berubah).
  final bool denganGap;
}

/// Menyusun teks prompt. Melempar [ArgumentError] bila `bar` kosong. Bar
/// kurang dari 60 harus sudah ditolak oleh `tentukanTanggalAcuan` (G2); di
/// sini indikator yang belum ada ditulis "-".
///
/// Teks tidak diakhiri baris baru.
String susunPromptB(DataPromptB data) {
  final kode = data.kode.toUpperCase();
  final hasil = hitungIndikatorAnalisaB(data.bar);
  final acuan = hasil.acuan;
  final iso = isoTanggalB(acuan.tanggal);
  final b = StringBuffer();

  b.writeln('# Data analisa swing $kode (IDX), tanggal acuan $iso');
  tulisKeteranganDataB(b, iso);
  b.writeln();

  // Ringkasan teknikal.
  tulisRingkasanTeknikalB(b, acuan);
  b.writeln();

  // Indikator 15 bar.
  tulisTabelIndikatorB(b, hasil.deret, jumlah: jumlahBarIndikatorPrompt);
  b.writeln();

  // Harga harian.
  final urut = urutkanBarB(data.bar);
  tulisHargaHarianB(b, urut, jumlah: jumlahBarHargaPrompt);
  b.writeln();

  final teknikal = data.teknikal;
  if (teknikal != null) {
    b.write(bagianTeknikalB(teknikal, tutup: acuan.tutup));
    b.writeln();
  }

  if (data.denganGap) {
    // Hanya bar sampai tanggal acuan, tanpa memakai masa depan.
    final sampai = [
      for (final r in urut)
        if (isoTanggalB(r.tanggal).compareTo(iso) <= 0) r,
    ];
    b.write(
      bagianGapB(
        cariGapHarga(
          tanggal: [for (final r in sampai) r.tanggal],
          buka: [for (final r in sampai) r.buka],
          tinggi: [for (final r in sampai) r.tinggi],
          rendah: [for (final r in sampai) r.rendah],
          tutup: [for (final r in sampai) r.tutup],
        ),
        tutup: acuan.tutup,
        jumlahBar: sampai.length,
      ),
    );
    b.writeln();
  }

  tulisSkorMlB(b, data.ml, acuan);
  b.writeln();
  tulisRingkasanBrokerB(b, data.broker, acuan);
  b.writeln();

  final berita = data.berita;
  if (berita != null) {
    b.write(bagianBeritaB(berita));
    b.writeln();
  }

  b.writeln('## Yang tidak tersedia');
  b.writeln(
    berita == null
        ? '- Berita: dimatikan, tidak dipakai. Fundamental: tidak dipakai.'
        : '- Fundamental: tidak dipakai.',
  );
  b.writeln();
  b.write(
    'Tulis rencana swing $kode sesuai prosedur di prompt sistem, dalam format '
    'JSON yang diminta.',
  );
  return b.toString();
}

// ---- Blok teks bersama --------------------------------------------------
// Dipakai [susunPromptB] dan penyusun data chat (lib/core/chat). Keluaran
// untuk analisa B dijaga persis oleh `penyusun_prompt_tetap_test.dart`.
// [desimalHarga] 0 untuk saham, 2 untuk IHSG.

/// Baris keterangan sumber, satuan, dan format angka di bawah judul.
void tulisKeteranganDataB(StringBuffer b, String iso) {
  b.writeln(
    'Hari bursa terakhir di data: $iso. Data akhir hari dari Yahoo lewat '
    'zyStock. Volume dalam LOT (1 lot = 100 lembar). Format angka Indonesia: '
    'titik ribuan, koma desimal, minus ditulis $tandaMinus.',
  );
}

/// Bagian "Ringkasan teknikal pada tanggal acuan".
void tulisRingkasanTeknikalB(
  StringBuffer b,
  RingkasanAcuanB acuan, {
  int desimalHarga = 0,
}) {
  String rentang(RentangHargaB r) =>
      '${formatDesimal(r.tertinggi, desimalHarga)} / '
      '${formatDesimal(r.terendah, desimalHarga)}';
  b.writeln('## Ringkasan teknikal pada tanggal acuan (dihitung app)');
  b.writeln(
    '- Tutup ${formatDesimal(acuan.tutup, desimalHarga)}. '
    'MA20 ${_d2(acuan.ma20)} '
    '(5 bar sebelumnya ${_d2(acuan.ma20LimaBarSebelumnya)}). '
    'MA50 ${_d2(acuan.ma50)}.',
  );
  b.writeln(
    '- MACD 12·26·9: garis ${_d2(acuan.macd)}, signal ${_d2(acuan.sinyal)}, '
    'histogram ${_d2(acuan.histogram)}.',
  );
  b.writeln(
    '- RSI 14: ${_d1(acuan.rsi14)}. Stoch RSI 14·14·3·3: '
    'K ${_d1(acuan.stochK)}, D ${_d1(acuan.stochD)}.',
  );
  b.writeln(
    '- Volume ${formatLot(acuan.volumeLembar)} lot; rata-rata 20 hari '
    '${_lotBulat(acuan.vma20Lot)} lot.',
  );
  b.writeln(
    '- Tertinggi/terendah 20 bar: ${rentang(acuan.rentang20)}. '
    '60 bar: ${rentang(acuan.rentang60)}. '
    '120 bar: ${rentang(acuan.rentang120)}.',
  );
}

/// Tabel indikator: [jumlah] baris terakhir [deret] (judulnya menyebut
/// [jumlah], walau barisnya lebih sedikit).
void tulisTabelIndikatorB(
  StringBuffer b,
  List<BarisIndikatorB> deret, {
  required int jumlah,
  int desimalHarga = 0,
}) {
  b.writeln('## Indikator $jumlah bar terakhir');
  b.writeln(
    'tanggal | tutup | MA20 | MA50 | MACD | signal | hist | RSI14 | StochK | '
    'StochD | vol_lot | VMA20_lot',
  );
  final awal = deret.length > jumlah ? deret.length - jumlah : 0;
  for (final r in deret.sublist(awal)) {
    b.writeln(
      [
        isoTanggalB(r.tanggal),
        formatDesimal(r.tutup, desimalHarga),
        _d2(r.ma20),
        _d2(r.ma50),
        _d2(r.macd),
        _d2(r.sinyal),
        _d2(r.histogram),
        _d1(r.rsi14),
        _d1(r.stochK),
        _d1(r.stochD),
        formatLot(r.volumeLembar),
        _lotBulat(r.vma20Lot),
      ].join(' | '),
    );
  }
}

/// Tabel harga harian: paling banyak [jumlah] bar terakhir. [urut] sudah urut
/// tanggal naik (lihat [urutkanBarB]).
void tulisHargaHarianB(
  StringBuffer b,
  List<BarHargaB> urut, {
  required int jumlah,
  int desimalHarga = 0,
}) {
  final awal = urut.length > jumlah ? urut.length - jumlah : 0;
  final tampil = urut.sublist(awal);
  b.writeln('## Harga harian ${tampil.length} bar terakhir');
  b.writeln('tanggal | open | high | low | close | vol_lot');
  for (final r in tampil) {
    b.writeln(
      [
        isoTanggalB(r.tanggal),
        formatDesimal(r.buka, desimalHarga),
        formatDesimal(r.tinggi, desimalHarga),
        formatDesimal(r.rendah, desimalHarga),
        formatDesimal(r.tutup, desimalHarga),
        formatLot(r.volumeLembar),
      ].join(' | '),
    );
  }
}

/// Bagian "Skor ML". Skor yang tanggalnya bukan tanggal acuan ditulis "-".
void tulisSkorMlB(StringBuffer b, PrediksiMlB? ml, RingkasanAcuanB acuan) {
  b.writeln('## Skor ML (pendukung minor)');
  final ada = ml != null && _sama(ml.tanggal, acuan.tanggal);
  if (!ada) {
    // USULAN (jawaban 9): ML tidak ada untuk tanggal acuan, lanjut dengan "-".
    b.writeln(
      '- Tidak ada skor ML untuk tanggal acuan: $teksKosong. '
      'Jangan menilai dari ML.',
    );
    return;
  }
  final jarakAtas = ml.jarakAtas;
  final jarakBawah = ml.jarakBawah?.abs();
  b.writeln(
    '- Model ${ml.modelVersion}, tanggal ${isoTanggalB(ml.tanggal)}, horizon '
    '${ml.horizonHariBursa ?? teksKosong} hari bursa.',
  );
  b.writeln(
    '- prob_up ${formatDesimal(ml.probUp, 4)} vs base_rate '
    '${formatDesimal(ml.baseRate, 4)}; sinyal ${ml.sinyal ?? teksKosong}.',
  );
  b.writeln(
    '- prob_up = peluang menyentuh batas atas '
    '(${jarakAtas == null ? teksKosong : formatPersen(jarakAtas * 100, 2)}, '
    'sekitar ${_levelMl(acuan.tutup, jarakAtas, 1)}) lebih dulu daripada '
    'batas bawah '
    '(${jarakBawah == null ? teksKosong : formatPersen(-jarakBawah * 100, 2)}, '
    'sekitar ${_levelMl(acuan.tutup, jarakBawah, -1)}). '
    'BUKAN peluang naik. Bandingkan dengan base_rate, bukan 0,5.',
  );
}

String _levelMl(double tutup, double? jarak, int arah) =>
    jarak == null ? teksKosong : formatInt(tutup * (1 + arah * jarak));

/// Bagian "Broker summary". Batch yang tidak berakhir di tanggal acuan
/// ditulis "-".
void tulisRingkasanBrokerB(
  StringBuffer b,
  RingkasanBrokerB? r,
  RingkasanAcuanB acuan,
) {
  // USULAN (jawaban 8): batch yang tidak berakhir di tanggal acuan ditulis "-".
  final ada = r != null && _sama(r.tanggalAkhir, acuan.tanggal);
  if (!ada) {
    // Seperti contoh/prompt_COCO.txt: judul tetap memuat rentang 7 hari
    // kalender yang berakhir di tanggal acuan (USULAN: 7D = 7 hari kalender,
    // dari contoh 8-14 Des 2026; PERLU DICEK ke definisi rentang di database).
    final mulai = acuan.tanggal.subtract(const Duration(days: 6));
    b.writeln(
      '## Broker summary 7D (Stockbit, '
      '${_rentangTanggal(mulai, acuan.tanggal)}, board regular, basis net)',
    );
    b.writeln(
      '- Tidak ada data broker untuk saham ini: $teksKosong. '
      'Jangan menilai akumulasi atau distribusi.',
    );
    return;
  }
  b.writeln(
    '## Broker summary ${r.rentang} (${r.sumber}, '
    '${_rentangTanggal(r.tanggalMulai, r.tanggalAkhir)}, board ${r.board}, '
    'basis ${r.basis})',
  );
  final kualitas = r.kualitas;
  if (kualitas == 'perlu_cek') {
    b.writeln(
      '- Kualitas: perlu_cek. Hanya broker yang tercantum di daftar teratas, '
      'jadi total tidak lengkap.',
    );
  } else {
    b.writeln('- Kualitas: ${kualitas ?? teksKosong}.');
  }
  b.writeln('- Semua investor: ${_barisKelompok(r.semuaInvestor)}.');
  b.writeln('- Asing: ${_barisKelompok(r.asing)}.');
}

String _barisKelompok(Map<KelompokBrokerB, NetBrokerB> data) => [
  for (final k in KelompokBrokerB.values)
    '${k.label}: ${_netKelompok(data[k])}',
].join('; ');

String _netKelompok(NetBrokerB? n) {
  if (n == null) return teksKosong;
  String lot(double? x) => x == null ? teksKosong : '${formatInt(x)} lot';
  return 'net beli ${lot(n.netBeliLot)}, net jual ${lot(n.netJualLot)} '
      '(selisih ${formatTanda(n.selisih, 0)})';
}

String _rentangTanggal(DateTime a, DateTime z) {
  final bulanA = namaBulanSingkat(a.month);
  final bulanZ = namaBulanSingkat(z.month);
  if (a.year == z.year && a.month == z.month) {
    return '${a.day}–${z.day} $bulanZ ${z.year}';
  }
  if (a.year == z.year) {
    return '${a.day} $bulanA–${z.day} $bulanZ ${z.year}';
  }
  return '${a.day} $bulanA ${a.year}–${z.day} $bulanZ ${z.year}';
}

String _d1(double? x) => formatDesimal(x, 1);

String _d2(double? x) => formatDesimal(x, 2);

/// Lot hasil rata-rata (pecahan) dibulatkan ke bilangan bulat terdekat.
String _lotBulat(double? lot) => formatInt(lot);

bool _sama(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

/// Tanggal ISO `yyyy-MM-dd` dari tanggal kalender (tanpa konversi zona).
String isoTanggalB(DateTime t) =>
    '${t.year.toString().padLeft(4, '0')}-'
    '${t.month.toString().padLeft(2, '0')}-'
    '${t.day.toString().padLeft(2, '0')}';
