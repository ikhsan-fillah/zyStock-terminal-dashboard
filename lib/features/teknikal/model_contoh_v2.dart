/// Model DATA CONTOH tab Teknikal format JSON versi 2 (enam sub tab baru,
/// lihat `docs/teknikal-edukasi/implementasi-sub-tab-baru-2026-11-27.md`
/// bagian 2) dan parser ketatnya. Dart murni, tanpa Flutter.
///
/// Format versi 1 tetap di `model_contoh.dart`. Galat, bar, garis level, garis
/// miring, label, garis vertikal, sumber, peran, dan pembaca JSON dipakai
/// bersama dari sana.
library;

import 'dart:convert';

import 'model_contoh.dart';

/// Versi format JSON grafik v2.
const int versiFormatContohV2 = 2;

/// Halaman berformat versi 2. USULAN: enum terpisah dari [SubTabTeknikal]
/// supaya bilah sub tab belum berubah sampai kartu v2 ada (tk18).
enum SubTabV2 {
  /// Pola candlestick.
  candlestick('candlestick', 'contoh_candlestick.json'),

  /// MA20 dan MA50.
  ma('ma', 'contoh_ma.json'),

  /// Bollinger, ATR, dan volume.
  bollingerAtrVolume('bollingerAtrVolume', 'contoh_bav.json'),

  /// Support dan resist pivot.
  srPivot('srPivot', 'contoh_sr_pivot.json'),

  /// Fibonacci retracement.
  fibo('fibo', 'contoh_fibo.json'),

  /// Harian dan mingguan (dua grafik per kartu).
  multiTimeframe('multiTimeframe', 'contoh_mtf.json');

  const SubTabV2(this.kode, this.berkas);

  /// Nilai field `subTab` di JSON.
  final String kode;

  /// Nama file aset di `assets/teknikal/`.
  final String berkas;

  /// Jalur aset untuk `rootBundle`.
  String get jalurAset => 'assets/teknikal/$berkas';

  /// Banyak grafik tiap kartu.
  int get grafikPerKartu => this == SubTabV2.multiTimeframe ? 2 : 1;
}

/// Nama token warna di JSON; dipetakan ke `ZyColors` oleh lapisan gambar.
enum WarnaContoh {
  /// Biru.
  accent,

  /// Kuning.
  warn,

  /// Naik.
  up,

  /// Turun.
  down,

  /// Teks terang.
  text,

  /// Abu.
  mute,

  /// Ungu.
  ml,
}

/// Nama indikator (tabel 2.1). Nama enum = nilai di JSON.
enum NamaIndikator {
  /// SMA 20 close.
  sma20,

  /// SMA 50 close.
  sma50,

  /// Pita atas dan bawah Bollinger 20·2 (hanya untuk `pita`).
  bollinger,

  /// Garis tengah Bollinger.
  bollingerTengah,

  /// (atas − bawah) ÷ tengah × 100.
  bandWidth,

  /// (close − bawah) ÷ (atas − bawah).
  persenB,

  /// ATR 14 Wilder.
  atr14,

  /// Volume ÷ SMA 20 volume.
  rasioVolume,

  /// SMA 20 volume.
  rataVolume20,
}

/// Asal garis level bila dihitung dari grafik lain.
enum SumberLevel {
  /// Dari grafik mingguan di kartu yang sama.
  grafikMingguan,
}

/// Pola garis putus: pasangan panjang garis dan celah dalam piksel.
typedef PolaPutus = List<double>;

/// Satu butir legenda di bawah grafik.
class LegendaContoh {
  /// Membuat butir legenda.
  const LegendaContoh(this.teks, this.warna, {required this.putus});

  /// Teks.
  final String teks;

  /// Warna contoh garis.
  final WarnaContoh warna;

  /// Contoh garis putus-putus.
  final bool putus;
}

/// Garis indikator di panel harga.
class GarisIndikator {
  /// Membuat garis.
  const GarisIndikator({
    required this.indikator,
    required this.warna,
    required this.putus,
    required this.tebal,
    required this.acuan,
  });

  /// Null bila bukan indikator yang dikenal rumusnya.
  final NamaIndikator? indikator;

  /// Warna garis.
  final WarnaContoh warna;

  /// Null = garis penuh.
  final PolaPutus? putus;

  /// Tebal piksel.
  final double tebal;

  /// Nilai acuan Python sepanjang bar; null = belum ada nilai.
  final List<double?> acuan;
}

