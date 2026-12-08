/// Lapisan teks "Teknikal saham": judul kondisi, label ukuran, catatan kaki,
/// kalimat tidak ada, kalimat data kurang, dan peringatan. Dart murni, Bahasa
/// Indonesia, terpisah dari logika deteksi (domain).
///
/// Aturan isi (CLAUDE.md d, f, g): tanpa kata beli, jual, target, stop loss,
/// entry, take profit, sinyal beli, sinyal jual; nol ditulis "0" dan data yang
/// tidak ada ditulis "-"; angka berformat Indonesia; volume dalam lot.
///
/// Semua `switch` atas enum sengaja lengkap tanpa `default`, supaya kunci baru
/// di model memaksa teks baru.
library;

import '../../../core/format/format_angka.dart';
import '../../../core/format/format_tanggal.dart';
import '../domain/model_hasil.dart';

/// Peringatan tetap di bawah tab (7m).
const String peringatanEdukatif =
    'Edukatif, bukan saran investasi. Pola dan indikator dihitung dari harga '
    'harian dengan aturan tetap, bisa keliru, dan tidak diuji ke hasil nyata '
    'di halaman ini. Tidak ada angka keberhasilan dan tidak ada anjuran '
    'transaksi.';

/// Catatan di kartu Bentuk harga sampai bentuk geometris (tahap 3) selesai.
const String catatanBentukBelumLengkap =
    'Daftar bentuk yang dideteksi belum mencakup bentuk geometris (wedge, '
    'triangle, flag, dan sejenisnya).';

/// Kalimat di bawah chip ringkasan.
const String kalimatTanpaBobot =
    'Hitungan sederhana, tanpa bobot dan tanpa skor.';

/// "25 Nov".
String teksTanggal(DateTime? t) =>
    t == null ? teksKosong : '${t.day} ${namaBulanSingkat(t.month)}';

/// "Data per 25 Nov".
String teksTanggalData(DateTime? t) =>
    t == null ? 'Belum ada data harga' : 'Data per ${teksTanggal(t)}';

/// Penanda arah: bentuk bersama warna dan teks (aturan f).
String teksArah(ArahKondisi a) => switch (a) {
  ArahKondisi.naik => '▲ Naik',
  ArahKondisi.turun => '▼ Turun',
  ArahKondisi.netral => '◆ Netral',
};

/// Keyakinan pola; null untuk kondisi yang bukan pola.
String? teksKeyakinan(KeyakinanPola? k) => switch (k) {
  null => null,
  KeyakinanPola.tinggi => 'Keyakinan tinggi',
  KeyakinanPola.sedang => 'Keyakinan sedang',
  // Tidak pernah sampai ke tampilan.
  KeyakinanPola.rendah => 'Keyakinan rendah',
};

/// Chip ringkasan: "5 naik", "1 turun", "2 netral", "0 data kurang",
/// "1 tidak ada".
List<String> teksChipRingkasan(Ringkasan r) => [
  '${formatInt(r.naik)} naik',
  '${formatInt(r.turun)} turun',
  '${formatInt(r.netral)} netral',
  '${formatInt(r.dataKurang)} data kurang',
  '${formatInt(r.tidakAda)} tidak ada',
];

/// Judul kartu.
String judulKategori(KategoriTeknikal k) => switch (k) {
  KategoriTeknikal.bentukHarga => 'Bentuk harga',
  KategoriTeknikal.stochRsi => 'Stoch RSI 14·14·3·3',
  KategoriTeknikal.macd => 'MACD 12·26·9',
  KategoriTeknikal.candlestick => 'Candlestick',
  KategoriTeknikal.ma => 'MA20 dan MA50',
  KategoriTeknikal.bollinger => 'Bollinger 20, 2',
  KategoriTeknikal.srPivot => 'Support dan resist pivot',
  KategoriTeknikal.fibo => 'Fibonacci retracement',
  KategoriTeknikal.volumeAtr => 'Volume dan volatilitas',
};

