/// Susunan kartu tab IHSG yang bisa diatur pengguna (UX5). Murni Dart: urutan
/// dan pilihan tampil/sembunyi, disimpan lokal di HP oleh `PengaturanSeluler`
/// dan tidak pernah dikirim ke server.
///
/// Aturan:
/// - Kartu IHSG terkunci: selalu tampil dan selalu paling atas.
/// - Kartu baru yang belum ada di simpanan muncul di posisi bawaannya; kartu
///   yang sudah dihapus dari kode diabaikan.
/// - Isi simpanan yang rusak tidak pernah melempar; hasilnya susunan bawaan.
library;

import 'dart:convert';

/// Kartu di tab IHSG. Urutan deklarasi = urutan bawaan (sama dengan susunan
/// tab sebelum UX5).
enum KartuTabIhsg {
  /// Hero IHSG, chart, dan rentang. Terkunci.
  ihsg('ihsg', 'IHSG', 'Hero, chart, rentang', terkunci: true),

  /// MI4 sampai MI6. Dua petak: Watchlist bergerak dan BUY SELL.
  petakSinyal('petak_sinyal', 'Bergerak dan BUY SELL', 'Dua petak Watchlist'),

  /// WL15. Saham berbintang.
  watchlist('watchlist', 'Daftar saham', 'Broker, Watchlist, Semua'),

  /// Peta panas.
  petaPanas('peta_panas', 'Peta panas', 'Naik dan turun terbesar'),

  /// Saring saham.
  saring('saring', 'Saring saham', 'Akum, dist, sinyal, perhatian'),

  /// Teknikal IHSG.
  teknikal('teknikal', 'Teknikal IHSG', 'Stoch RSI, MA, MACD'),

  /// Rekap IHSG: kota malam (RK1).
  rekapIhsg('rekap_ihsg', 'Rekap IHSG', 'Kota malam, bulan ini dan tahun ini'),

  /// Kalender bursa (RK1).
  kalenderBursa('kalender_bursa', 'Kalender bursa', 'Naik dan turun per hari'),

  /// Status data malam ini.
  statusData('status_data', 'Status data', 'Kesegaran harga, broker, ML'),

  /// Analisa swing untuk indeks.
  swing('swing', 'Analisa swing IHSG', null),

  /// Sinyal ML untuk indeks.
  ml('ml', 'ML IHSG', null),

  /// Pasar global.
  pasarGlobal('pasar_global', 'Pasar global', null),

  /// Berita pasar.
  berita('berita', 'Berita pasar', null);

  const KartuTabIhsg(
    this.kunci,
    this.judul,
    this.keterangan, {
    this.terkunci = false,
  });

  /// Pengenal tetap untuk simpanan. Tidak boleh diubah walau judul berubah.
  final String kunci;

  /// Judul tampilan.
  final String judul;

  /// Keterangan satu baris, atau null.
  final String? keterangan;

  /// Selalu tampil dan selalu paling atas.
  final bool terkunci;

  /// Kartu dengan [kunci], atau null bila tidak dikenal.
  static KartuTabIhsg? dariKunci(Object? kunci) {
    for (final k in values) {
      if (k.kunci == kunci) return k;
    }
    return null;
  }
}

/// Urutan dan pilihan tampil kartu tab IHSG. Tak berubah.
class SusunanIhsg {
  const SusunanIhsg._(this.urut, this.sembunyi);

  /// Susunan bawaan: semua tampil, urutan deklarasi [KartuTabIhsg].
  static const SusunanIhsg bawaan = SusunanIhsg._(KartuTabIhsg.values, {});