/// Pita (atas dan bawah) di panel harga.
class PitaContoh {
  /// Membuat pita.
  const PitaContoh({
    required this.indikator,
    required this.atas,
    required this.bawah,
  });

  /// [NamaIndikator.bollinger] atau null.
  final NamaIndikator? indikator;

  /// Acuan pita atas.
  final List<double?> atas;

  /// Acuan pita bawah.
  final List<double?> bawah;
}

/// Garis di blok volume.
class GarisVolumeContoh {
  /// Membuat garis volume.
  const GarisVolumeContoh({
    required this.indikator,
    required this.warna,
    required this.acuan,
  });

  /// Nama indikator atau null.
  final NamaIndikator? indikator;

  /// Warna garis.
  final WarnaContoh warna;

  /// Nilai acuan sepanjang bar.
  final List<double?> acuan;
}

/// Kotak yang melingkupi bar [i0] sampai [i1].
class KotakContoh {
  /// Membuat kotak.
  const KotakContoh(this.i0, this.i1, this.teks);

  /// Bar pertama.
  final int i0;

  /// Bar terakhir.
  final int i1;

  /// Label kotak.
  final String teks;
}

/// Lingkaran di panel harga.
class LingkaranHarga {
  /// Membuat lingkaran.
  const LingkaranHarga(this.i, this.harga);

  /// Indeks bar.
  final int i;

  /// Harga pusat.
  final double harga;
}

/// Garis datar acuan di panel bawah.
class AcuanGaris {
  /// Membuat garis acuan.
  const AcuanGaris(this.nilai, this.teks);

  /// Nilai di skala panel.
  final double nilai;

  /// Angka di kanan.
  final String teks;
}

/// Garis di panel bawah.
class DeretPanel {
  /// Membuat deret.
  const DeretPanel({
    required this.indikator,
    required this.warna,
    required this.putus,
    required this.acuan,
  });

  /// Nama indikator atau null.
  final NamaIndikator? indikator;

  /// Warna garis.
  final WarnaContoh warna;

  /// Null = garis penuh.
  final PolaPutus? putus;

  /// Nilai acuan sepanjang bar.
  final List<double?> acuan;
}

/// Batang di panel bawah; batang yang nilainya >= [ambang] disorot.
class BatangPanel {
  /// Membuat batang.
  const BatangPanel({
    required this.indikator,
    required this.ambang,
    required this.acuan,
  });

  /// Nama indikator atau null.
  final NamaIndikator? indikator;

  /// Batas sorot. USULAN di sisi desain (tanpa sumber).
  final double ambang;

  /// Nilai acuan sepanjang bar.
  final List<double?> acuan;
}

/// Lingkaran di panel bawah.
class LingkaranPanel {
  /// Membuat lingkaran.
  const LingkaranPanel(this.i, this.nilai);

  /// Indeks bar.
  final int i;

  /// Nilai pusat di skala panel.
  final double nilai;
}

/// Panel indikator di bawah volume.
class PanelBawah {
  /// Membuat panel.
  const PanelBawah({
    required this.judul,
    required this.tinggi,
    required this.min,
    required this.maks,
    required this.acuanGaris,
    required this.deret,
    required this.batang,
    required this.lingkaran,
  });

  /// Nama panel.
  final String judul;

  /// Tinggi piksel.
  final double tinggi;

  /// Nilai di tepi bawah.
  final double min;

  /// Nilai di tepi atas.
  final double maks;

  /// Garis datar acuan.
  final List<AcuanGaris> acuanGaris;

  /// Garis.
  final List<DeretPanel> deret;

  /// Batang; null bila tidak ada.
  final BatangPanel? batang;

  /// Lingkaran.
  final List<LingkaranPanel> lingkaran;
}

/// Satu grafik: candle, volume, anotasi, dan panel bawah opsional.
class GrafikContoh {
  /// Membuat grafik.
  const GrafikContoh({
    required this.judul,
    required this.tinggiHarga,
    required this.tinggiVolume,
    required this.skalaLog,
    required this.tengahLog,
    required this.barPemanasan,
    required this.bar,
    required this.garis,
    required this.pita,
    required this.garisVolume,
    required this.garisLevel,
    required this.garisMiring,
    required this.label,
    required this.kotak,
    required this.lingkaran,
    required this.garisVertikal,
    required this.panelBawah,
    required this.hariPerMinggu,
    required this.hariPerMingguPemanasan,
    required this.sumberLevel,
  });

  /// Judul grafik; null bila kartu hanya satu grafik.
  final String? judul;