/// Catatan kaki kartu: aturan arah kategori. Semua aturan arah dan ambang
/// berstatus USULAN (aturan m), jadi tertulis di catatan.
String catatanKaki(KategoriTeknikal k) => switch (k) {
  KategoriTeknikal.bentukHarga =>
    'Pola dari pivot 60 bar terakhir, dengan aturan tetap. Arah kategori '
        'mengikuti pola bila searah, netral bila campuran. Ambang USULAN, '
        'belum disetujui.',
  KategoriTeknikal.stochRsi =>
    'Arah: %K di atas %D naik, di bawah turun, sama netral. Zona tidak '
        'mengubah arah. Persilangan hanya ditampilkan bila terjadi dalam '
        '5 bar terakhir. Aturan arah USULAN.',
  KategoriTeknikal.macd =>
    'Arah: tanda histogram (di atas nol naik, di bawah nol turun). MACD '
        'selalu tertinggal dari harga. Persilangan hanya ditampilkan bila '
        'terjadi dalam 5 bar terakhir. Aturan arah USULAN.',
  KategoriTeknikal.candlestick =>
    'Hanya pola yang berakhir dalam 5 bar terakhir. Bar sesudah pola '
        'tidak dinilai. Searah: arah itu, campuran: netral. Ambang pola '
        'USULAN dan belum diverifikasi ke sumber.',
  KategoriTeknikal.ma =>
    'Arah: di atas MA20 dan MA50 naik, di bawah keduanya turun, selain '
        'itu netral. Persilangan MA20 dan MA50 ditampilkan bila terjadi '
        'dalam 10 bar terakhir. Aturan arah USULAN.',
  KategoriTeknikal.bollinger =>
    'Arah selalu netral: pita menggambarkan sebaran harga, bukan arah. '
        'Simpangan baku populasi (USULAN, belum diverifikasi ke sumber).',
  KategoriTeknikal.srPivot =>
    'Level dari pivot swing, bukan pivot klasik. Sentuhan = jumlah pivot '
        'dalam satu level. Ada support dan resist: netral; di atas semua '
        'level: naik; di bawah semua level: turun. Aturan arah USULAN.',
  KategoriTeknikal.fibo =>
    'Arah selalu netral. Level bisa berubah bila jendela berubah. Tanpa '
        'gerakan 4% atau lebih, kartu ini kosong. Aturan arah USULAN.',
  KategoriTeknikal.volumeAtr =>
    'Arah: volume sedikitnya 1,5 kali rata-rata 20 bar membuat arah '
        'mengikuti warna candle (naik atau turun), selain itu netral. '
        'Volume dalam lot. Ambang USULAN.',
};

/// Kalimat bila data cukup tetapi tidak ada yang cocok.
String kalimatTidakAda(KategoriTeknikal k) => switch (k) {
  KategoriTeknikal.bentukHarga => 'Tidak ada bentuk harga yang cocok saat ini.',
  KategoriTeknikal.stochRsi => 'Tidak ada kondisi Stoch RSI yang cocok.',
  KategoriTeknikal.macd => 'Tidak ada kondisi MACD yang cocok.',
  KategoriTeknikal.candlestick =>
    'Tidak ada pola candlestick yang berakhir dalam 5 bar terakhir.',
  KategoriTeknikal.ma => 'Tidak ada kondisi MA yang cocok.',
  KategoriTeknikal.bollinger => 'Tidak ada kondisi Bollinger yang cocok.',
  KategoriTeknikal.srPivot => 'Tidak ada level support atau resist dari pivot.',
  KategoriTeknikal.fibo =>
    'Tidak ada gerakan 4% atau lebih untuk ditarik level Fibonacci.',
  KategoriTeknikal.volumeAtr => 'Tidak ada kondisi volume yang cocok.',
};

/// "Data kurang: 9 dari 34 bar." Nilai kondisi ditulis "-" di tampilan.
String kalimatDataKurang(DataKurang d) =>
    'Data kurang: ${formatInt(d.punya)} dari ${formatInt(d.butuh)} bar.';

/// Kalimat galat; pesan berasal dari domain (sudah Bahasa Indonesia).
String kalimatGalat(Galat g) {
  final p = g.pesan.trim();
  if (p.isEmpty) return 'Tidak bisa dihitung.';
  return 'Tidak bisa dihitung: $p.';
}

