/// Mesin notifikasi jam bursa (MN4 sampai MN8, MN10, MN13, MN14). Dart murni,
/// tanpa jam komputer. Hitungannya memakai [sahamBergerak] dan
/// [barisSementara]; tidak ada rumus kedua. Bukan sinyal (MN15).
library;

import '../../data/models/catatan_maju.dart';
import '../../data/models/harga_siang.dart';
import '../buy_sell/calon.dart';
import '../buy_sell/tabel_peluang.dart' show SisiTitik;
import '../buy_sell/teks_siang.dart' show jamWib, waktuHargaTerbaru;
import '../format/format_angka.dart';
import '../pemindai/saham_bergerak.dart';
import '../status/freshness_status.dart';

/// MN5 (U). Harga titik paling rendah yang dikabarkan.
const double titikMinimalNotifikasi = 50;

/// MN8. Tanda paling banyak yang ditulis.
const int maksTandaNotifikasi = 2;

const double _eps = 1e-9;

/// Daftar yang sudah dikabarkan pada satu hari (MN12).
class DaftarBursa {
  const DaftarBursa({
    this.tanggal = '',
    this.batas,
    this.gerak = const {},
    this.tanda = const {},
    this.gugur = const {},
  });

  /// Tanggal WIB `yyyy-mm-dd`; kosong = belum ada catatan.
  final String tanggal;

  /// MN13. Batas saat dicatat.
  final int? batas;

  /// `KODE|1` atau `KODE|-1`.
  final Set<String> gerak;

  /// `KODE|buy` atau `KODE|sell`.
  final Set<String> tanda;

  /// Tanda yang gugurnya sudah dikabarkan.
  final Set<String> gugur;

  Map<String, dynamic> toJson() => {
    'tanggal': tanggal,
    'batas': batas,
    'gerak': gerak.toList(),
    'tanda': tanda.toList(),
    'gugur': gugur.toList(),
  };

  /// Isi rusak dianggap daftar kosong; tidak melempar.
  factory DaftarBursa.dariJson(Object? isi) {
    if (isi case {
      'tanggal': final String tanggal,
      'batas': final int? batas,
      'gerak': final List<dynamic> gerak,
      'tanda': final List<dynamic> tanda,
      'gugur': final List<dynamic> gugur,
    }) {
      return DaftarBursa(
        tanggal: tanggal,
        batas: batas,
        gerak: {...gerak.whereType<String>()},
        tanda: {...tanda.whereType<String>()},
        gugur: {...gugur.whereType<String>()},
      );
    }
    return const DaftarBursa();
  }
}

/// Satu tanda sementara di notifikasi.
typedef TandaNotifikasi = ({
  String kode,
  SisiTitik sisi,
  double? jarak,
  double harga,
  double titik,
});

/// Isi satu notifikasi.
class NotifikasiBursa {
  const NotifikasiBursa({
    required this.judul,
    this.barisGerak = const [],
    this.tanda = const [],
    this.gugur = const [],
  });

  final String judul;

  /// MN7. Kepala dan nama per arah, berselang-seling.
  final List<String> barisGerak;

  /// Tanda sementara baru, jarak terbesar dulu.
  final List<TandaNotifikasi> tanda;

  /// MN10.
  final List<TandaNotifikasi> gugur;

  /// Seluruh baris badan notifikasi.
  List<String> get baris => [
    ...barisGerak,
    // MN8.
    for (final t in tanda.take(maksTandaNotifikasi)) ...[
      '${_panah(t.sisi)} ${_sisi(t.sisi)} sementara',
      '${t.kode}, harga ${formatHargaKode(t.kode, t.harga)} dari titik '
          '${formatHargaKode(t.kode, t.titik)}',
    ],
    if (tanda.length > maksTandaNotifikasi)
      'dan ${tanda.length - maksTandaNotifikasi} lainnya',
    // MN10.
    for (final t in gugur) ...[
      '✕ ${_sisi(t.sisi)} ${t.kode}',
      'Titik ${formatHargaKode(t.kode, t.titik)} sudah ditembus. Tanda ini '
          'tidak kembali hari ini.',
    ],
  ];
}

