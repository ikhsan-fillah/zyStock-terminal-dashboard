/// Model DATA CONTOH tab Teknikal (format JSON versi 1, lihat
/// `docs/teknikal-edukasi/implementasi-tab-teknikal-v2-2026-11-27.md` bagian
/// 1.1) dan parser ketatnya. Dart murni, tanpa Flutter, supaya mudah dites.
///
/// Galat parse dilempar sebagai [GalatAsetContoh] (pola proyek: galat bertipe
/// yang ditangkap provider lalu ditampilkan lewat `ZyEmptyState`, sama seperti
/// `ParsingGalat` di `lib/data/models/json_helper.dart`). USULAN: kelas galat
/// sendiri, karena `ParsingGalat` menyebut tabel Supabase, bukan file aset.
library;

import 'dart:convert';

import 'model_contoh_v2.dart';

/// Versi format JSON yang dikenal app.
const int versiFormatContoh = 1;

/// Sub tab Teknikal, urut dari kiri.
enum SubTabTeknikal {
  /// Bentuk chart dan volume (sub tab bawaan).
  chart('chart', 'Chart', '21 bentuk chart dan volume', 'contoh_chart.json'),

  /// Stoch RSI 14·14·3·3.
  stochRsi(
    'stochRsi',
    'Stoch RSI',
    'Zona, persilangan, dan 8 jenis divergensi',
    'contoh_stoch_rsi.json',
  ),

  /// MACD 12·26·9.
  macd(
    'macd',
    'MACD',
    'Posisi nol, persilangan, histogram, divergensi, lag',
    'contoh_macd.json',
  ),

  // Enam sub tab berformat JSON versi 2. USULAN: nama, urutan, petunjuk, dan
  // S/R serta Fibonacci sebagai sub tab terpisah (bagian 3.3 dokumen sub tab
  // baru).

  /// Pola candlestick.
  candlestick(
    'candlestick',
    'Candlestick',
    '14 pola satu, dua, dan tiga candle',
    'contoh_candlestick.json',
    v2: SubTabV2.candlestick,
  ),

  /// MA20 dan MA50.
  ma(
    'ma',
    'MA20 · MA50',
    'Moving average dan tag tren',
    'contoh_ma.json',
    v2: SubTabV2.ma,
  ),

  /// Bollinger, ATR, dan volume.
  bollingerAtrVolume(
    'bollingerAtrVolume',
    'Bollinger · ATR · Volume',
    'Lebar gerak dan aktivitas',
    'contoh_bav.json',
    v2: SubTabV2.bollingerAtrVolume,
  ),

  /// Support dan resist pivot.
  srPivot(
    'srPivot',
    'S/R pivot',
    'Pivot, penggabungan, sentuhan',
    'contoh_sr_pivot.json',
    v2: SubTabV2.srPivot,
  ),

  /// Fibonacci retracement.
  fibo(
    'fibo',
    'Fibonacci',
    'Retracement dari gerakan pivot',
    'contoh_fibo.json',
    v2: SubTabV2.fibo,
  ),

  /// Harian dan mingguan.
  multiTimeframe(
    'multiTimeframe',
    'Harian · Mingguan',
    'Dua rentang waktu dari harga yang sama',
    'contoh_mtf.json',
    v2: SubTabV2.multiTimeframe,
  );

  const SubTabTeknikal(
    this.kode,
    this.label,
    this.petunjuk,
    this.berkas, {
    this.v2,
  });

  /// Halaman versi 2 yang dipakai; null untuk tiga sub tab versi 1.
  final SubTabV2? v2;

  /// Sub tab yang asetnya berformat versi 1 (dibaca [uraiHalamanContoh]).
  static const List<SubTabTeknikal> versiSatu = [chart, stochRsi, macd];

  /// Nilai field `subTab` di JSON.
  final String kode;

  /// Label tombol sub tab.
  final String label;

  /// Keterangan satu baris di kanan bilah sub tab.
  final String petunjuk;

  /// Nama file aset di `assets/teknikal/`.
  final String berkas;

  /// Jalur aset untuk `rootBundle`.
  String get jalurAset => 'assets/teknikal/$berkas';
}

/// Peran kartu, menentukan warna strip dan judul.
enum PeranKartu {
  /// Bentuk yang biasa dibaca sebagai naik.
  naik,

  /// Bentuk yang biasa dibaca sebagai turun.
  turun,

  /// Tidak berarah.
  netral,