/// Satu kalimat untuk hasil kategori yang bukan [Cocok].
String? kalimatTanpaKondisi(HasilKategori h) => switch (h) {
  Cocok() => null,
  TidakAda(:final kategori) => kalimatTidakAda(kategori),
  DataKurang() => kalimatDataKurang(h),
  Galat() => kalimatGalat(h),
};

/// Judul satu kondisi.
String judulKondisi(JenisKondisi j) => switch (j) {
  JenisKondisi.stochKDiAtasD => '%K di atas %D',
  JenisKondisi.stochKDiBawahD => '%K di bawah %D',
  JenisKondisi.stochKSamaD => '%K sama dengan %D',
  JenisKondisi.stochZonaAtas => '%K di atas 80',
  JenisKondisi.stochZonaTengah => '%K antara 20 dan 80',
  JenisKondisi.stochZonaBawah => '%K di bawah 20',
  JenisKondisi.macdDiAtasSinyal => 'MACD di atas sinyal',
  JenisKondisi.macdDiBawahSinyal => 'MACD di bawah sinyal',
  JenisKondisi.macdSamaSinyal => 'MACD sama dengan sinyal',
  JenisKondisi.histogramMembesar => 'Histogram membesar',
  JenisKondisi.histogramMengecil => 'Histogram mengecil',
  JenisKondisi.macdDiAtasNol => 'MACD di atas nol',
  JenisKondisi.macdDiBawahNol => 'MACD di bawah nol',
  JenisKondisi.macdTepatNol => 'MACD tepat di nol',
  JenisKondisi.diAtasKeduaMa => 'Di atas MA20 dan MA50',
  JenisKondisi.diBawahKeduaMa => 'Di bawah MA20 dan MA50',
  JenisKondisi.diAntaraMa => 'Di antara MA20 dan MA50',
  JenisKondisi.ma20DiAtasMa50 => 'MA20 di atas MA50',
  JenisKondisi.ma20DiBawahMa50 => 'MA20 di bawah MA50',
  JenisKondisi.ma20SamaMa50 => 'MA20 sama dengan MA50',
  JenisKondisi.bbDiAtasPitaAtas => 'Di atas pita atas',
  JenisKondisi.bbDekatPitaAtas => 'Dekat pita atas',
  JenisKondisi.bbDekatTengah => 'Dekat tengah pita',
  JenisKondisi.bbDekatPitaBawah => 'Dekat pita bawah',
  JenisKondisi.bbDiBawahPitaBawah => 'Di bawah pita bawah',
  JenisKondisi.srDiAntara => 'Di antara support dan resist',
  JenisKondisi.srDiAtasSemuaLevel => 'Di atas semua level',
  JenisKondisi.srDiBawahSemuaLevel => 'Di bawah semua level',
  JenisKondisi.fiboAntaraLevel => 'Di antara dua level Fibonacci',
  JenisKondisi.fiboLewatUjung => 'Melewati ujung ayunan',
  JenisKondisi.fiboLewatAwal => 'Melewati awal ayunan',
  JenisKondisi.volumeTinggiCandleNaik => 'Volume tinggi, candle naik',
  JenisKondisi.volumeTinggiCandleTurun => 'Volume tinggi, candle turun',
  JenisKondisi.volumeTinggiTanpaArah => 'Volume tinggi, candle datar',
  JenisKondisi.volumeBiasa => 'Volume biasa',
  JenisKondisi.volumeTanpaRasio => 'Rasio volume belum bisa dihitung',
  JenisKondisi.doji => 'Doji',
  JenisKondisi.spinningTop => 'Spinning top',
  JenisKondisi.marubozu => 'Marubozu',
  JenisKondisi.hammer => 'Hammer',
  JenisKondisi.hangingMan => 'Hanging man',
  JenisKondisi.invertedHammer => 'Inverted hammer',
  JenisKondisi.shootingStar => 'Shooting star',
  JenisKondisi.bullishEngulfing => 'Bullish engulfing',
  JenisKondisi.bearishEngulfing => 'Bearish engulfing',
  JenisKondisi.harami => 'Harami',
  JenisKondisi.morningStar => 'Morning star',
  JenisKondisi.eveningStar => 'Evening star',
  JenisKondisi.threeWhiteSoldiers => 'Three white soldiers',
  JenisKondisi.threeBlackCrows => 'Three black crows',
  JenisKondisi.uptrend => 'Uptrend',
  JenisKondisi.downtrend => 'Downtrend',
  JenisKondisi.pullback => 'Pullback',
  JenisKondisi.breakout => 'Breakout',
  JenisKondisi.gap => 'Gap',
  JenisKondisi.doubleTop => 'Double top',
  JenisKondisi.doubleBottom => 'Double bottom',
  JenisKondisi.tripleTop => 'Triple top',
  JenisKondisi.tripleBottom => 'Triple bottom',
};