String _sisi(SisiTitik s) => s == SisiTitik.buy ? 'BUY' : 'SELL';

// MU2. Teks sistem tidak bisa memuat ikon di tengah kalimat (USULAN).
String _panah(SisiTitik s) => s == SisiTitik.buy ? '▲' : '▼';

/// MN7. Baris gerak. [naik] dan [turun] sudah urut dari yang terbesar. Arah
/// yang lebih banyak di atas; bila sama, naik di atas (USULAN).
List<String> barisGerakNotifikasi({
  required int batas,
  required List<(String, double)> naik,
  required List<(String, double)> turun,
}) {
  final duaArah = naik.isNotEmpty && turun.isNotEmpty;
  List<String> arah(List<(String, double)> d, int tanda) {
    if (d.isEmpty) return const [];
    final kepala = StringBuffer(
      '${tanda > 0 ? '▲' : '▼'} ${d.length} ${tanda > 0 ? 'naik' : 'turun'} '
      '$batas% ke atas',
    );
    // Hitungan tambahan hanya untuk 5 dan 10 yang lebih besar dari batas.
    for (final ambang in const [5, 10]) {
      if (ambang <= batas) continue;
      final n = d.where((x) => x.$2 * tanda >= ambang - _eps).length;
      if (n > 0) kepala.write(', $n lewat $ambang%');
    }
    return [
      '$kepala',
      [
        for (final (kode, persen) in d.take(duaArah ? 2 : 3))
          '$kode ${formatPersen(persen, 1)}',
      ].join(', '),
    ];
  }

  return turun.length > naik.length
      ? [...arah(turun, -1), ...arah(naik, 1)]
      : [...arah(naik, 1), ...arah(turun, -1)];
}

/// Hasil satu pemeriksaan. [daftar] disimpan SESUDAH notifikasi berhasil
/// tampil (MN12); tanpa notifikasi langsung disimpan.
typedef HasilPeriksaBursa = ({
  NotifikasiBursa? notifikasi,
  DaftarBursa daftar,
  List<(String, int)> baru,
});

/// MN5 (U). Cukup jauh dari titiknya untuk dikabarkan pada [menitWib].
bool _cukupJauh(double? jarak, int menitWib) {
  if (menitWib >= 15 * 60) return true;
  if (jarak == null) return false;
  return jarak >= (menitWib >= 13 * 60 + 30 ? 0.25 : 0.5) - _eps;
}