  /// Tinggi area candle (piksel).
  final double tinggiHarga;

  /// Tinggi blok volume termasuk jarak di atasnya (piksel).
  final double tinggiVolume;

  /// Lebar rentang log harga yang mengisi [tinggiHarga].
  final double skalaLog;

  /// Log harga di tengah area candle.
  final double tengahLog;

  /// Bar sebelum bar pertama yang tampil (hanya untuk menghitung).
  final List<BarContoh> barPemanasan;

  /// Bar yang tampil.
  final List<BarContoh> bar;

  /// Garis indikator di panel harga.
  final List<GarisIndikator> garis;

  /// Pita; null bila tidak ada.
  final PitaContoh? pita;

  /// Garis di blok volume; null bila tidak ada.
  final GarisVolumeContoh? garisVolume;

  /// Garis datar.
  final List<GarisLevel> garisLevel;

  /// Garis tren.
  final List<GarisMiring> garisMiring;

  /// Label bar.
  final List<LabelBar> label;

  /// Kotak.
  final List<KotakContoh> kotak;

  /// Lingkaran di panel harga.
  final List<LingkaranHarga> lingkaran;

  /// Garis vertikal.
  final List<GarisVertikal> garisVertikal;

  /// Panel bawah; null bila tidak ada.
  final PanelBawah? panelBawah;

  /// Grafik mingguan: jumlah hari bursa tiap bar tampil. Kosong untuk lainnya.
  final List<int> hariPerMinggu;

  /// Grafik mingguan: jumlah hari bursa tiap bar pemanasan.
  final List<int> hariPerMingguPemanasan;

  /// Asal garis level; null = dari grafik ini sendiri atau ilustrasi.
  final SumberLevel? sumberLevel;

  /// Pemanasan disusul bar tampil.
  List<BarContoh> get barLengkap => [...barPemanasan, ...bar];
}

/// Satu kartu versi 2.
class KartuContohV2 {
  /// Membuat kartu.
  const KartuContohV2({
    required this.id,
    required this.kelompok,
    required this.judul,
    required this.peran,
    required this.teks,
    required this.teksVolume,
    required this.legenda,
    required this.grafik,
  });

  /// Slug unik.
  final String id;

  /// Judul seksi.
  final String kelompok;

  /// Judul kartu.
  final String judul;

  /// Peran (warna strip dan judul).
  final PeranKartu peran;

  /// Penjelasan.
  final String teks;

  /// Kalimat setelah label "Volume."; null bila tidak ada.
  final String? teksVolume;

  /// Legenda di bawah grafik terakhir.
  final List<LegendaContoh> legenda;

  /// Satu grafik, atau dua (harian lalu mingguan).
  final List<GrafikContoh> grafik;
}

/// Satu halaman versi 2.
class HalamanContohV2 {
  /// Membuat halaman.
  const HalamanContohV2({
    required this.subTab,
    required this.judul,
    required this.label,
    required this.catatan,
    required this.pengantar,
    required this.judulPanelSumber,
    required this.sumber,
    required this.catatanKaki,
    required this.kartu,
  });

  /// Sub tab asal.
  final SubTabV2 subTab;

  /// Judul halaman.
  final String judul;

  /// Label kecil di atas judul.
  final String label;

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
  final List<KartuContohV2> kartu;

  /// Kartu dikelompokkan per [KartuContohV2.kelompok], urutan kemunculan
  /// pertama.
  List<(String, List<KartuContohV2>)> get seksi {
    final peta = <String, List<KartuContohV2>>{};
    for (final k in kartu) {
      (peta[k.kelompok] ??= []).add(k);
    }
    return [for (final e in peta.entries) (e.key, e.value)];
  }
}