/// Kalimat satu syarat pola (tanda centang atau silang dibuat di tampilan).
String teksSyarat(KunciSyarat k) => switch (k) {
  KunciSyarat.puncakNaik => 'Dua pivot tinggi terakhir naik',
  KunciSyarat.lembahNaik => 'Dua pivot rendah terakhir naik',
  KunciSyarat.diAtasMa50 => 'Close di atas MA50',
  KunciSyarat.ma20DiAtasMa50 => 'MA20 di atas MA50',
  KunciSyarat.puncakTurun => 'Dua pivot tinggi terakhir turun',
  KunciSyarat.lembahTurun => 'Dua pivot rendah terakhir turun',
  KunciSyarat.diBawahMa50 => 'Close di bawah MA50',
  KunciSyarat.ma20DiBawahMa50 => 'MA20 di bawah MA50',
  KunciSyarat.strukturNaikSebelumnya =>
    'Struktur naik sebelum penurunan terakhir',
  KunciSyarat.turunDariPuncakAtr =>
    'Close turun sedikitnya 1 ATR14 dari pivot tinggi terakhir',
  KunciSyarat.diAtasLembahTerakhir => 'Close di atas pivot rendah terakhir',
  KunciSyarat.menembusLevel => 'Close menembus level dalam 3 bar terakhir',
  KunciSyarat.masihDiAtasLevel => 'Close terakhir masih di atas level',
  KunciSyarat.volumeTembusTinggi =>
    'Volume bar tembus sedikitnya 1,5 kali rata-rata 20',
  KunciSyarat.jarakDiAtasLevel =>
    'Close terakhir sedikitnya 0,5% di atas level',
  KunciSyarat.celahAda => 'Ada celah dalam 5 bar terakhir',
  KunciSyarat.celahBesar => 'Celah sedikitnya 0,5 ATR14',
  KunciSyarat.celahBelumTertutup => 'Celah belum tertutup',
  KunciSyarat.titikSejajar => 'Titik sejajar dalam 2%',
  KunciSyarat.lembahAntaraDalam =>
    'Lembah di antaranya sedikitnya 3% di bawah rata-rata puncak',
  KunciSyarat.puncakAntaraTinggi =>
    'Puncak di antaranya sedikitnya 3% di atas rata-rata dasar',
  KunciSyarat.jarakTitikCukup => 'Jarak antar titik sedikitnya 5 bar',
  KunciSyarat.tutupDiBawahPuncakTerendah =>
    'Close terakhir di bawah puncak terendah',
  KunciSyarat.tutupDiAtasDasarTertinggi =>
    'Close terakhir di atas dasar tertinggi',
  KunciSyarat.bodySangatKecil => 'Body sangat kecil dibanding rentang',
  KunciSyarat.bodyKecil => 'Body kecil dibanding rentang',
  KunciSyarat.bayanganAtasSepanjangBody =>
    'Bayangan atas sedikitnya sepanjang body',
  KunciSyarat.bayanganBawahSepanjangBody =>
    'Bayangan bawah sedikitnya sepanjang body',
  KunciSyarat.bodyHampirPenuh => 'Body hampir memenuhi rentang',
  KunciSyarat.turunSebelumPola => 'Harga turun sebelum pola',
  KunciSyarat.naikSebelumPola => 'Harga naik sebelum pola',
  KunciSyarat.bayanganBawahPanjang => 'Bayangan bawah sedikitnya dua kali body',
  KunciSyarat.bayanganAtasPanjang => 'Bayangan atas sedikitnya dua kali body',
  KunciSyarat.bayanganAtasPendek => 'Bayangan atas pendek',
  KunciSyarat.bayanganBawahPendek => 'Bayangan bawah pendek',
  KunciSyarat.bodyTidakTerlaluKecil => 'Body tidak terlalu kecil',
  KunciSyarat.warnaBerbalikNaik => 'Candle sebelumnya turun, kini naik',
  KunciSyarat.warnaBerbalikTurun => 'Candle sebelumnya naik, kini turun',
  KunciSyarat.bodyMenelan => 'Body menelan body sebelumnya',
  KunciSyarat.bodyLebihBesar => 'Body lebih besar dari sebelumnya',
  KunciSyarat.bodyDiDalam => 'Body berada di dalam body sebelumnya',
  KunciSyarat.bodyLebihKecil => 'Body lebih kecil dari sebelumnya',
  KunciSyarat.bodySebelumnyaBesar => 'Body sebelumnya besar',
  KunciSyarat.barPertamaTurunBesar => 'Bar pertama turun dengan body besar',
  KunciSyarat.barPertamaNaikBesar => 'Bar pertama naik dengan body besar',
  KunciSyarat.barTengahKecil => 'Bar tengah berbody kecil',
  KunciSyarat.barTengahDiBawah => 'Body bar tengah di bawah close bar pertama',
  KunciSyarat.barTengahDiAtas => 'Body bar tengah di atas close bar pertama',
  KunciSyarat.barAkhirNaikMelewatiTengah =>
    'Bar akhir naik melewati titik tengah bar pertama',
  KunciSyarat.barAkhirTurunMelewatiTengah =>
    'Bar akhir turun melewati titik tengah bar pertama',
  KunciSyarat.tigaBarNaik => 'Tiga bar naik berurutan',
  KunciSyarat.tigaBarTurun => 'Tiga bar turun berurutan',
  KunciSyarat.tutupMakinTinggi => 'Tiap close lebih tinggi dari sebelumnya',
  KunciSyarat.tutupMakinRendah => 'Tiap close lebih rendah dari sebelumnya',
  KunciSyarat.bukaDiDalamBodySebelumnya =>
    'Tiap open di dalam body bar sebelumnya',
  KunciSyarat.bodyBesar => 'Tiap body besar',
  KunciSyarat.bayanganUjungPendek => 'Bayangan di ujung pendek',
};