  /// Membuat susunan dari [urut] dan [sembunyi] mentah. Kartu yang hilang
  /// ditambahkan di posisi bawaannya, duplikat dibuang, dan kartu terkunci
  /// dipaksa paling atas dan tampil.
  factory SusunanIhsg.dari(
    Iterable<KartuTabIhsg> urut,
    Iterable<KartuTabIhsg> sembunyi,
  ) {
    final hasil = <KartuTabIhsg>[];
    for (final k in urut) {
      if (!hasil.contains(k)) hasil.add(k);
    }
    // Kartu baru: di belakang kartu bawaan terdekat sebelumnya yang sudah ada.
    for (final (i, k) in KartuTabIhsg.values.indexed) {
      if (hasil.contains(k)) continue;
      var sisip = 0;
      for (var j = i - 1; j >= 0; j--) {
        final posisi = hasil.indexOf(KartuTabIhsg.values[j]);
        if (posisi >= 0) {
          sisip = posisi + 1;
          break;
        }
      }
      hasil.insert(sisip, k);
    }
    // Terkunci selalu paling atas.
    final kunci = [
      for (final k in hasil)
        if (k.terkunci) k,
    ];
    final lain = [
      for (final k in hasil)
        if (!k.terkunci) k,
    ];
    return SusunanIhsg._(List.unmodifiable([...kunci, ...lain]), {
      for (final k in sembunyi)
        if (!k.terkunci) k,
    });
  }

  /// Membaca teks JSON simpanan. Tidak pernah melempar: isi rusak memberi
  /// [bawaan], kunci tak dikenal dilewati.
  factory SusunanIhsg.dariJson(String? teks) {
    if (teks == null) return bawaan;
    final Object? isi;
    try {
      isi = jsonDecode(teks);
    } on FormatException {
      return bawaan;
    }
    if (isi is! Map) return bawaan;
    List<KartuTabIhsg> baca(Object? daftar) => daftar is List
        ? [for (final x in daftar) ?KartuTabIhsg.dariKunci(x)]
        : const [];
    return SusunanIhsg.dari(baca(isi['urut']), baca(isi['sembunyi']));
  }

  /// Semua kartu menurut urutan, termasuk yang disembunyikan. Kartu terkunci
  /// selalu di indeks 0.
  final List<KartuTabIhsg> urut;

  /// Kartu yang disembunyikan. Tidak pernah memuat kartu terkunci.
  final Set<KartuTabIhsg> sembunyi;

  /// Apakah [kartu] tampil.
  bool tampilkah(KartuTabIhsg kartu) => !sembunyi.contains(kartu);

  /// Kartu yang tampil menurut urutan.
  List<KartuTabIhsg> get tampil => [
    for (final k in urut)
      if (tampilkah(k)) k,
  ];

  /// Jumlah kartu yang tampil.
  int get jumlahTampil => urut.length - sembunyi.length;

  /// Jumlah semua kartu.
  int get jumlah => urut.length;

  /// Apakah sama dengan [bawaan].
  bool get sudahBawaan => sembunyi.isEmpty && _sama(urut, KartuTabIhsg.values);

  /// Memindahkan kartu di indeks [dari] ke indeks [ke] (indeks akhir sesudah
  /// dicabut). Kartu terkunci tidak bisa dipindah dan tidak ada kartu yang
  /// bisa menggeser kartu terkunci dari paling atas.
  SusunanIhsg pindah(int dari, int ke) {
    if (dari < 0 || dari >= urut.length) return this;
    if (urut[dari].terkunci) return this;
    final tujuan = ke.clamp(_awalBisaPindah, urut.length - 1);
    if (tujuan == dari) return this;
    final baru = [...urut];
    final k = baru.removeAt(dari);
    baru.insert(tujuan, k);
    return SusunanIhsg._(List.unmodifiable(baru), sembunyi);
  }

  /// Menampilkan atau menyembunyikan [kartu]. Kartu terkunci tidak berubah.
  SusunanIhsg atur(KartuTabIhsg kartu, {required bool tampil}) {
    if (kartu.terkunci || tampilkah(kartu) == tampil) return this;
    final baru = {...sembunyi};
    tampil ? baru.remove(kartu) : baru.add(kartu);
    return SusunanIhsg._(urut, baru);
  }

  /// Kembali ke susunan awal.
  SusunanIhsg kembalikan() => bawaan;

  /// Indeks pertama yang boleh ditempati kartu yang dipindah (di bawah kartu
  /// terkunci).
  int get _awalBisaPindah => urut.where((k) => k.terkunci).length;

  /// Teks JSON untuk disimpan.
  String keJson() => jsonEncode({
    'urut': [for (final k in urut) k.kunci],
    'sembunyi': [for (final k in sembunyi) k.kunci],
  });

  static bool _sama(List<KartuTabIhsg> a, List<KartuTabIhsg> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }
}