/// Satu pemeriksaan. [hariIni] tanggal WIB; [sekarang] instan.
HasilPeriksaBursa periksaBursa({
  required Iterable<String> watchlist,
  required Map<String, HargaSiang> harga,
  required Map<String, List<PotretSiang>> potret,
  required List<TitikSiang>? titik,
  required DateTime? refDate,
  required DateTime hariIni,
  required DateTime sekarang,
  required FreshnessStatus status,
  required int batas,
  required bool kabarGerak,
  required bool kabarTanda,
  required bool kabarGugur,
  required DaftarBursa daftar,
}) {
  // MN11. Diam, daftar tidak diubah.
  if (status == FreshnessStatus.basi ||
      status == FreshnessStatus.kosong ||
      status == FreshnessStatus.dimatikan) {
    return (notifikasi: null, daftar: daftar, baru: const []);
  }
  final milik = watchlist.toSet();
  final tanggal =
      '${hariIni.year}-${'${hariIni.month}'.padLeft(2, '0')}-'
      '${'${hariIni.day}'.padLeft(2, '0')}';
  final lama = daftar.tanggal == tanggal ? daftar : const DaftarBursa();

  // MN4, MN13.
  final gerak = sahamBergerak(
    kode: milik,
    harga: harga,
    hariIni: hariIni,
    batas: batas,
  );
  final kini = <String, (String, int)>{
    if (kabarGerak) ...{
      for (final s in gerak.naik.sekarang) '${s.kode}|1': (s.kode, 1),
      for (final s in gerak.turun.sekarang) '${s.kode}|-1': (s.kode, -1),
    },
  };
  final gantiBatas = lama.batas != null && lama.batas != batas;
  final baru = <(String, int)>[
    if (!gantiBatas)
      for (final e in kini.entries)
        if (!lama.gerak.contains(e.key)) e.value,
  ]..sort((a, b) => a.$1.compareTo(b.$1));

  // MN5, MN10. Hanya Titik balik.
  final w = sekarang.toUtc().add(const Duration(hours: 7));
  final menit = w.hour * 60 + w.minute;
  final sementara =
      barisSementara(
        titik: titik == null
            ? null
            : [
                for (final t in titik)
                  if (milik.contains(t.kode)) t,
              ],
        refDate: refDate,
        harga: harga,
        potret: potret,
        hariIni: hariIni,
        status: status,
      ) ??
      const <BarisSementara>[];
  TandaNotifikasi butir(BarisSementara b) => (
    kode: b.titik.kode,
    sisi: b.titik.sisi,
    jarak: b.jarak,
    harga: b.harga.harga,
    titik: b.titik.hargaTitik,
  );
  String kunci(BarisSementara b) => '${b.titik.kode}|${b.titik.sisi.name}';
  final tandaBaru = <String, TandaNotifikasi>{
    if (kabarTanda)
      for (final b in sementara)
        if (!b.gugur &&
            b.titik.hargaTitik >= titikMinimalNotifikasi &&
            !lama.tanda.contains(kunci(b)) &&
            _cukupJauh(b.jarak, menit))
          kunci(b): butir(b),
  };
  final gugurBaru = <String, TandaNotifikasi>{
    if (kabarGugur)
      for (final b in sementara)
        if (b.gugur &&
            lama.tanda.contains(kunci(b)) &&
            !lama.gugur.contains(kunci(b)))
          kunci(b): butir(b),
  };

  final hasilDaftar = DaftarBursa(
    tanggal: tanggal,
    batas: batas,
    gerak: {...lama.gerak, ...kini.keys},
    tanda: {...lama.tanda, ...tandaBaru.keys},
    gugur: {...lama.gugur, ...gugurBaru.keys},
  );
  if (baru.isEmpty && tandaBaru.isEmpty && gugurBaru.isEmpty) {
    return (notifikasi: null, daftar: hasilDaftar, baru: const []);
  }

  final terbaru = waktuHargaTerbaru([
    for (final k in milik) ?harga[k],
  ], hariIni);
  final jam = terbaru == null ? teksKosong : jamWib(terbaru);
  final tanda = tandaBaru.values.toList()
    ..sort((a, b) {
      final c = (b.jarak ?? double.negativeInfinity).compareTo(
        a.jarak ?? double.negativeInfinity,
      );
      return c != 0 ? c : a.kode.compareTo(b.kode);
    });
  final gugur = gugurBaru.values.toList();
  // MN7: semua saham yang sekarang lewat batas, bukan hanya yang baru.
  final naik = [
    if (kabarGerak)
      for (final s in gerak.naik.sekarang) (s.kode, s.ubah),
  ];
  final turun = [
    if (kabarGerak)
      for (final s in gerak.turun.sekarang) (s.kode, s.ubah),
  ];
  final String judul;
  if (naik.isNotEmpty || turun.isNotEmpty) {
    judul = '${naik.length} naik, ${turun.length} turun, harga $jam';
  } else if (tanda.isNotEmpty) {
    judul = 'Tanda sementara, harga $jam';
  } else {
    final sisi = {for (final t in gugur) t.sisi};
    judul =
        '${sisi.length == 1 ? _sisi(sisi.single) : 'Tanda'} sementara gugur, '
        'harga $jam';
  }
  return (
    notifikasi: NotifikasiBursa(
      judul: judul,
      barisGerak: barisGerakNotifikasi(batas: batas, naik: naik, turun: turun),
      tanda: tanda,
      gugur: gugur,
    ),
    daftar: hasilDaftar,
    baru: baru,
  );
}