/// Label baris ukuran di kartu.
String labelUkuran(KunciUkuran k) => switch (k) {
  KunciUkuran.akhirPola => 'Pola berakhir',
  KunciUkuran.persenK => '%K',
  KunciUkuran.persenD => '%D',
  KunciUkuran.persilangan => 'Persilangan terakhir',
  KunciUkuran.macd => 'MACD',
  KunciUkuran.sinyal => 'Sinyal',
  KunciUkuran.histogram => 'Histogram',
  KunciUkuran.close => 'Close',
  KunciUkuran.ma20 => 'MA20',
  KunciUkuran.ma50 => 'MA50',
  KunciUkuran.jarakMa20Persen => 'Jarak close ke MA20',
  KunciUkuran.persenB => '%B',
  KunciUkuran.pitaAtas => 'Pita atas',
  KunciUkuran.pitaTengah => 'Pita tengah',
  KunciUkuran.pitaBawah => 'Pita bawah',
  KunciUkuran.jarakTengahPersen => 'Jarak close ke tengah',
  KunciUkuran.lebarPitaPersen => 'Lebar pita',
  KunciUkuran.resist => 'Resist terdekat',
  KunciUkuran.jarakResistPersen => 'Jarak ke resist',
  KunciUkuran.sentuhanResist => 'Sentuhan resist',
  KunciUkuran.support => 'Support terdekat',
  KunciUkuran.jarakSupportPersen => 'Jarak ke support',
  KunciUkuran.sentuhanSupport => 'Sentuhan support',
  KunciUkuran.ayunanAwal => 'Awal ayunan',
  KunciUkuran.ayunanAkhir => 'Akhir ayunan',
  KunciUkuran.retracementPersen => 'Retracement',
  KunciUkuran.levelTerdekat => 'Level terdekat',
  KunciUkuran.levelTerdekatPersen => 'Level terdekat (Fibonacci)',
  KunciUkuran.jarakLevelPersen => 'Jarak ke level terdekat',
  KunciUkuran.batasBawahPersen => 'Pita retracement dari',
  KunciUkuran.batasAtasPersen => 'Pita retracement sampai',
  KunciUkuran.volumeLembar => 'Volume (lot)',
  KunciUkuran.rataVolumeLembar => 'Rata-rata 20 bar (lot)',
  KunciUkuran.rasioVolume => 'Rasio volume',
  KunciUkuran.atr14 => 'ATR14',
  KunciUkuran.atrPersen => 'ATR14 terhadap close',
  KunciUkuran.puncakTerakhir => 'Pivot tinggi terakhir',
  KunciUkuran.puncakSebelumnya => 'Pivot tinggi sebelumnya',
  KunciUkuran.lembahTerakhir => 'Pivot rendah terakhir',
  KunciUkuran.lembahSebelumnya => 'Pivot rendah sebelumnya',
  KunciUkuran.turunDariPuncakAtr => 'Turun dari pivot tinggi',
  KunciUkuran.levelTembus => 'Level yang ditembus',
  KunciUkuran.jarakDiAtasLevelPersen => 'Jarak di atas level',
  KunciUkuran.besarCelahPersen => 'Besar celah',
  KunciUkuran.selisihTitikPersen => 'Selisih antar titik',
  KunciUkuran.kedalamanAntaraPersen => 'Kedalaman di antara titik',
};

