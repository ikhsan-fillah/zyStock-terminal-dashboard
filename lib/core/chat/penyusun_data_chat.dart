/// Teks data saham dan IHSG yang dikirim ke chat (CH8). Murni Dart.
///
/// Blok teksnya dipakai bersama prompt analisa B. Yang masuk hanya data pasar
/// saham yang sedang dibahas: tidak ada email, id pengguna, sesi, atau kunci.
library;

import '../../data/models/broker_models.dart';
import '../format/format_angka.dart';
import '../idx/tick_size.dart';
import '../indikator/sr_fibo.dart';
import '../swing/analisa_b/indikator_analisa_b.dart';
import '../swing/analisa_b/penyusun_prompt.dart';
import '../teknikal/tren_pasar.dart';
import 'konstanta_chat.dart';

/// Level S/R dari jendela chart (CH8).
class LevelTampilChat {
  /// Membuat level.
  const LevelTampilChat({
    required this.jumlahBar,
    required this.sr,
    this.disembunyikan = false,
  });

  /// Banyak bar di jendela chart.
  final int jumlahBar;

  /// Level mentah dari `hitungSupportResist`.
  final HasilSr sr;

  /// S/R sedang disembunyikan di chart.
  final bool disembunyikan;
}

/// Masukan data satu saham.
class DataSahamChat {
  /// Membuat masukan.
  const DataSahamChat({
    required this.kode,
    required this.bar,
    this.basi = false,
    this.level,
    this.ml,
    this.broker,
    this.brokerTeratas,
  });

  /// Kode saham.
  final String kode;

  /// Bar harian.
  final List<BarHargaB> bar;

  /// Data harga bukan yang terbaru.
  final bool basi;

  /// Level dari chart; null bila tidak diketahui.
  final LevelTampilChat? level;

  /// Skor ML.
  final PrediksiMlB? ml;

  /// Ringkasan broker 7D per kelompok.
  final RingkasanBrokerB? broker;

  /// Daftar broker teratas dari batch 7D yang sama (semua investor).
  final BrokerRingkasan? brokerTeratas;
}

/// Masukan data IHSG.
class DataIhsgChat {
  /// Membuat masukan.
  const DataIhsgChat({required this.bar, this.basi = false, this.arah});

  /// Bar harian IHSG.
  final List<BarHargaB> bar;

  /// Data harga bukan yang terbaru.
  final bool basi;

  /// Naik/turun/tetap saham yang dipantau.
  final HitunganArah? arah;
}

/// Data yang sudah jadi teks. Bagian level dipisah supaya bisa dikirim sendiri
/// (CH8a).
class DataChatTersusun {
  /// Membuat hasil.
  const DataChatTersusun({
    required this.awal,
    required this.akhir,
    required this.tanggalAcuan,
    this.level,
    this.tutup,
    this.angkaLevel = const {},
    this.kolom = const {},
  });

  /// Judul sampai ringkasan teknikal.
  final String awal;

  /// Bagian level; null bila tidak berlaku (IHSG).
  final String? level;

  /// Tabel dan bagian sesudahnya.
  final String akhir;

  /// yyyy-mm-dd, atau "-".
  final String tanggalAcuan;

  /// CH9: tutup pada tanggal acuan.
  final double? tutup;

  /// CH9: S1, R1, dan seterusnya sesuai yang ditulis di teks.
  final Map<String, double> angkaLevel;

  /// CH9: semua nilai MA20, MA50, dan RSI yang dikirim.
  final Map<String, List<double>> kolom;

  /// Seluruh teks.
  String get teks =>
      [awal, ?level, akhir].where((t) => t.isNotEmpty).join('\n\n');
}

/// Data satu saham (CH8). Berita tidak ikut.
DataChatTersusun susunDataSahamChat(DataSahamChat data) {
  // CH8: hanya data pasar saham ini. Email, id pengguna, sesi login, kunci, dan
  // saham lain tidak pernah ikut.
  final kode = data.kode.toUpperCase();
  return _susun(
    judul: 'Data saham $kode (IDX)',
    bar: data.bar,
    basi: data.basi,
    desimalHarga: 0,
    susunLevel: (b) => _tulisLevel(b, data.level),
    susunLanjutan: (b, acuan) {
      tulisSkorMlB(b, data.ml, acuan);
      b.writeln();
      tulisRingkasanBrokerB(b, data.broker, acuan);
      _tulisBrokerTeratas(b, data, acuan);
      b.writeln();
      b.writeln('## Yang tidak tersedia');
      b.writeln(
        '- Berita: dimatikan, tidak dipakai. Fundamental: tidak dipakai.',
      );
    },
  );
}

/// Data IHSG (CH8): tanpa level, ML, dan broker.
DataChatTersusun susunDataIhsgChat(DataIhsgChat data) => _susun(
  judul: 'Data IHSG',
  bar: data.bar,
  basi: data.basi,
  desimalHarga: 2,
  susunLanjutan: (b, _) {
    final a = data.arah;
    b.writeln('## Arah saham yang dipantau');
    b.writeln(
      a == null
          ? '- $teksKosong.'
          : '- Naik ${a.naik}, turun ${a.turun}, tetap ${a.tetap} dari '
                '${a.total} saham yang dipantau (${a.terisi} punya data).',
    );
    b.writeln();
    b.writeln('## Yang tidak tersedia');
    b.writeln(
      '- Level chart, skor ML, dan broker tidak berlaku untuk IHSG. Berita: '
      'dimatikan, tidak dipakai.',
    );
  },
);