  /// Perlu kehati-hatian (mis. pasar datar).
  perhatian,
}

/// Jenis panel di bawah grafik harga.
enum JenisPanel {
  /// Chart: volume di bawah candle.
  volume,

  /// Stoch RSI: volume lalu panel %K dan %D.
  stochRsi,

  /// MACD: garis, sinyal, dan histogram.
  macd,

  /// MACD tanpa garis: histogram saja.
  histogram,
}

/// Arah persilangan yang dilingkari.
enum ArahLingkaran {
  /// Memotong ke atas.
  atas,

  /// Memotong ke bawah.
  bawah,

  /// Kedua arah.
  semua,
}

/// Posisi label teks terhadap bar.
enum PosisiLabel {
  /// Di atas high tertinggi bar i±4.
  atas,

  /// Di bawah low terendah bar i±4.
  bawah,
}

/// Sisi label garis level (dihitung generator: sisi yang lebih lapang).
enum SisiLabel {
  /// Rata kiri di x = 3.
  kiri,

  /// Rata kanan di x = lebar − 3.
  kanan,
}

/// Jenis titik divergensi.
enum JenisDivergensi {
  /// Puncak: garis harga lewat high.
  puncak,

  /// Lembah: garis harga lewat low.
  lembah,
}

/// Galat memuat atau membaca file aset DATA CONTOH. Pesan menyebut file,
/// lokasi di dalam JSON, dan alasannya.
class GalatAsetContoh implements Exception {
  /// Membuat galat untuk [berkas] di [lokasi] dengan [alasan].
  const GalatAsetContoh(this.berkas, this.lokasi, this.alasan);

  /// Nama file aset.
  final String berkas;

  /// Lokasi di dalam JSON, mis. `kartu[3] (head-shoulders).bar[12]`.
  final String lokasi;

  /// Penjelasan singkat.
  final String alasan;

  /// Kalimat siap tampil.
  String get pesan =>
      lokasi.isEmpty ? '$berkas: $alasan' : '$berkas, $lokasi: $alasan';

  @override
  String toString() => 'GalatAsetContoh: $pesan';
}

/// Satu bar OHLCV contoh. Harga dan volume tanpa satuan.
class BarContoh {
  /// Membuat bar.
  const BarContoh(this.o, this.h, this.l, this.c, this.v);

  /// Pembukaan.
  final double o;

  /// Tertinggi.
  final double h;

  /// Terendah.
  final double l;

  /// Penutupan.
  final double c;

  /// Volume relatif.
  final double v;

  /// Penutupan (nama panjang untuk keterbacaan).
  double get close => c;
}

/// Garis datar putus-putus selebar kartu.
class GarisLevel {
  /// Membuat garis level.
  const GarisLevel(this.harga, this.label, this.sisiLabel);

  /// Harga garis.
  final double harga;

  /// Label garis.
  final String label;

  /// Sisi tempat label digambar.
  final SisiLabel sisiLabel;
}

/// Garis tren putus-putus dari (i0, h0) ke (i1, h1).
class GarisMiring {
  /// Membuat garis miring.
  const GarisMiring(this.i0, this.h0, this.i1, this.h1);

  /// Indeks bar awal.
  final int i0;

  /// Harga awal.
  final double h0;

  /// Indeks bar akhir.
  final int i1;

  /// Harga akhir.
  final double h1;
}

/// Label teks di dekat bar [i].
class LabelBar {
  /// Membuat label.
  const LabelBar(this.i, this.teks, this.posisi);

  /// Indeks bar.
  final int i;

  /// Teks label (mis. HH, kepala, neckline).
  final String teks;

  /// Di atas atau di bawah bar.
  final PosisiLabel posisi;
}

/// Divergensi: garis harga dari bar [hargaI0] ke [hargaI1] dan garis
/// indikator dari [indI0] ke [indI1].
class Divergensi {
  /// Membuat divergensi.
  const Divergensi({
    required this.jenis,
    required this.hargaI0,
    required this.hargaI1,
    required this.indI0,
    required this.indI1,
    this.labelHarga,
    this.labelIndikator,
  });

  /// Puncak atau lembah.
  final JenisDivergensi jenis;

  /// Indeks bar harga pertama.
  final int hargaI0;

  /// Indeks bar harga kedua.
  final int hargaI1;

  /// Indeks indikator pertama.
  final int indI0;

  /// Indeks indikator kedua.
  final int indI1;

  /// Label garis harga; null berarti tanpa label.
  final String? labelHarga;