/// "hari ini" untuk 0, selain itu "n bar lalu".
String teksBarLalu(int n) => n == 0 ? 'hari ini' : '${formatInt(n)} bar lalu';

/// Nilai satu baris ukuran, sudah berformat Indonesia. Tidak ada data "-",
/// nol sungguhan "0". [kode] menentukan format harga (indeks 2 desimal).
String teksNilaiUkuran(Ukuran u, String kode) {
  String harga(double? v) => formatHargaKode(kode, v);
  String persen(double? v, {bool tanda = false}) => v == null
      ? teksKosong
      : tanda
      ? formatPersen(v, 1)
      : '${formatDesimal(v, 1)}%';
  switch (u.kunci) {
    case KunciUkuran.akhirPola:
      if (u.tanggal == null) return teksKosong;
      final lalu = u.barLalu == null ? '' : ' (${teksBarLalu(u.barLalu!)})';
      return '${teksTanggal(u.tanggal)}$lalu';
    case KunciUkuran.persilangan:
      if (u.tanggal == null && u.barLalu == null) return teksKosong;
      final arah = switch (u.arah) {
        ArahKondisi.naik => 'ke atas',
        ArahKondisi.turun => 'ke bawah',
        _ => null,
      };
      final kapan = u.barLalu == null ? '' : teksBarLalu(u.barLalu!);
      final tgl = u.tanggal == null ? '' : ' (${teksTanggal(u.tanggal)})';
      return [?arah, '$kapan$tgl'.trim()].where((e) => e.isNotEmpty).join(', ');
    case KunciUkuran.persenK:
    case KunciUkuran.persenD:
      return formatDesimal(u.nilai, 1);
    case KunciUkuran.macd:
    case KunciUkuran.sinyal:
    case KunciUkuran.histogram:
    case KunciUkuran.atr14:
      return formatDesimal(u.nilai, 2);
    case KunciUkuran.persenB:
      return formatDesimal(u.nilai, 2);
    case KunciUkuran.close:
    case KunciUkuran.ma20:
    case KunciUkuran.ma50:
    case KunciUkuran.pitaAtas:
    case KunciUkuran.pitaTengah:
    case KunciUkuran.pitaBawah:
    case KunciUkuran.resist:
    case KunciUkuran.support:
    case KunciUkuran.levelTerdekat:
    case KunciUkuran.puncakTerakhir:
    case KunciUkuran.puncakSebelumnya:
    case KunciUkuran.lembahTerakhir:
    case KunciUkuran.lembahSebelumnya:
    case KunciUkuran.levelTembus:
      return harga(u.nilai);
    case KunciUkuran.ayunanAwal:
    case KunciUkuran.ayunanAkhir:
      final h = harga(u.nilai);
      return u.tanggal == null ? h : '$h (${teksTanggal(u.tanggal)})';
    case KunciUkuran.jarakMa20Persen:
    case KunciUkuran.jarakTengahPersen:
    case KunciUkuran.jarakResistPersen:
    case KunciUkuran.jarakSupportPersen:
    case KunciUkuran.jarakLevelPersen:
    case KunciUkuran.jarakDiAtasLevelPersen:
      return persen(u.nilai, tanda: true);
    case KunciUkuran.lebarPitaPersen:
    case KunciUkuran.atrPersen:
    case KunciUkuran.besarCelahPersen:
    case KunciUkuran.selisihTitikPersen:
    case KunciUkuran.kedalamanAntaraPersen:
    case KunciUkuran.retracementPersen:
    case KunciUkuran.levelTerdekatPersen:
    case KunciUkuran.batasBawahPersen:
    case KunciUkuran.batasAtasPersen:
      return persen(u.nilai);
    case KunciUkuran.sentuhanResist:
    case KunciUkuran.sentuhanSupport:
      return u.nilai == null ? teksKosong : '${formatInt(u.nilai)} sentuhan';
    case KunciUkuran.volumeLembar:
    case KunciUkuran.rataVolumeLembar:
      return formatLot(u.nilai);
    case KunciUkuran.rasioVolume:
      return u.nilai == null ? teksKosong : '${formatDesimal(u.nilai, 2)} kali';
    case KunciUkuran.turunDariPuncakAtr:
      return u.nilai == null ? teksKosong : '${formatDesimal(u.nilai, 1)} ATR';
  }
}

