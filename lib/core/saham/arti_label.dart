/// Teks Arti label (DD44 sampai DD48). Satu-satunya tempat penjelasan label
/// (DD46): panel, sel bar saham, dan halaman lain merujuk ke sini. Teksnya
/// disalin persis dari `ukuran/04*.md` (DD45). Entri "Sementara", "BUY dan SELL", dan
/// "Harga siang" dari paket BUY SELL (LB11). Dart murni.
library;

/// Tiga tab panel Arti label.
enum TabArti {
  /// Label yang menempel pada saham.
  label('Label saham'),

  /// Status kesegaran data.
  status('Status data'),

  /// Angka yang perlu penjelasan.
  angka('Angka');

  const TabArti(this.nama);

  /// Teks tab.
  final String nama;
}

/// Gaya tag contoh di entri. Warnanya ditentukan tampilan.
enum GayaTagArti {
  /// Hijau.
  naik,

  /// Merah.
  turun,

  /// Kuning.
  peringatan,

  /// Netral berlatar.
  netral,

  /// Biru (Berbalik, ENTRY).
  biru,

  /// Berbingkai tanpa latar (contoh angka).
  bingkai,

  /// Tanda B.
  tandaB,

  /// Hijau berlatar dan berbingkai (contoh tanda BUY).
  naikTegas,

  /// Merah berlatar dan berbingkai (contoh tanda SELL).
  turunTegas,

  /// Berbingkai hijau tanpa latar (tanda sementara BUY).
  naikGaris,

  /// Berbingkai merah tanpa latar (tanda sementara SELL).
  turunGaris,
}

/// Satu tag contoh.
typedef TagArti = ({String teks, GayaTagArti gaya});

/// Tempat yang dibuka "Lihat di" (DD47).
enum TujuanArti {
  /// Detail saham, panel Teknikal.
  teknikalDetail,

  /// Detail saham, sub tab Broker.
  brokerDetail,

  /// Detail saham, sub tab Jenuh bawah.
  jenuhDetail,

  /// IHSG, Pemindai saham.
  pemindaiIhsg,

  /// Analisa swing, sub tab Analisa.
  analisaSwing,

  /// Belajar teknikal, sub tab Stoch RSI.
  stochRsi,

  /// Detail saham, sub tab Analisa.
  analisaDetail,

  /// Analisa swing, sub tab Jurnal dan evaluasi.
  jurnalSwing,

  /// Detail saham, sub tab BUY SELL.
  buySellDetail,

  /// Tab BUY SELL, sub tab Calon hari ini.
  calonHariIni,
}

/// Satu entri Arti label.
class EntriArti {
  /// Membuat entri.
  const EntriArti({
    required this.id,
    required this.judul,
    required this.tag,
    required this.isi,
    this.catatan,
    this.lihat,
  });

  /// Pengenal tetap (dipakai sel bar saham).
  final String id;

  /// Judul entri.
  final String judul;

  /// Tag contoh di samping judul.
  final List<TagArti> tag;

  /// Penjelasan utama.
  final String isi;

  /// Keterbatasan atau catatan, lebih redup.
  final String? catatan;

  /// Tautan "Lihat di"; null = tanpa tautan.
  final ({String teks, TujuanArti tujuan})? lihat;
}

/// Judul panel dan teks tombol di baris tab.
const String judulArtiLabel = 'Arti label';

/// Awalan tautan tiap entri.
const String awalanLihatDi = 'Lihat di';

/// DD35. Keterangan singkat (tooltip) sel bar saham.
const Map<String, String> keteranganSel = {
  'sinyal': 'Skor aturan teknikal, bukan prediksi',
  'big': 'Kelompok broker besar',
  'ritel': 'Kelompok broker ritel',
  'jenuh': 'Kondisi, bukan sinyal beli',
};