  /// Label garis indikator; null berarti tanpa label.
  final String? labelIndikator;
}

/// Garis putus vertikal setinggi kartu (MACD).
class GarisVertikal {
  /// Membuat garis vertikal.
  const GarisVertikal(this.i, this.label);

  /// Indeks bar.
  final int i;

  /// Label di atas garis.
  final String label;
}

/// Nilai indikator acuan dari Python untuk bar yang tampil. Hanya untuk tes
/// paritas; tidak digambar.
class AcuanIndikator {
  /// Membuat acuan dari [deret] (Stoch RSI: k, d; MACD: garis, sinyal,
  /// histogram).
  const AcuanIndikator(this.deret);

  /// Deret per nama; null = belum ada nilai.
  final Map<String, List<double?>> deret;
}

/// Satu kartu contoh.
class KartuContoh {
  /// Membuat kartu.
  const KartuContoh({
    required this.id,
    required this.kelompok,
    required this.judul,
    required this.peran,
    required this.teks,
    required this.panel,
    required this.tutupPemanasan,
    required this.bar,
    required this.skalaLog,
    required this.tengahLog,
    this.teksVolume,
    this.garisLevel = const [],
    this.garisMiring = const [],
    this.label = const [],
    this.arahLingkaran,
    this.lingkaran = const [],
    this.divergensi,
    this.garisVertikal = const [],
    this.acuan,
  });

  /// Slug unik.
  final String id;

  /// Judul seksi.
  final String kelompok;

  /// Judul kartu (huruf besar).
  final String judul;

  /// Peran warna.
  final PeranKartu peran;

  /// Penjelasan.
  final String teks;

  /// (Chart) kalimat setelah label tebal "Volume.".
  final String? teksVolume;

  /// Jenis panel.
  final JenisPanel panel;

  /// Penutupan sebelum bar pertama yang tampil (pemanasan indikator).
  final List<double> tutupPemanasan;

  /// Bar yang tampil.
  final List<BarContoh> bar;

  /// Lebar rentang log harga yang mengisi tinggi area candle (dari
  /// generator, > 0). Sama untuk hampir semua kartu satu sub tab, jadi
  /// ukuran candle sama.
  final double skalaLog;

  /// Log harga di tengah area candle (dari generator).
  final double tengahLog;

  /// Garis datar.
  final List<GarisLevel> garisLevel;

  /// Garis tren.
  final List<GarisMiring> garisMiring;

  /// Label teks.
  final List<LabelBar> label;

  /// Arah persilangan yang dilingkari; null bila tidak ada.
  final ArahLingkaran? arahLingkaran;

  /// Indeks persilangan dari generator.
  final List<int> lingkaran;

  /// Divergensi; null bila tidak ada.
  final Divergensi? divergensi;

  /// Garis vertikal (MACD).
  final List<GarisVertikal> garisVertikal;

  /// Acuan indikator; null untuk Chart.
  final AcuanIndikator? acuan;

  /// Penutupan pemanasan diikuti penutupan bar yang tampil.
  List<double> get tutupLengkap => [
    ...tutupPemanasan,
    for (final b in bar) b.c,
  ];
}

/// Satu baris panel Sumber/Bukti.
class SumberContoh {
  /// Membuat baris sumber.
  const SumberContoh(this.judul, this.isi);

  /// Judul tebal; null bila tidak ada.
  final String? judul;

  /// Isi.
  final String isi;
}

/// Satu halaman sub tab.
class HalamanContoh {
  /// Membuat halaman.
  const HalamanContoh({
    required this.subTab,
    required this.judul,
    required this.catatan,
    required this.pengantar,
    required this.judulPanelSumber,
    required this.sumber,
    required this.kartu,
    this.catatanKaki,
  });

  /// Sub tab asal.
  final SubTabTeknikal subTab;

  /// Judul halaman.
  final String judul;

  /// Catatan asal data.
  final String catatan;

  /// Paragraf pengantar.
  final String pengantar;

  /// Judul panel sumber.
  final String judulPanelSumber;

  /// Baris panel sumber.
  final List<SumberContoh> sumber;

  /// Catatan kaki; null bila tidak ada.
  final String? catatanKaki;

  /// Kartu, urut tampil.
  final List<KartuContoh> kartu;