/// Satu baris label dan nilai.
typedef BarisUkuran = ({String label, String nilai});

/// Baris ukuran satu kondisi.
List<BarisUkuran> barisUkuran(KondisiTerdeteksi k, String kode) => [
  for (final u in k.ukuran)
    (label: labelUkuran(u.kunci), nilai: teksNilaiUkuran(u, kode)),
];

/// Satu baris syarat pola.
typedef BarisSyarat = ({String teks, bool terpenuhi, bool inti});

/// Baris syarat satu kondisi (kosong untuk kondisi yang bukan pola).
List<BarisSyarat> barisSyarat(KondisiTerdeteksi k) => [
  for (final s in k.syarat)
    (teks: teksSyarat(s.kunci), terpenuhi: s.terpenuhi, inti: s.inti),
];

/// Seluruh string yang bisa tampil untuk satu hasil, untuk pemeriksaan kata
/// terlarang dan format angka di tes.
List<String> kumpulkanTeks(HasilTeknikalSaham h) {
  final hasil = <String>[
    peringatanEdukatif,
    catatanBentukBelumLengkap,
    kalimatTanpaBobot,
    teksTanggalData(h.tanggalBarTerakhir),
    ...teksChipRingkasan(h.ringkasan),
  ];
  for (final e in h.hasil.entries) {
    hasil
      ..add(judulKategori(e.key))
      ..add(catatanKaki(e.key));
    final kalimat = kalimatTanpaKondisi(e.value);
    if (kalimat != null) hasil.add(kalimat);
    if (e.value case Cocok(:final kondisi, :final arahKategori)) {
      hasil.add(teksArah(arahKategori));
      for (final k in kondisi) {
        hasil
          ..add(judulKondisi(k.jenis))
          ..add(teksArah(k.arah));
        final y = teksKeyakinan(k.keyakinan);
        if (y != null) hasil.add(y);
        for (final b in barisUkuran(k, h.kode)) {
          hasil
            ..add(b.label)
            ..add(b.nilai);
        }
        for (final s in barisSyarat(k)) {
          hasil.add(s.teks);
        }
      }
    }
  }
  return hasil;
}