/// Membaca [teksJson] versi 2 dari file [berkas]. Bila [harapan] diberikan,
/// field `subTab` wajib sama. Melempar [GalatAsetContoh] bila JSON rusak atau
/// tidak lolos validasi.
HalamanContohV2 uraiHalamanContohV2(
  String teksJson, {
  required String berkas,
  SubTabV2? harapan,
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
  if (versi != versiFormatContohV2) {
    p
        .anak('versi', versi)
        .galat(
          'versi $versi tidak dikenal (app membaca versi $versiFormatContohV2)',
        );
  }

  final kodeSub = p.anak('subTab', m['subTab']).teks();
  final cocok = SubTabV2.values.where((s) => s.kode == kodeSub);
  if (cocok.isEmpty) {
    p.anak('subTab', kodeSub).galat('"$kodeSub" tidak dikenal');
  }
  final subTab = cocok.first;
  if (harapan != null && subTab != harapan) {
    p.anak('subTab', kodeSub).galat('diharapkan "${harapan.kode}"');
  }

  final idTerpakai = <String>{};
  final kartu = _daftarWajib(p, m, 'kartu', (pk) {
    final k = _uraiKartu(pk, subTab);
    if (!idTerpakai.add(k.id)) pk.galat('id "${k.id}" kembar');
    return k;
  });
  if (kartu.isEmpty) p.anak('kartu', m['kartu']).galat('tidak ada kartu');

  return HalamanContohV2(
    subTab: subTab,
    judul: p.anak('judul', m['judul']).teks(),
    label: p.anak('label', m['label']).teks(),
    catatan: p.anak('catatan', m['catatan']).teks(),
    pengantar: p.anak('pengantar', m['pengantar']).teks(),
    judulPanelSumber: p.anak('judulPanelSumber', m['judulPanelSumber']).teks(),
    sumber: _daftarWajib(p, m, 'sumber', (ps) {
      final ms = ps.peta();
      return SumberContoh(
        ps.anak('judul', ms['judul']).teksOpsional(),
        ps.anak('isi', ms['isi']).teks(),
      );
    }),
    catatanKaki: p.anak('catatanKaki', m['catatanKaki']).teksOpsional(),
    kartu: kartu,
  );
}

/// Larik [kunci] yang wajib ada; tiap isinya dibaca [satu].
List<T> _daftarWajib<T>(
  PembacaJson p,
  Map<String, dynamic> m,
  String kunci,
  T Function(PembacaJson) satu,
) {
  final d = p.anak(kunci, m[kunci]).daftar();
  return List.unmodifiable([
    for (var i = 0; i < d.length; i++) satu(p.anak('$kunci[$i]', d[i])),
  ]);
}

/// Larik objek [kunci] yang boleh tidak ada (dianggap kosong, sama dengan v1).
List<T> _daftarObjek<T>(
  PembacaJson p,
  Map<String, dynamic> m,
  String kunci,
  T Function(PembacaJson, Map<String, dynamic>) satu,
) {
  if (m[kunci] == null) return const [];
  return _daftarWajib(p, m, kunci, (pi) => satu(pi, pi.peta()));
}

KartuContohV2 _uraiKartu(PembacaJson pk, SubTabV2 subTab) {
  final m = pk.peta();
  final id = pk.anak('id', m['id']).teks();
  // Lokasi galat berikutnya menyebut id supaya mudah dicari di JSON.
  final p = PembacaJson(pk.berkas, '${pk.lokasi} ($id)', m);

  var urutan = 0;
  final grafik = _daftarWajib(
    p,
    m,
    'grafik',
    (pg) => _uraiGrafik(pg, subTab, urutan++),
  );
  if (grafik.length != subTab.grafikPerKartu) {
    p
        .anak('grafik', grafik)
        .galat(
          '${grafik.length} grafik, ${subTab.kode} harus '
          '${subTab.grafikPerKartu}',
        );
  }

  return KartuContohV2(
    id: id,
    kelompok: p.anak('kelompok', m['kelompok']).teks(),
    judul: p.anak('judul', m['judul']).teks(),
    peran: p.anak('peran', m['peran']).pilihan(PeranKartu.values),
    teks: p.anak('teks', m['teks']).teks(),
    teksVolume: p.anak('teksVolume', m['teksVolume']).teksOpsional(),
    legenda: _daftarObjek(p, m, 'legenda', (pl, l) {
      final putus = l['putus'];
      if (putus is! bool) pl.anak('putus', putus).galat('bukan true/false');
      return LegendaContoh(
        pl.anak('teks', l['teks']).teks(),
        pl.anak('warna', l['warna']).pilihan(WarnaContoh.values),
        putus: putus,
      );
    }),
    grafik: grafik,
  );
}

/// [urutan] 1 pada multiTimeframe adalah grafik mingguan.
GrafikContoh _uraiGrafik(PembacaJson p, SubTabV2 subTab, int urutan) {
  final m = p.peta();

  final pemanasan = _daftarWajib(p, m, 'barPemanasan', uraiBarContoh);
  final bar = _daftarWajib(p, m, 'bar', uraiBarContoh);
  if (bar.isEmpty) p.anak('bar', m['bar']).galat('tidak ada bar');
  final nBar = bar.length;

  int indeks(PembacaJson pi) {
    final i = pi.bulat();
    if (i < 0 || i >= nBar) {
      pi.galat('indeks $i di luar rentang bar 0 sampai ${nBar - 1}');
    }
    return i;
  }

  double positif(String kunci) {
    final pn = p.anak(kunci, m[kunci]);
    final v = pn.desimal();
    if (v <= 0) pn.galat('harus lebih besar dari 0');
    return v;
  }

  List<double?> acuan(PembacaJson pa) {
    final d = pa.daftar();
    if (d.length != nBar) {
      pa.galat('panjang ${d.length}, harus $nBar (jumlah bar)');
    }
    return List.unmodifiable([
      for (final (i, v) in d.indexed)
        v == null ? null : pa.anak('[$i]', v).desimal(),
    ]);
  }

  NamaIndikator? indikator(PembacaJson pi) =>
      pi.nilai == null ? null : pi.pilihan(NamaIndikator.values);

  // Indikator untuk satu deret. `bollinger` berarti sepasang pita, jadi
  // tidak sah sebagai garis tunggal.
  NamaIndikator? tunggal(PembacaJson pi) {
    final n = indikator(pi);
    if (n == NamaIndikator.bollinger) {
      pi.galat('"bollinger" hanya untuk pita');
    }
    return n;
  }

  WarnaContoh warna(PembacaJson pw, Map<String, dynamic> o) =>
      pw.anak('warna', o['warna']).pilihan(WarnaContoh.values);

  PolaPutus? putus(PembacaJson pu) {
    if (pu.nilai == null) return null;
    final angka = [
      for (final s in pu.teks().trim().split(RegExp(r'\s+')))
        double.tryParse(s),
    ];
    if (angka.length.isOdd || angka.any((a) => a == null || !(a > 0))) {
      pu.galat('pola putus harus pasangan angka positif, mis. "5 3"');
    }
    return List.unmodifiable(angka.cast<double>());
  }

  PitaContoh? pita;
  if (m['pita'] != null) {
    final pp = p.anak('pita', m['pita']);
    final o = pp.peta();
    final pn = pp.anak('indikator', o['indikator']);
    final nama = indikator(pn);
    if (nama != null && nama != NamaIndikator.bollinger) {
      pn.galat('pita hanya mengenal "bollinger"');
    }
    pita = PitaContoh(
      indikator: nama,
      atas: acuan(pp.anak('atas', o['atas'])),
      bawah: acuan(pp.anak('bawah', o['bawah'])),
    );
  }

  GarisVolumeContoh? garisVolume;
  if (m['garisVolume'] != null) {
    final pv = p.anak('garisVolume', m['garisVolume']);
    final o = pv.peta();
    garisVolume = GarisVolumeContoh(
      indikator: tunggal(pv.anak('indikator', o['indikator'])),
      warna: warna(pv, o),
      acuan: acuan(pv.anak('acuan', o['acuan'])),
    );
  }

  PanelBawah? panelBawah;
  if (m['panelBawah'] != null) {
    final pp = p.anak('panelBawah', m['panelBawah']);
    final o = pp.peta();
    final min = pp.anak('min', o['min']).desimal();
    final maks = pp.anak('maks', o['maks']).desimal();
    if (maks <= min) pp.anak('maks', maks).galat('harus lebih besar dari min');
    final pt = pp.anak('tinggi', o['tinggi']);
    final tinggi = pt.desimal();
    if (tinggi <= 0) pt.galat('harus lebih besar dari 0');

    BatangPanel? batang;
    if (o['batang'] != null) {
      final pb = pp.anak('batang', o['batang']);
      final b = pb.peta();
      batang = BatangPanel(
        indikator: tunggal(pb.anak('indikator', b['indikator'])),
        ambang: pb.anak('ambang', b['ambang']).desimal(),
        acuan: acuan(pb.anak('acuan', b['acuan'])),
      );
    }

    panelBawah = PanelBawah(
      judul: pp.anak('judul', o['judul']).teks(),
      tinggi: tinggi,
      min: min,
      maks: maks,
      acuanGaris: _daftarObjek(
        pp,
        o,
        'acuanGaris',
        (pa, a) => AcuanGaris(
          pa.anak('nilai', a['nilai']).desimal(),
          pa.anak('teks', a['teks']).teks(),
        ),
      ),
      deret: _daftarObjek(
        pp,
        o,
        'deret',
        (pd, d) => DeretPanel(
          indikator: tunggal(pd.anak('indikator', d['indikator'])),
          warna: warna(pd, d),
          putus: putus(pd.anak('putus', d['putus'])),
          acuan: acuan(pd.anak('acuan', d['acuan'])),
        ),
      ),
      batang: batang,
      lingkaran: _daftarObjek(
        pp,
        o,
        'lingkaran',
        (pl, l) => LingkaranPanel(
          indeks(pl.anak('i', l['i'])),
          pl.anak('nilai', l['nilai']).desimal(),
        ),
      ),
    );
  }

  // Grafik mingguan: jumlah hari tiap minggu, sejajar bar dan pemanasan.
  final mingguan = subTab == SubTabV2.multiTimeframe && urutan == 1;
  List<int> hari(String kunci, int panjang) {
    if (!mingguan) return const [];
    final hasil = _daftarWajib(p, m, kunci, (ph) {
      final h = ph.bulat();
      if (h <= 0) ph.galat('jumlah hari harus lebih besar dari 0');
      return h;
    });
    if (hasil.length != panjang) {
      p
          .anak(kunci, hasil)
          .galat('panjang ${hasil.length}, harus $panjang (jumlah bar)');
    }
    return hasil;
  }

  return GrafikContoh(
    judul: p.anak('judul', m['judul']).teksOpsional(),
    tinggiHarga: positif('tinggiHarga'),
    tinggiVolume: positif('tinggiVolume'),
    skalaLog: positif('skalaLog'),
    tengahLog: p.anak('tengahLog', m['tengahLog']).desimal(),
    barPemanasan: pemanasan,
    bar: bar,
    garis: _daftarObjek(p, m, 'garis', (pg, g) {
      final pt = pg.anak('tebal', g['tebal']);
      final tebal = pt.desimal();
      if (tebal <= 0) pt.galat('harus lebih besar dari 0');
      return GarisIndikator(
        indikator: tunggal(pg.anak('indikator', g['indikator'])),
        warna: warna(pg, g),
        putus: putus(pg.anak('putus', g['putus'])),
        tebal: tebal,
        acuan: acuan(pg.anak('acuan', g['acuan'])),
      );
    }),
    pita: pita,
    garisVolume: garisVolume,
    garisLevel: _daftarObjek(
      p,
      m,
      'garisLevel',
      (pg, g) => GarisLevel(
        pg.anak('harga', g['harga']).desimal(),
        pg.anak('label', g['label']).teks(),
        pg.anak('sisiLabel', g['sisiLabel']).pilihan(SisiLabel.values),
      ),
    ),
    garisMiring: _daftarObjek(
      p,
      m,
      'garisMiring',
      (pg, g) => GarisMiring(
        indeks(pg.anak('i0', g['i0'])),
        pg.anak('h0', g['h0']).desimal(),
        indeks(pg.anak('i1', g['i1'])),
        pg.anak('h1', g['h1']).desimal(),
      ),
    ),
    label: _daftarObjek(
      p,
      m,
      'label',
      (pl, l) => LabelBar(
        indeks(pl.anak('i', l['i'])),
        pl.anak('teks', l['teks']).teks(),
        pl.anak('posisi', l['posisi']).pilihan(PosisiLabel.values),
      ),
    ),
    kotak: _daftarObjek(p, m, 'kotak', (pk, k) {
      final i0 = indeks(pk.anak('i0', k['i0']));
      final i1 = indeks(pk.anak('i1', k['i1']));
      if (i1 < i0) pk.anak('i1', i1).galat('lebih kecil dari i0');
      return KotakContoh(i0, i1, pk.anak('teks', k['teks']).teks());
    }),
    lingkaran: _daftarObjek(
      p,
      m,
      'lingkaran',
      (pl, l) => LingkaranHarga(
        indeks(pl.anak('i', l['i'])),
        pl.anak('harga', l['harga']).desimal(),
      ),
    ),
    garisVertikal: _daftarObjek(
      p,
      m,
      'garisVertikal',
      (pg, g) => GarisVertikal(
        indeks(pg.anak('i', g['i'])),
        pg.anak('label', g['label']).teks(),
      ),
    ),
    panelBawah: panelBawah,
    hariPerMinggu: hari('hariPerMinggu', nBar),
    hariPerMingguPemanasan: hari('hariPerMingguPemanasan', pemanasan.length),
    sumberLevel: m['sumberLevel'] == null
        ? null
        : p.anak('sumberLevel', m['sumberLevel']).pilihan(SumberLevel.values),
  );
}