DataChatTersusun _susun({
  required String judul,
  required List<BarHargaB> bar,
  required bool basi,
  required int desimalHarga,
  required void Function(StringBuffer, RingkasanAcuanB) susunLanjutan,
  Map<String, double> Function(StringBuffer)? susunLevel,
}) {
  if (bar.isEmpty) {
    return DataChatTersusun(
      awal: '# $judul, tanggal acuan $teksKosong\nTidak ada data harga.',
      akhir: '',
      tanggalAcuan: teksKosong,
    );
  }
  final hasil = hitungIndikatorAnalisaB(bar);
  final acuan = hasil.acuan;
  final iso = isoTanggalB(acuan.tanggal);

  final awal = StringBuffer()..writeln('# $judul, tanggal acuan $iso');
  tulisKeteranganDataB(awal, iso);
  // CH8: data basi tetap boleh ditanya, tetapi disebut.
  if (basi) {
    awal.writeln(
      'Catatan: data ini BASI, belum sampai hari bursa terbaru. Sebutkan itu '
      'bila menjawab.',
    );
  }
  awal.writeln();
  tulisRingkasanTeknikalB(awal, acuan, desimalHarga: desimalHarga);

  final level = StringBuffer();
  final angkaLevel = susunLevel?.call(level) ?? const <String, double>{};

  final akhir = StringBuffer();
  tulisTabelIndikatorB(
    akhir,
    hasil.deret,
    jumlah: jumlahBarIndikatorChat,
    desimalHarga: desimalHarga,
  );
  akhir.writeln();
  tulisHargaHarianB(
    akhir,
    urutkanBarB(bar),
    jumlah: jumlahBarHargaChat,
    desimalHarga: desimalHarga,
  );
  akhir.writeln();
  susunLanjutan(akhir, acuan);

  final deret = hasil.deret;
  final terkirim = deret.sublist(
    deret.length > jumlahBarIndikatorChat
        ? deret.length - jumlahBarIndikatorChat
        : 0,
  );
  return DataChatTersusun(
    awal: awal.toString().trimRight(),
    level: susunLevel == null ? null : level.toString().trimRight(),
    akhir: akhir.toString().trimRight(),
    tanggalAcuan: iso,
    tutup: acuan.tutup,
    angkaLevel: angkaLevel,
    kolom: {
      'MA20': [for (final r in terkirim) ?r.ma20, ?acuan.ma20LimaBarSebelumnya],
      'MA50': [for (final r in terkirim) ?r.ma50],
      'RSI': [for (final r in terkirim) ?r.rsi14],
    },
  );
}

/// CH8: sampai [maksLevelSrChart] per sisi, dibulatkan ke fraksi seperti label
/// di chart. Mengembalikan angka yang ditulis.
Map<String, double> _tulisLevel(StringBuffer b, LevelTampilChat? tampil) {
  if (tampil == null) {
    b.writeln('## Level yang sedang tampil di chart');
    b.writeln('- $teksKosong.');
    return const {};
  }
  final angka = <String, double>{};
  b.writeln(
    '## Level yang sedang tampil di chart (jendela ${tampil.jumlahBar} bar)',
  );
  if (tampil.disembunyikan) {
    b.writeln(
      '- S/R sedang disembunyikan di chart; angka di bawah tetap dari jendela '
      'itu.',
    );
  }
  void sisi(String nama, String huruf, List<LevelSr> level) {
    final butir = <String>[];
    for (final l in level.take(maksLevelSrChart)) {
      final label = '$huruf${butir.length + 1}';
      final harga = bulatkanKeTick(l.harga);
      if (harga != null) angka[label] = harga.toDouble();
      butir.add('$label ${formatInt(harga)} (${l.sentuhan} sentuhan)');
    }
    b.writeln(
      '- $nama, terdekat dulu: '
      '${butir.isEmpty ? teksKosong : butir.join('; ')}.',
    );
  }

  sisi('Support', 'S', tampil.sr.support);
  sisi('Resist', 'R', tampil.sr.resist);
  return angka;
}

/// CH8: broker teratas tiap sisi, hanya bila ringkasannya juga ditulis (batch
/// berakhir di tanggal acuan).
void _tulisBrokerTeratas(
  StringBuffer b,
  DataSahamChat data,
  RingkasanAcuanB acuan,
) {
  final teratas = data.brokerTeratas;
  final ringkasan = data.broker;
  if (teratas == null || ringkasan == null) return;
  final iso = isoTanggalB(acuan.tanggal);
  if (isoTanggalB(teratas.tanggal) != iso ||
      isoTanggalB(ringkasan.tanggalAkhir) != iso) {
    return;
  }
  void sisi(String nama, List<BrokerRow> baris) {
    final butir = [
      for (final r in baris.take(jumlahBrokerTeratasChat))
        '${r.kodeBroker} ${formatInt(r.lot)}',
    ];
    b.writeln(
      '- Net $nama teratas (lot): '
      '${butir.isEmpty ? teksKosong : butir.join('; ')}.',
    );
  }

  sisi('beli', teratas.beli);
  sisi('jual', teratas.jual);
}