  /// Kartu dikelompokkan per [KartuContoh.kelompok], urutan kemunculan.
  List<(String, List<KartuContoh>)> get seksi {
    final hasil = <(String, List<KartuContoh>)>[];
    for (final k in kartu) {
      if (hasil.isEmpty || hasil.last.$1 != k.kelompok) {
        hasil.add((k.kelompok, [k]));
      } else {
        hasil.last.$2.add(k);
      }
    }
    return hasil;
  }
}

/// Membaca [teksJson] dari file [berkas]. Bila [harapan] diberikan, field
/// `subTab` wajib sama. Melempar [GalatAsetContoh] bila JSON rusak atau
/// tidak lolos validasi.
HalamanContoh uraiHalamanContoh(
  String teksJson, {
  required String berkas,
  SubTabTeknikal? harapan,
}) {
  final Object? akar;
  try {
    akar = jsonDecode(teksJson);
  } on FormatException catch (e) {
    throw GalatAsetContoh(berkas, '', 'bukan JSON yang valid (${e.message})');
  }
  final p = PembacaJson(berkas, '', akar);
  final m = p.peta();

  final versi = p.anak('versi', m['versi']).bulat();
  if (versi != versiFormatContoh) {
    p
        .anak('versi', versi)
        .galat(
          'versi $versi tidak dikenal (app membaca versi $versiFormatContoh)',
        );
  }

  final kodeSub = p.anak('subTab', m['subTab']).teks();
  final subTab = SubTabTeknikal.versiSatu.where((s) => s.kode == kodeSub);
  if (subTab.isEmpty) {
    p.anak('subTab', kodeSub).galat('"$kodeSub" tidak dikenal');
  }
  if (harapan != null && subTab.first != harapan) {
    p.anak('subTab', kodeSub).galat('diharapkan "${harapan.kode}"');
  }

  final daftarKartu = p.anak('kartu', m['kartu']).daftar();
  final kartu = <KartuContoh>[];
  final idTerpakai = <String>{};
  for (var i = 0; i < daftarKartu.length; i++) {
    final pk = p.anak('kartu[$i]', daftarKartu[i]);
    final k = _uraiKartu(pk, subTab.first);
    if (!idTerpakai.add(k.id)) pk.galat('id "${k.id}" kembar');
    kartu.add(k);
  }
  if (kartu.isEmpty) p.anak('kartu', daftarKartu).galat('tidak ada kartu');

  final daftarSumber = p.anak('sumber', m['sumber']).daftar();
  return HalamanContoh(
    subTab: subTab.first,
    judul: p.anak('judul', m['judul']).teks(),
    catatan: p.anak('catatan', m['catatan']).teks(),
    pengantar: p.anak('pengantar', m['pengantar']).teks(),
    judulPanelSumber: p.anak('judulPanelSumber', m['judulPanelSumber']).teks(),
    sumber: [
      for (var i = 0; i < daftarSumber.length; i++)
        () {
          final ps = p.anak('sumber[$i]', daftarSumber[i]);
          final ms = ps.peta();
          return SumberContoh(
            ps.anak('judul', ms['judul']).teksOpsional(),
            ps.anak('isi', ms['isi']).teks(),
          );
        }(),
    ],
    catatanKaki: p.anak('catatanKaki', m['catatanKaki']).teksOpsional(),
    kartu: kartu,
  );
}

/// Panel yang boleh dipakai tiap sub tab.
const Map<SubTabTeknikal, Set<JenisPanel>> _panelSah = {
  SubTabTeknikal.chart: {JenisPanel.volume},
  SubTabTeknikal.stochRsi: {JenisPanel.stochRsi},
  SubTabTeknikal.macd: {JenisPanel.macd, JenisPanel.histogram},
};

/// Nama deret acuan per sub tab (Chart tidak punya acuan).
const Map<SubTabTeknikal, List<String>> _deretAcuan = {
  SubTabTeknikal.stochRsi: ['k', 'd'],
  SubTabTeknikal.macd: ['garis', 'sinyal', 'histogram'],
};