/// Entri tiap tab, urut seperti kanvas.
const Map<TabArti, List<EntriArti>> entriArti = {
  TabArti.label: [
    EntriArti(
      id: 'sementara',
      judul: 'Sementara',
      tag: [
        (teks: '▲ BUY sementara', gaya: GayaTagArti.naikGaris),
        (teks: '▼ SELL sementara', gaya: GayaTagArti.turunGaris),
        (teks: '✕ BUY gugur', gaya: GayaTagArti.netral),
      ],
      isi:
          'Tanda yang dihitung dari harga siang ini, sebelum bursa tutup. Bisa '
          'gugur kapan saja. Sekali gugur, tidak muncul lagi hari itu.',
      catatan:
          'Belum punya persen. Persen dihitung sesudah penutupan, sekitar '
          '20.00 WIB. Bukan saran beli atau jual.',
      lihat: (
        teks: 'BUY SELL, Sementara hari ini',
        tujuan: TujuanArti.calonHariIni,
      ),
    ),
    EntriArti(
      id: 'sinyal',
      judul: 'Sinyal',
      tag: [
        (teks: '↗ NAIK +4/6', gaya: GayaTagArti.naik),
        (teks: '→ NETRAL 0/6', gaya: GayaTagArti.netral),
        (teks: '↘ TURUN −4/6', gaya: GayaTagArti.turun),
      ],
      isi:
          'Skor aturan dari harga terhadap MA20, MA20 terhadap MA50, Stoch '
          'RSI, MACD, dan volume. Bila data broker lengkap, Big player dan '
          'Ritel ikut dihitung.',
      catatan:
          'NAIK bila skor setengah nilai penuh atau lebih. Aturan ini belum '
          'di-backtest dan bukan prediksi.',
      lihat: (
        teks: 'Detail saham, panel Teknikal',
        tujuan: TujuanArti.teknikalDetail,
      ),
    ),
    EntriArti(
      id: 'big',
      judul: 'Big player',
      tag: [
        (teks: '▲ AKUM 7D·1M', gaya: GayaTagArti.naik),
        (teks: '▼ DIST 7D·1M', gaya: GayaTagArti.turun),
      ],
      isi:
          'Kelompok broker besar. AKUM berarti net beli, DIST berarti net '
          'jual, pada rentang yang ditulis.',
      catatan:
          'Disebut konsisten bila 7D dan 1M sama. Hanya untuk saham bertanda '
          'B.',
      lihat: (
        teks: 'Detail saham, tab Broker',
        tujuan: TujuanArti.brokerDetail,
      ),
    ),
    EntriArti(
      id: 'ritel',
      judul: 'Ritel',
      tag: [
        (teks: '▲ AKUM 7D·1M', gaya: GayaTagArti.naik),
        (teks: '▼ DIST 7D·1M', gaya: GayaTagArti.turun),
      ],
      isi:
          'Kelompok broker ritel. Dihitung terpisah, bukan kebalikan dari Big '
          'player.',
      catatan: 'Hanya untuk saham bertanda B.',
      lihat: (
        teks: 'Detail saham, tab Broker',
        tujuan: TujuanArti.brokerDetail,
      ),
    ),
    EntriArti(
      id: 'jenuh',
      judul: 'Jenuh bawah',
      tag: [
        (teks: '◇ Pantau', gaya: GayaTagArti.peringatan),
        (teks: '◆ Berbalik', gaya: GayaTagArti.biru),
        (teks: '✕ Batal', gaya: GayaTagArti.netral),
      ],
      isi:
          'Pantau: harga jenuh bawah dan dekat support. Berbalik: tekanan jual '
          'mereda dan harga tutup di atas high kemarin. Batal: harga tutup di '
          'bawah support.',
      catatan:
          'Ini kondisi, bukan sinyal beli. Pada uji 2010–2026 aturan masuk '
          'dari kondisi ini rugi setelah biaya.',
      lihat: (
        teks: 'Detail saham, tab Jenuh bawah',
        tujuan: TujuanArti.jenuhDetail,
      ),
    ),
    EntriArti(
      id: 'perhatian',
      judul: 'Perhatian',
      tag: [
        (teks: 'Stoch RSI >95', gaya: GayaTagArti.peringatan),
        (teks: 'Ubah ≥4%', gaya: GayaTagArti.peringatan),
        (teks: 'Big ▲', gaya: GayaTagArti.peringatan),
      ],
      isi:
          'Saham yang perlu dilihat lebih dulu. Alasannya ditulis: Stoch RSI '
          'di atas 95 atau di bawah 5, gerak harian 4% atau lebih, atau broker '
          'konsisten.',
      catatan: 'Tidak berarti bagus atau buruk.',
      lihat: (teks: 'IHSG, Pemindai saham', tujuan: TujuanArti.pemindaiIhsg),
    ),
    EntriArti(
      id: 'swing',
      judul: 'Analisa swing',
      tag: [
        (teks: 'MENUNGGU', gaya: GayaTagArti.netral),
        (teks: 'ENTRY', gaya: GayaTagArti.biru),
        (teks: 'TP1', gaya: GayaTagArti.naik),
        (teks: 'SL', gaya: GayaTagArti.turun),
        (teks: 'TERLEWAT', gaya: GayaTagArti.peringatan),
      ],
      isi:
          'Status analisa Claude terakhir untuk saham ini. ENTRY: zona entry '
          'tersentuh. TERLEWAT: target tersentuh sebelum zona entry.',
      catatan: 'Status selain MENUNGGU dan ENTRY meminta keputusanmu.',
      lihat: (teks: 'Analisa swing', tujuan: TujuanArti.analisaSwing),
    ),
    EntriArti(
      id: 'buysell',
      judul: 'BUY dan SELL',
      tag: [
        (teks: '▲ BUY 57%', gaya: GayaTagArti.naikTegas),
        (teks: '▼ SELL 71%', gaya: GayaTagArti.turunTegas),
      ],
      isi:
          'Calon titik balik di chart. Persennya adalah peluang titik itu tetap '
          'menjadi dasar atau puncak, dihitung dari riwayat saham itu. Klik '
          'tandanya untuk melihat angka gabungan, potensi awal, dan '
          'perubahannya tiap hari.',
      catatan: 'Bukan peluang untung. Baru pasti 10 hari bursa kemudian.',
      lihat: (
        teks: 'BUY SELL, Calon hari ini',
        tujuan: TujuanArti.calonHariIni,
      ),
    ),
  ],
  TabArti.status: [
    EntriArti(
      id: 'harga-siang',
      judul: 'Harga siang',
      tag: [
        (teks: '● 13.38 WIB', gaya: GayaTagArti.naik),
        (teks: '◐ SEBAGIAN', gaya: GayaTagArti.peringatan),
        (teks: '◔ BASI', gaya: GayaTagArti.turun),
      ],
      isi:
          'Harga hari ini dari Yahoo, selalu telat sekitar 10 menit di '
          'sumbernya. Basi bila putaran terakhir lebih dari 30 menit lalu di '
          'jam bursa.',
      catatan: 'Saham yang belum ada transaksi hari ini ditulis "-".',
    ),
    EntriArti(
      id: 'segar',
      judul: 'Segar',
      tag: [(teks: '● SEGAR', gaya: GayaTagArti.naik)],
      isi: 'Data sudah sampai hari bursa terakhir.',
    ),
    EntriArti(
      id: 'sebagian',
      judul: 'Sebagian',
      tag: [(teks: '◐ SEBAGIAN', gaya: GayaTagArti.peringatan)],
      isi: 'Sebagian saham atau hari belum terambil. Yang belum ada ditulis "-".',
    ),
    EntriArti(
      id: 'basi',
      judul: 'Basi',
      tag: [(teks: '◔ BASI', gaya: GayaTagArti.turun)],
      isi:
          'Data tertinggal dari hari bursa terakhir. Angka lama tetap tampil, '
          'tetapi diredupkan.',
    ),
    EntriArti(
      id: 'kosong',
      judul: 'Kosong',
      tag: [(teks: '○ KOSONG', gaya: GayaTagArti.netral)],
      isi: 'Belum ada data yang bisa ditampilkan.',
    ),
    EntriArti(
      id: 'dimatikan',
      judul: 'Dimatikan',
      tag: [(teks: '○ DIMATIKAN', gaya: GayaTagArti.netral)],
      isi: 'Sumber data sengaja tidak diambil.',
    ),
    EntriArti(
      id: 'nol',
      judul: '0 dan -',
      tag: [
        (teks: '0', gaya: GayaTagArti.bingkai),
        (teks: '-', gaya: GayaTagArti.bingkai),
      ],
      isi: '0 berarti nilainya memang nol. "-" berarti datanya tidak ada.',
    ),
    EntriArti(
      id: 'tanda-b',
      judul: 'Tanda B',
      tag: [(teks: 'B', gaya: GayaTagArti.tandaB)],
      isi: 'Saham watchlist yang data broker hariannya dikumpulkan.',
      catatan: 'Paling banyak 10 saham.',
    ),
  ],
  TabArti.angka: [
    EntriArti(
      id: 'stochrsi',
      judul: 'Stoch RSI',
      tag: [
        (teks: '< 20 jenuh jual', gaya: GayaTagArti.netral),
        (teks: '> 80 jenuh beli', gaya: GayaTagArti.netral),
      ],
      isi:
          'Posisi RSI di antara titik terendah dan tertingginya selama 14 '
          'hari, lalu dihaluskan. Nilainya 0 sampai 100.',
      catatan: 'Jenuh beli bukan berarti pasti turun.',
      lihat: (teks: 'Teknikal, sub tab Stoch RSI', tujuan: TujuanArti.stochRsi),
    ),
    EntriArti(
      id: 'probup',
      judul: 'prob_up',
      tag: [(teks: '0,31', gaya: GayaTagArti.bingkai)],
      isi:
          'Peluang harga menyentuh batas atas lebih dulu sebelum batas bawah, '
          'bukan peluang naik.',
      catatan: 'Bandingkan dengan base_rate sekitar 0,27.',
      lihat: (
        teks: 'Detail saham, tab Analisa',
        tujuan: TujuanArti.analisaDetail,
      ),
    ),
    EntriArti(
      id: 'rr',
      judul: 'R : R',
      tag: [(teks: '1 : 2,6', gaya: GayaTagArti.bingkai)],
      isi:
          'Jarak dari entry ke TP1 dibanding jarak dari entry ke SL. 1 : 2,6 '
          'berarti potensi untung 2,6 kali risiko.',
      lihat: (teks: 'Analisa swing', tujuan: TujuanArti.analisaSwing),
    ),
    EntriArti(
      id: 'wilson',
      judul: 'Wilson 95%',
      tag: [(teks: '31–78%', gaya: GayaTagArti.bingkai)],
      isi:
          'Rentang tempat win rate sebenarnya kemungkinan besar berada. Makin '
          'sedikit analisa selesai, makin lebar rentangnya.',
      catatan: 'Di bawah 30 sampel dianggap kecil.',
      lihat: (
        teks: 'Analisa swing, Jurnal dan evaluasi',
        tujuan: TujuanArti.jurnalSwing,
      ),
    ),
    EntriArti(
      id: 'lot',
      judul: 'Lot',
      tag: [(teks: '1 lot', gaya: GayaTagArti.bingkai)],
      isi: '1 lot sama dengan 100 lembar.',
    ),
  ],
};

/// Tab dan entri dengan [id]; null bila tidak ada.
(TabArti, EntriArti)? cariEntriArti(String id) {
  for (final MapEntry(key: tab, value: daftar) in entriArti.entries) {
    for (final e in daftar) {
      if (e.id == id) return (tab, e);
    }
  }
  return null;
}