KartuContoh _uraiKartu(PembacaJson pk, SubTabTeknikal subTab) {
  final m = pk.peta();
  final id = pk.anak('id', m['id']).teks();
  // Lokasi galat berikutnya menyebut id supaya mudah dicari di JSON.
  final p = PembacaJson(pk.berkas, '${pk.lokasi} ($id)', m);

  final panel = p.anak('panel', m['panel']).pilihan(JenisPanel.values);
  if (!_panelSah[subTab]!.contains(panel)) {
    p.anak('panel', panel.name).galat('tidak berlaku untuk ${subTab.kode}');
  }

  final daftarBar = p.anak('bar', m['bar']).daftar();
  final bar = [
    for (var i = 0; i < daftarBar.length; i++)
      uraiBarContoh(p.anak('bar[$i]', daftarBar[i])),
  ];
  if (bar.isEmpty) p.anak('bar', daftarBar).galat('tidak ada bar');
  final nBar = bar.length;

  int indeks(PembacaJson pi) {
    final i = pi.bulat();
    if (i < 0 || i >= nBar) {
      pi.galat('indeks $i di luar rentang bar 0 sampai ${nBar - 1}');
    }
    return i;
  }

  List<Map<String, dynamic>> daftarPeta(String kunci) {
    final v = m[kunci];
    if (v == null) return const [];
    final d = p.anak(kunci, v).daftar();
    return [
      for (var i = 0; i < d.length; i++) p.anak('$kunci[$i]', d[i]).peta(),
    ];
  }

  final pemanasan = m['tutupPemanasan'] == null
      ? const <double>[]
      : [
          for (final (i, v)
              in p.anak('tutupPemanasan', m['tutupPemanasan']).daftar().indexed)
            p.anak('tutupPemanasan[$i]', v).desimal(),
        ];

  final garisLevel = [
    for (final (i, g) in daftarPeta('garisLevel').indexed)
      GarisLevel(
        p.anak('garisLevel[$i].harga', g['harga']).desimal(),
        p.anak('garisLevel[$i].label', g['label']).teks(),
        p
            .anak('garisLevel[$i].sisiLabel', g['sisiLabel'])
            .pilihan(SisiLabel.values),
      ),
  ];
  final garisMiring = [
    for (final (i, g) in daftarPeta('garisMiring').indexed)
      GarisMiring(
        indeks(p.anak('garisMiring[$i].i0', g['i0'])),
        p.anak('garisMiring[$i].h0', g['h0']).desimal(),
        indeks(p.anak('garisMiring[$i].i1', g['i1'])),
        p.anak('garisMiring[$i].h1', g['h1']).desimal(),
      ),
  ];
  final label = [
    for (final (i, g) in daftarPeta('label').indexed)
      LabelBar(
        indeks(p.anak('label[$i].i', g['i'])),
        p.anak('label[$i].teks', g['teks']).teks(),
        p.anak('label[$i].posisi', g['posisi']).pilihan(PosisiLabel.values),
      ),
  ];
  final garisVertikal = [
    for (final (i, g) in daftarPeta('garisVertikal').indexed)
      GarisVertikal(
        indeks(p.anak('garisVertikal[$i].i', g['i'])),
        p.anak('garisVertikal[$i].label', g['label']).teks(),
      ),
  ];

  final arah = m['arahLingkaran'] == null
      ? null
      : p
            .anak('arahLingkaran', m['arahLingkaran'])
            .pilihan(ArahLingkaran.values);
  final lingkaran = m['lingkaran'] == null
      ? const <int>[]
      : [
          for (final (i, v)
              in p.anak('lingkaran', m['lingkaran']).daftar().indexed)
            indeks(p.anak('lingkaran[$i]', v)),
        ];

  Divergensi? divergensi;
  if (m['divergensi'] != null) {
    final pd = p.anak('divergensi', m['divergensi']);
    final d = pd.peta();
    divergensi = Divergensi(
      jenis: pd.anak('jenis', d['jenis']).pilihan(JenisDivergensi.values),
      hargaI0: indeks(pd.anak('hargaI0', d['hargaI0'])),
      hargaI1: indeks(pd.anak('hargaI1', d['hargaI1'])),
      indI0: indeks(pd.anak('indI0', d['indI0'])),
      indI1: indeks(pd.anak('indI1', d['indI1'])),
      labelHarga: pd.anak('labelHarga', d['labelHarga']).teksOpsional(),
      labelIndikator: pd
          .anak('labelIndikator', d['labelIndikator'])
          .teksOpsional(),
    );
  }

  AcuanIndikator? acuan;
  final namaDeret = _deretAcuan[subTab];
  if (namaDeret != null) {
    final pa = p.anak('acuan', m['acuan']);
    final a = pa.peta();
    acuan = AcuanIndikator({
      for (final nama in namaDeret)
        nama: () {
          final pd = pa.anak(nama, a[nama]);
          final d = pd.daftar();
          if (d.length != nBar) {
            pd.galat('panjang ${d.length}, harus $nBar (jumlah bar)');
          }
          return [
            for (final (i, v) in d.indexed)
              v == null ? null : pd.anak('[$i]', v).desimal(),
          ];
        }(),
    });
  }

  final pSkala = p.anak('skalaLog', m['skalaLog']);
  final skalaLog = pSkala.desimal();
  if (skalaLog <= 0) pSkala.galat('harus lebih besar dari 0');
  final tengahLog = p.anak('tengahLog', m['tengahLog']).desimal();

  return KartuContoh(
    id: id,
    kelompok: p.anak('kelompok', m['kelompok']).teks(),
    judul: p.anak('judul', m['judul']).teks(),
    peran: p.anak('peran', m['peran']).pilihan(PeranKartu.values),
    teks: p.anak('teks', m['teks']).teks(),
    teksVolume: p.anak('teksVolume', m['teksVolume']).teksOpsional(),
    panel: panel,
    tutupPemanasan: pemanasan,
    bar: bar,
    skalaLog: skalaLog,
    tengahLog: tengahLog,
    garisLevel: garisLevel,
    garisMiring: garisMiring,
    label: label,
    arahLingkaran: arah,
    lingkaran: lingkaran,
    divergensi: divergensi,
    garisVertikal: garisVertikal,
    acuan: acuan,
  );
}

/// Membaca satu bar `[open, high, low, close, volume]` dan memeriksa urutan
/// harganya. Dipakai parser versi 1 dan versi 2.
BarContoh uraiBarContoh(PembacaJson pb) {
  final angka = pb.daftar();
  if (angka.length != 5) {
    pb.galat('harus 5 angka [open, high, low, close, volume]');
  }
  final n = [for (var j = 0; j < 5; j++) pb.anak('[$j]', angka[j]).desimal()];
  final b = BarContoh(n[0], n[1], n[2], n[3], n[4]);
  if (b.h < (b.o > b.c ? b.o : b.c)) {
    pb.galat('high lebih kecil dari open/close');
  }
  if (b.l > (b.o < b.c ? b.o : b.c)) {
    pb.galat('low lebih besar dari open/close');
  }
  if (b.v < 0) pb.galat('volume negatif');
  return b;
}

/// Pembaca satu nilai JSON beserta lokasinya, untuk pesan galat yang jelas.
/// Dipakai parser versi 1 dan versi 2.
class PembacaJson {
  /// Membuat pembaca [nilai] di [lokasi] dalam file [berkas].
  const PembacaJson(this.berkas, this.lokasi, this.nilai);

  /// Nama file aset.
  final String berkas;

  /// Lokasi di dalam JSON.
  final String lokasi;

  /// Nilai mentah.
  final Object? nilai;

  /// Pembaca untuk anak [kunci] bernilai [v].
  PembacaJson anak(String kunci, Object? v) => PembacaJson(
    berkas,
    lokasi.isEmpty
        ? kunci
        : (kunci.startsWith('[') ? '$lokasi$kunci' : '$lokasi.$kunci'),
    v,
  );

  Never galat(String alasan) => throw GalatAsetContoh(berkas, lokasi, alasan);

  Never _bukan(String jenis) => nilai == null
      ? galat('wajib ada tetapi tidak ada atau null')
      : galat('bukan $jenis');

  Map<String, dynamic> peta() {
    final v = nilai;
    return v is Map<String, dynamic> ? v : _bukan('objek JSON');
  }

  List<dynamic> daftar() {
    final v = nilai;
    return v is List ? v : _bukan('larik JSON');
  }

  String teks() {
    final v = nilai;
    if (v is! String) _bukan('teks');
    if (v.trim().isEmpty) galat('teks kosong');
    return v;
  }

  String? teksOpsional() {
    final v = nilai;
    if (v == null) return null;
    if (v is! String) _bukan('teks');
    return v.trim().isEmpty ? null : v;
  }

  double desimal() {
    final v = nilai;
    if (v is num && v.isFinite) return v.toDouble();
    return _bukan('angka');
  }

  int bulat() {
    final v = nilai;
    if (v is int) return v;
    if (v is double && v == v.truncateToDouble() && v.isFinite) {
      return v.toInt();
    }
    return _bukan('bilangan bulat');
  }

  T pilihan<T extends Enum>(List<T> nilaiSah) {
    final v = teks();
    for (final n in nilaiSah) {
      if (n.name == v) return n;
    }
    return galat(
      '"$v" bukan salah satu dari ${nilaiSah.map((n) => n.name).join(", ")}',
    );
  }
}
