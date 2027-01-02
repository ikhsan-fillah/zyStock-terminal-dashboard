# Peta kode

Diambil otomatis dari `main` `9270b8d` (31 Des 2026). Nomor baris bisa bergeser setelah kode diubah; namanya tidak. Hanya deklarasi umum tingkat atas. Baca berkasnya sebelum memakai.

## Harga siang

**lib/bersama/data_siang.dart**
- 15: `const Duration selangPeriksaSiang = Duration(seconds: 60);`
- 20: `bool dalamJamPeriksaSiang(DateTime sekarang)`
- 27: `DateTime awalHariWib(DateTime sekarang)`
- 33: `class DataSiang`
- 73: `class SiangNotifier extends Notifier<DataSiang>`
- 127: `final siangProvider = NotifierProvider<SiangNotifier, DataSiang>( SiangNotifier.new, );`
- 132: `final hargaSiangProvider = Provider.family<HargaSiang?, String>( (ref, kode)`
- 143: `final potretSiangProvider = FutureProvider.family<List<PotretSiang>, String>(( ref, kode, ) async`
- 170: `final kekuatanHarianProvider = FutureProvider.family<Map<DateTime, double>, String>( (ref, kode)`

**lib/bersama/pembaru_live.dart**
- 48: `class SumberPembaruan`
- 61: `final List<SumberPembaruan> daftarSumberPembaruan = [ SumberPembaruan(NewsItem.tabel, [beritaSemuaProvider, beritaKodeProvider]), SumberPembaruan(NewsItem.tabelTicker, [ beritaSemuaProvider, beritaKodeProvider, ]), SumberPembar...`
- 93: `const Duration jedaGabungPembaruan = Duration(seconds: 3);`
- 97: `const Duration selangPeriksaBerita = Duration(seconds: 60);`
- 100: `const Duration selangPeriksaJam = Duration(minutes: 1);`
- 104: `const int menitKondisiJenuhWib = 21 * 60 + 40;`
- 122: `const int menitCalonWib = 21 * 60 + 48;`
- 167: `final penjagaJamProvider = Provider<void>((ref)`
- 208: `class PemantauSaluran`
- 225: `final pembaruLiveProvider = Provider<void>((ref)`
- 294: `final pemeriksaSiangProvider = Provider<void>((ref)`
- 309: `class PembaruData extends ConsumerWidget`

**lib/data/models/harga_siang.dart**
- 9: `class HargaSiang`
- 70: `class PotretSiang`
- 106: `class PutaranSiang`

**lib/data/repositories/harga_siang_repository.dart**
- 7: `abstract interface class HargaSiangRepository`

**lib/core/buy_sell/siang.dart**
- 19: `typedef BarSiang = (`
- 28: `BarSiang gabungBarSiang(`
- 72: `double? ubahSiang(HargaSiang harga)`
- 76: `class TandaSiang`
- 135: `List<TandaSiang> tandaSiang(`
- 230: `bool sellTerkuatSementara(`
- 252: `typedef IndikatorSiang = (`
- 267: `IndikatorSiang indikatorSiang(List<PriceBar> bar)`

**lib/core/buy_sell/status_siang.dart**
- 40: `FreshnessStatus statusSiang(`
- 64: `String teksUmurHarga(DateTime waktuHarga, DateTime sekarang)`
- 74: `enum JenisKeadaan { biasa, belumTransaksi, sepi, belumTerambil }`
- 78: `typedef KeadaanSaham = ({JenisKeadaan jenis, String? jam});`
- 81: `KeadaanSaham keadaanSaham(`

**lib/core/buy_sell/teks_siang.dart**
- 13: `String jamWib(DateTime waktu)`
- 20: `DateTime? waktuHargaTerbaru(Iterable<HargaSiang> harga, DateTime hariIni)`
- 31: `typedef KepalaSiang = (`
- 37: `KepalaSiang kepalaSiang(`
- 71: `({FreshnessStatus status, String keterangan}) statusHargaSiang(`
- 126: `enum NadaBaris { biasa, peringatan, basi }`
- 130: `typedef HargaTampil = (`
- 139: `HargaTampil hargaTampil(`

**lib/core/pemindai/pemindai_siang.dart**
- 17: `class PemindaiSiang`
- 48: `bool pakaiHargaSiang(`
- 59: `Iterable<HargaSiang> hargaSahamSaja(Map<String, HargaSiang> harga)`
- 63: `PemindaiSiang gabungPemindai(`

**lib/core/pemindai/saham_bergerak.dart**
- 11: `const List<int> pilihanBatasGerak = [2, 3, 5, 10];`
- 14: `const int batasGerakBawaan = 3;`
- 20: `class SahamGerak`
- 51: `typedef SisiGerak = ({List<SahamGerak> sekarang, List<SahamGerak> sempat});`
- 54: `typedef HasilGerak = ({SisiGerak naik, SisiGerak turun});`
- 60: `List<HargaSiang> sahamBisaDihitung( Iterable<String> kode, Map<String, HargaSiang> harga, DateTime hariIni, )`
- 75: `HasilGerak sahamBergerak(`

**lib/features/ihsg/data_ihsg_siang.dart**
- 13: `final pemindaiSiangProvider = Provider<AsyncValue<PemindaiSiang>>((ref)`

**lib/features/ihsg/data_bergerak.dart**
- 9: `final batasGerakAwalProvider = Provider<int>((_)`
- 12: `final simpanBatasGerakProvider = Provider<void Function(int)>((_)`
- 15: `class BatasGerakNotifier extends Notifier<int>`
- 30: `final batasGerakProvider = NotifierProvider<BatasGerakNotifier, int>( BatasGerakNotifier.new, );`

## BUY SELL

**lib/core/buy_sell/calon.dart**
- 12: `const double nilaiMinimalCalon = 5e9;`
- 15: `const int selesaiMinimalRingkas = 30;`
- 18: `const int selesaiUntukModel = 300;`
- 21: `FreshnessStatus statusCalon(MalamCatatan? malam, DateTime? hariBursa)`
- 32: `List<String> pesanSebagian(MalamCatatan malam, Set<String>? daftar)`
- 46: `bool dalamLingkup( LingkupDaftar lingkup,`
- 61: `HargaSiang? hargaDipakai( HargaSiang? harga,`
- 88: `({bool gugur, String? jam}) keadaanTitik( SisiTitik sisi, double titik, HargaSiang harga, List<PotretSiang> potret, )`
- 106: `class BarisSementara`
- 125: `double jarakPersen(double harga, double titik)`
- 130: `List<BarisSementara>? barisSementara(`
- 187: `enum UrutanCalon { potensi, baru, kode }`
- 189: `int bandingCalon(CalonHarian a, CalonHarian b, UrutanCalon urutan)`
- 204: `String teksStatusTitik(StatusTitik? s, SisiTitik sisi, JenisCatatan jenis)`
- 214: `String teksHasil(HasilCatatan? h, SisiTitik sisi, JenisCatatan jenis)`
- 226: `String teksSebab(String? sebab)`

**lib/core/buy_sell/titik_balik.dart**
- 20: `const int barDipakaiBuySell = 1300;`
- 23: `const int minimalBarTitik = 60;`
- 26: `const int sisiJendelaTitik = 10;`
- 42: `enum SumberPersen { saham, gabungan }`
- 45: `enum KelompokHarga`
- 57: `KelompokHarga kelompokHarga(double harga)`
- 67: `int? selJarak(double tutup, double harga, double? atr)`
- 84: `class RekamSaham`
- 106: `class NilaiPeluang`
- 140: `NilaiPeluang persenSaham( SisiTitik sisi, int umur, int? sel, RekamSaham rekam, double harga, )`
- 179: `class NilaiHarian`
- 194: `class TitikBalik`
- 248: `class HasilTitikBalik`
- 276: `({List<PriceBar> bar, int dibuang}) potongBarBuySell(List<PriceBar> semua)`
- 293: `List<(int, SisiTitik)> cariTitik(List<double> tinggi, List<double> rendah)`
- 400: `RekamSaham rekamTitik(List<PriceBar> bar, SisiTitik sisi, int malam)`
- 404: `List<int> contohTitik(List<PriceBar> bar, SisiTitik sisi)`
- 409: `HasilTitikBalik hitungTitikBalik(List<PriceBar> semua)`

**lib/core/buy_sell/saham_terkuat.dart**
- 15: `const int mulaiTerkuat = 260;`
- 18: `const double peringkatTerkuat = 0.8;`
- 24: `enum LabelTerkuat`
- 41: `enum SebabBuy { volume, tembus, lanjut }`
- 44: `class HasilSahamTerkuat`
- 89: `HasilSahamTerkuat? hitungSahamTerkuat( List<PriceBar> semua, Map<DateTime, double> peringkat, )`
- 98: `HasilSahamTerkuat? terkuatDariBar( List<PriceBar> bar, Map<DateTime, double> peringkat,`

**lib/core/buy_sell/letak_tanda.dart**
- 9: `typedef Kotak = ({double kiri, double atas, double lebar, double tinggi});`
- 12: `typedef JangkarTanda = ({double x, double y, bool diAtas, double lebar});`
- 14: `const double tinggiKotakTanda = 18;`
- 25: `List<Kotak> letakTanda( List<JangkarTanda> jangkar,`

**lib/core/buy_sell/tabel_peluang.dart**
- 8: `enum SisiTitik { buy, sell }`
- 11: `const Map<SisiTitik, List<List<int>>> tabelPeluang =`
- 37: `const Map<SisiTitik, List<List<(int, int)>>> tabelRentang =`

**lib/features/detail/buy_sell/data_buy_sell.dart**
- 17: `enum PilihanTanda`
- 29: `final pilihanTandaAwalProvider = Provider<PilihanTanda>(`
- 34: `final simpanPilihanTandaProvider = Provider<void Function(PilihanTanda)>(`
- 38: `class PilihanTandaNotifier extends Notifier<PilihanTanda>`
- 48: `final pilihanTandaProvider = NotifierProvider<PilihanTandaNotifier, PilihanTanda>( PilihanTandaNotifier.new, );`
- 55: `final barTutupProvider = Provider.family<List<PriceBar>?, String>((ref, kode)`
- 69: `final titikBalikProvider = Provider.family<HasilTitikBalik?, String>(( ref, kode, )`
- 78: `final tandaSementaraProvider = Provider.family<List<TandaSiang>, String>(( ref, kode, )`
- 99: `final labelAwalProvider = Provider<Set<LabelTerkuat>>((ref)`
- 102: `final simpanLabelProvider = Provider<void Function(Set<LabelTerkuat>)>(`
- 106: `class LabelNyalaNotifier extends Notifier<Set<LabelTerkuat>>`
- 116: `final labelNyalaProvider = NotifierProvider<LabelNyalaNotifier, Set<LabelTerkuat>>( LabelNyalaNotifier.new, );`
- 123: `final terkuatProvider = Provider.family<HasilSahamTerkuat?, String>(( ref, kode, )`
- 136: `final sellSementaraProvider = Provider.family<bool, String>((ref, kode)`
- 154: `typedef JendelaChart = ({String kode, DateTime awal, DateTime akhir});`
- 156: `class JendelaChartNotifier extends Notifier<JendelaChart?>`
- 165: `final jendelaChartProvider = NotifierProvider<JendelaChartNotifier, JendelaChart?>( JendelaChartNotifier.new, );`

**lib/features/detail/buy_sell/lapisan_tanda.dart**
- 32: `const Duration lamaTekanTahan = Duration(milliseconds: 300);`
- 35: `const double tinggiAreaTekan = 44;`
- 37: `enum JenisTanda { pasti, calon, sementara, gugur }`
- 40: `class DataTanda`
- 120: `List<DataTanda> susunTanda( List<TitikBalik> titik, List<TandaSiang> sementara,`
- 160: `class LapisanTanda extends ConsumerWidget`
- 332: `bool labelAtas(LabelTerkuat l)`
- 335: `const Map<SebabBuy, String> namaSebabBuy =`
- 343: `List<DataTanda> susunTerkuat(HasilSahamTerkuat h, PriceBar? hariIni)`
- 739: `Future<void> bukaKartuTanda( BuildContext context,`

**lib/features/buy_sell/data_calon.dart**
- 10: `final calonHarianProvider = FutureProvider<List<CalonHarian>>(`
- 15: `final titikSiangProvider = FutureProvider<List<TitikSiang>?>(`
- 20: `final malamCatatanProvider = FutureProvider<MalamCatatan?>(`
- 25: `final terkuatCatatanProvider = FutureProvider<List<CatatanMaju>>(`
- 30: `final ringkasCatatanProvider = FutureProvider<List<RingkasCatatan>>(`
- 35: `final ketepatanCatatanProvider = FutureProvider<List<KetepatanCatatan>>(`
- 40: `final hitungCatatanProvider = FutureProvider.family<HitungCatatan, SaringanCatatan>( (ref, s)`
- 47: `final halamanCatatanProvider = FutureProvider.family<List<CatatanMaju>, (SaringanCatatan, int)>( (ref, k)`
- 56: `class Ingatan<T> extends Notifier<T>`
- 70: `enum SubTabBuySell { calon, catatan }`
- 72: `final subTabBuySellProvider = _ingat(SubTabBuySell.calon);`
- 73: `final lingkupCalonProvider = _ingat(LingkupDaftar.watchlist);`
- 74: `final saringanCatatanProvider = _ingat<SaringanCatatan>((`

**lib/data/repositories/catatan_maju_repository.dart**
- 4: `const int barisPerHalamanCatatan = 30;`
- 7: `typedef HitungCatatan = ({int total, int selesai, int dihentikan});`
- 11: `abstract interface class CatatanMajuRepository`

**lib/data/models/catatan_maju.dart**
- 49: `class CalonHarian`
- 152: `class TitikSiang`
- 191: `class MalamCatatan`
- 232: `enum JenisCatatan { titikBalik, terkuat }`
- 234: `enum StatusTitik { calon, pasti, gugur, berhenti }`
- 236: `enum StatusCatatan { menunggu, berjalan, selesai, dihentikan }`
- 238: `enum HasilCatatan { target, batas, tidak }`
- 241: `class CatatanMaju`
- 343: `class RingkasCatatan`
- 410: `class KetepatanCatatan`
- 450: `typedef SaringanCatatan = (`
- 458: `enum LingkupDaftar { watchlist, semua, broker }`
- 460: `enum StatusSaring { semua, berjalan, selesai }`

**lib/core/pemindai/pemindai.dart**
- 13: `class BarisPemindai`
- 120: `enum FilterPemindai`
- 189: `enum KolomPemindai`
- 227: `class UrutanPemindai`
- 262: `List<BarisPemindai> saringDanUrut( Iterable<BarisPemindai> semua,`
- 291: `enum FilterPeta`
- 325: `List<BarisPemindai> ubinPeta( Iterable<BarisPemindai> semua,`
- 338: `String teksNdariN(int n, int total)`

## Chart

**lib/core/chart/rentang_chart.dart**
- 6: `enum RentangChart`
- 37: `class KonfigChart`

**lib/core/chart/tata_letak_chart.dart**
- 7: `class AreaChart`
- 25: `class TataLetakChart`

**lib/core/chart/nada_histogram.dart**
- 5: `enum NadaHistogram { naikKuat, naikPudar, turunKuat, turunPudar }`
- 10: `NadaHistogram nadaHistogram(double nilai, double? sebelumnya)`

**lib/core/chart/zoom_chart.dart**
- 10: `const List<int> chipRentang = [30, 60, 90, 120];`
- 13: `const int rentangBawaan = 90;`
- 16: `const int rentangMin = 15;`
- 19: `const int rentangMaks = 140;`
- 22: `const double faktorZoomMasuk = 0.85;`
- 25: `const double faktorZoomKeluar = 1.18;`
- 28: `const int candleTerlihatMin = 10;`
- 31: `const int candleTerlihatMaks = 150;`
- 35: `class PengaturanZoom`
- 80: `const PengaturanZoom zoomDetail = PengaturanZoom(`
- 91: `const PengaturanZoom zoomIhsg = PengaturanZoom(`
- 111: `int jepitRentang(num rentang)`
- 115: `int zoomRentang(int rentangPenuh, {required bool masuk})`
- 120: `bool adalahPreset(int rentang)`
- 125: `int candleTerlihat(`
- 142: `double lebarSlot({required int rentangPenuh, required double lebarPlotPenuh})`
- 146: `String teksHariTerlihat(int jumlah)`

**lib/features/utama/chart/data_chart.dart**
- 10: `const int jumlahBarChart = 1300;`
- 19: `class DataChart`
- 146: `final dataChartProvider = FutureProvider.family<DataChart, String>(( ref, kode, ) async`

**lib/features/utama/chart/data_chart_siang.dart**
- 13: `class LapisanSiang`
- 30: `final dataChartSiangProvider = FutureProvider.family<LapisanSiang, String>(( ref, kode, ) async`

**lib/features/utama/chart/scene_chart.dart**
- 16: `const double lebarSumbuHarga = 64;`
- 19: `const int barisGridHarga = 6;`
- 23: `const int maksGapDibawahChart = 5;`
- 26: `const int maksGapDiatasChart = 3;`
- 32: `typedef GarisJenuhTampil = ({double x1, double x2, double y});`
- 35: `typedef TandaJenuhTampil = ({double x, double y, KondisiJenuh kondisi});`
- 39: `typedef TagJenuhTampil = ({double y, double yGaris, double harga});`
- 43: `HasilSr srJendelaChart( DataChart data,`
- 67: `class SceneChart`

**lib/features/seluler/data_detail.dart**
- 17: `typedef DataDetail = ({DataChart data, int diterima, int diminta});`
- 20: `int jumlahBarDetail(Map<String, int> peta, String kode)`
- 24: `class JumlahBarDetailNotifier extends Notifier<Map<String, int>>`
- 39: `final jumlahBarDetailProvider = NotifierProvider<JumlahBarDetailNotifier, Map<String, int>>( JumlahBarDetailNotifier.new, );`
- 45: `final dataDetailProvider = FutureProvider.family<DataDetail, String>(( ref, kode, ) async`
- 64: `class JendelaDetailNotifier extends Notifier<JendelaChart>`
- 79: `final jendelaDetailProvider = NotifierProvider<JendelaDetailNotifier, JendelaChart>( JendelaDetailNotifier.new, );`
- 85: `const KonfigChart konfigAwalHp = KonfigChart(`
- 92: `class KonfigDetailNotifier extends Notifier<KonfigChart>`
- 101: `final konfigDetailProvider = NotifierProvider<KonfigDetailNotifier, KonfigChart>( KonfigDetailNotifier.new, );`
- 107: `typedef SwingDetail = ({SwingAnalisa analisa, LihatStatusSwing status});`
- 110: `final swingDetailProvider = Provider.family<SwingDetail?, String>((ref, kode)`
- 117: `AnalisaPantau pantauDetail(SwingDetail s, double? tutup)`

**lib/features/seluler/grafik_candle.dart**
- 25: `class SilangDetailNotifier extends Notifier<int?>`
- 37: `final silangDetailProvider = NotifierProvider<SilangDetailNotifier, int?>( SilangDetailNotifier.new, );`
- 43: `class SusurDetailNotifier extends Notifier<int?>`
- 55: `final susurDetailProvider = NotifierProvider<SusurDetailNotifier, int?>( SusurDetailNotifier.new, );`
- 61: `SceneChart sceneCandle(`
- 81: `class GrafikCandle extends ConsumerStatefulWidget`

**lib/features/seluler/pelukis_candle.dart**
- 28: `List<double> levelSwing(SwingAnalisa? a)`
- 55: `class PelukisCandle extends CustomPainter`
- 462: `class PelukisSilang extends CustomPainter`
- 504: `class PelukisSusur extends CustomPainter`

**lib/features/seluler/kartu_chart.dart**
- 30: `double tinggiChartKartu(KonfigChart k)`
- 35: `String? teksZonaEntry(SwingDetail? s)`
- 42: `class OhlcDetail extends ConsumerWidget`
- 90: `class TombolIndikator extends StatelessWidget`
- 185: `class KartuChart extends ConsumerWidget`

**lib/features/seluler/layar_chart_penuh.dart**
- 27: `const List<(String, int)> rentangPenuhHp = [ ('60H', 60), ('90H', 90), ('1T', 250), ];`
- 34: `String labelChart(DataChart d)`
- 46: `class LayarChartPenuh extends ConsumerWidget`

**lib/core/seluler/detail_saham.dart**
- 15: `const int barAwalDetail = 250;`
- 18: `const int tambahBarDetail = 250;`
- 21: `const int barMaksDetail = 1300;`
- 24: `const int lebarJendelaAwal = 60;`
- 27: `const int lebarJendelaMin = 15;`
- 30: `const int lebarJendelaMaks = 250;`
- 33: `const int jarakMuatLagi = 20;`
- 38: `class JendelaChart`
- 92: `bool perluBarLama( JendelaChart jendela,`
- 104: `List<double> susunLabel( List<double> y,`
- 127: `String teksVolumeLot(int? lembar)`
- 133: `String ringkasanPembacaLayar(`
- 153: `String namaArahHp(ArahSwing? arah)`
- 158: `String judulStripSwing(ArahSwing? arah, StatusSentuh? status)`
- 172: `String keteranganStripSwing(AnalisaPantau a)`

## Tab IHSG dan daftar

**lib/core/seluler/susunan_ihsg.dart**
- 16: `enum KartuTabIhsg`
- 82: `class SusunanIhsg`

**lib/core/seluler/peta_panas.dart**
- 11: `const int jumlahKotakTerbesar = 8;`
- 14: `class KotakPeta`
- 49: `typedef RingkasanPeta = ({int naik, int datar, int turun, int tanpaData});`
- 53: `List<KotakPeta> susunKotak(OrbitSnapshot data, Set<String> watchlistSaya)`
- 64: `RingkasanPeta ringkasPeta(List<KotakPeta> kotak)`
- 91: `List<KotakPeta> naikTerbesar( List<KotakPeta> kotak, [ int n = jumlahKotakTerbesar, ])`
- 100: `List<KotakPeta> turunTerbesar( List<KotakPeta> kotak, [ int n = jumlahKotakTerbesar, ])`
- 109: `enum FilterPeta`
- 132: `enum UrutPeta`
- 150: `List<KotakPeta> saringPeta( List<KotakPeta> kotak,`

**lib/core/seluler/saring.dart**
- 15: `enum PilihanSaring`
- 44: `const int batasSaringIhsg = 5;`
- 47: `Map<PilihanSaring, int> hitungSaring(OrbitSnapshot d)`
- 54: `List<OrbitSaham> daftarSaring(OrbitSnapshot d, PilihanSaring pilihan)`
- 58: `String teksAlasanHp(AlasanPerhatian a, double? ubahPct)`
- 78: `String keteranganSaring(PilihanSaring pilihan, OrbitHari? h)`
- 104: `enum SisiBroker`
- 121: `enum KelompokSaring`
- 137: `KelompokSaring kelompokSaring(KategoriKelompok? k, {required bool cukup})`

**lib/features/seluler/data_tab_ihsg.dart**
- 30: `class RentangIhsgNotifier extends Notifier<RentangIhsg>`
- 39: `final rentangIhsgProvider = NotifierProvider<RentangIhsgNotifier, RentangIhsg>( RentangIhsgNotifier.new, );`
- 44: `final barIhsgProvider = FutureProvider.family<List<PriceBar>, int>( (ref, jumlah)`
- 51: `class TeknikalIhsg`
- 93: `const int jumlahBatangMacd = 12;`
- 96: `TeknikalIhsg hitungTeknikalIhsg(List<PriceBar> bar)`
- 118: `final teknikalIhsgProvider = Provider<AsyncValue<TeknikalIhsg>>(`
- 124: `class KartuSaham`
- 171: `const int jumlahBarMini = 20;`
- 174: `final kodeWatchlistProvider = Provider<AsyncValue<List<String>>>(`
- 189: `final kodeWatchlistSayaProvider = Provider<AsyncValue<List<String>>>(`
- 204: `final kartuSahamProvider = Provider.family<KartuSaham, String>((ref, kode)`
- 245: `final barisGlobalProvider = FutureProvider.family<BarisGlobal, SimbolGlobal>( (ref, simbol)`
- 256: `final globalSelulerProvider = Provider<AsyncValue<List<BarisGlobal>>>((ref)`
- 265: `typedef ButirStatus = (`
- 273: `final statusMalamProvider = Provider<List<ButirStatus>>((ref)`
- 338: `const String teksStatusKosong = 'belum terambil';`
- 341: `typedef BeritaIhsg = ({FreshnessStatus status, List<NewsItem> judul});`
- 344: `final beritaIhsgProvider = Provider<AsyncValue<BeritaIhsg>>((ref)`

**lib/features/seluler/layar_ihsg_seluler.dart**
- 35: `class LayarIhsgSeluler extends ConsumerWidget`
- 93: `List<Widget> susunKartuTabIhsg(SusunanIhsg susunan, {required Widget hero})`

**lib/features/seluler/panel_watchlist_ihsg.dart**
- 37: `class BagianWatchlist extends ConsumerWidget implements BagianBerbutir`
- 163: `String? teksSwingKartu(KartuSaham k)`
- 174: `class KartuSahamView extends ConsumerWidget`

**lib/features/seluler/panel_peta_panas_ihsg.dart**
- 29: `Widget? kartuKeadaanPeta(FreshnessStatus status)`
- 40: `class BagianPetaPanas extends ConsumerWidget`
- 80: `class IsiPetaPanas extends StatelessWidget`
- 135: `class BarArahPeta extends StatelessWidget`
- 242: `class GridKotakPeta extends StatelessWidget`
- 281: `int kolomPetaPanas(BuildContext context)`
- 289: `double tinggiKotakPeta(BuildContext context)`
- 293: `class LegendaPetaPanas extends StatelessWidget`

**lib/features/seluler/panel_saring_ihsg.dart**
- 37: `const String catatanSaring = 'Sinyal naik dan turun memakai aturan awal 6 komponen teknikal (ditambah ' 'broker bila datanya lengkap), belum diuji (backtest), bukan prediksi. ' 'Akum dan dist hanya untuk saham B.';`
- 43: `String teksSaringKosong(PilihanSaring p)`
- 49: `void bukaDetail(BuildContext context, WidgetRef ref, String kode)`
- 61: `class BagianSaring extends ConsumerWidget`
- 99: `class IsiSaring extends StatelessWidget`
- 199: `class BarisChipSaring extends StatelessWidget`
- 379: `class DaftarSaham extends StatelessWidget`

**lib/features/seluler/layar_peta_panas.dart**
- 33: `class LayarPetaPanas extends ConsumerStatefulWidget`

**lib/features/seluler/layar_saring.dart**
- 36: `class LayarSaring extends ConsumerWidget`

**lib/features/seluler/lembar_cari.dart**
- 31: `const String pesanGagalMemeriksa = 'Gagal memeriksa data. Coba lagi.';`
- 35: `Future<String?> bukaLembarCari(BuildContext context)`
- 39: `class LembarCari extends ConsumerStatefulWidget`

**lib/features/utama/data_utama.dart**
- 12: `const int jumlahBarUtama = 120;`
- 16: `final barUtamaProvider = FutureProvider.family<List<PriceBar>, String>( (ref, kode)`
- 23: `final kesegaranProvider = FutureProvider.family<FreshnessRow?, String>( (ref, kode)`
- 29: `final watchlistProvider = FutureProvider<List<WatchlistItem>>(`
- 36: `final tanggalAcuanProvider = Provider<DateTime?>(`

## Fundamental

**lib/features/fundamental/data_fundamental.dart**
- 21: `final kodeFundamentalProvider = Provider<AsyncValue<List<String>>>(`
- 33: `final fundamentalProvider = FutureProvider.family<DataFundamental, String>( (ref, kode)`
- 39: `final hargaAcuanProvider = Provider.family<HargaAcuan?, String>( (ref, kode)`
- 48: `final hargaFundamentalProvider = Provider.family<HargaAcuan?, String>(( ref, kode, )`
- 87: `final sekarangFundamentalProvider = Provider<DateTime>(`
- 94: `final fundamentalAktifProvider = Provider<bool>((_)`
- 97: `class PaksaStatusNotifier extends Notifier<FreshnessStatus?>`
- 106: `final paksaFundamentalProvider = NotifierProvider<PaksaStatusNotifier, FreshnessStatus?>( PaksaStatusNotifier.new, );`
- 112: `class TampilanFundamental`

## Komponen HP

**lib/ui/tema_seluler/warna_seluler.dart**
- 12: `abstract final class WarnaSeluler`

**lib/ui/tema_seluler/huruf_seluler.dart**
- 12: `abstract final class HurufSeluler`

**lib/ui/tema_seluler/bentuk_seluler.dart**
- 5: `abstract final class BentukSeluler`

**lib/ui/tema_seluler/komponen_seluler.dart**
- 16: `class KartuSeluler extends StatelessWidget`
- 51: `class TombolBulat extends StatelessWidget`
- 97: `class TombolPil extends StatelessWidget`
- 193: `class TagSeluler extends StatelessWidget`
- 257: `String namaStatus(FreshnessStatus status)`
- 268: `class BentukStatus extends StatelessWidget`
- 334: `class TagStatus extends StatelessWidget`
- 388: `class SegmenSeluler<T> extends StatelessWidget`
- 474: `class ChipPil extends StatelessWidget`

**lib/ui/tema_seluler/penanda_arah.dart**
- 15: `enum ArahHarga`
- 48: `class PenandaArah extends StatelessWidget`
- 75: `class TeksPerubahan extends StatelessWidget`

**lib/features/seluler/komponen_ihsg.dart**
- 15: `bool teksBesar(BuildContext context)`
- 19: `Color warnaStatus(FreshnessStatus s)`
- 26: `class BagianIhsg extends StatelessWidget`
- 71: `class KepalaBagianIhsg extends StatelessWidget`
- 138: `class KartuKeadaan extends StatelessWidget`
- 185: `class KartuTunggu extends StatelessWidget`
- 210: `class DuaKolom extends StatelessWidget`
- 260: `class GarisPutus extends CustomPainter`

**lib/features/seluler/komponen_notifikasi.dart**
- 19: `class KepalaLayar extends StatelessWidget`
- 71: `class BannerIzinMati extends ConsumerWidget`
- 114: `Future<void> nyalakanDenganIzin( BuildContext context, WidgetRef ref, Future<void> Function() nyalakan, ) async`

**lib/features/seluler/halaman_tab.dart**
- 24: `abstract interface class BagianBerbutir`
- 30: `class HalamanTab extends ConsumerWidget`
- 182: `class KartuBelumDikerjakan extends StatelessWidget`

**lib/features/seluler/lembar_seluler.dart**
- 19: `const Key kunciBadanLembar = Key('badan-lembar');`
- 22: `const Key kunciGagangLembar = Key('gagang-lembar');`
- 29: `Future<T?> bukaLembarSeluler<T>( BuildContext context,`
- 51: `class TombolTutupLembar extends StatelessWidget`
- 78: `class SimulasiLangsung extends Simulation`

## Notifikasi dan latar

**lib/data/seluler/pengaturan_seluler.dart**
- 21: `abstract final class KunciPengaturan`
- 139: `enum SaklarRingkasan`
- 181: `typedef SaringanJurnalSimpan = ({SaringJurnal saring, UrutJurnal urut});`
- 184: `const SaringanJurnalSimpan saringanJurnalBawaan = ( saring: SaringJurnal(), urut: UrutJurnal(), );`
- 198: `class PengaturanSeluler`

**lib/data/seluler/pengirim_notifikasi.dart**
- 10: `sealed class TujuanNotifikasi`
- 15: `class BukaRingkasan extends TujuanNotifikasi`
- 21: `class BisukanSaham extends TujuanNotifikasi`
- 30: `class BukaAnalisa extends TujuanNotifikasi`
- 39: `class BukaMasuk extends TujuanNotifikasi`
- 51: `TujuanNotifikasi? tujuanDari(String? muatan, String? aksi)`
- 66: `abstract interface class PengirimNotifikasi`
- 99: `class PengirimNotifikasiAndroid implements PengirimNotifikasi`

**lib/data/seluler/pemeriksa_malam.dart**
- 39: `class SumberRingkasan`
- 70: `sealed class SesiLatar`
- 75: `class SesiSiap extends SesiLatar`
- 90: `class SesiTidakAda extends SesiLatar`
- 96: `class SesiBerakhir extends SesiLatar`
- 102: `class SesiTertunda extends SesiLatar`
- 108: `enum HasilPeriksa`
- 143: `class PemeriksaMalam`

**lib/data/seluler/tugas_latar.dart**
- 29: `class BerkasSeluler`
- 48: `void pengarahTugasLatar()`
- 86: `abstract interface class PenjadwalLatar`
- 104: `class PenjadwalWorkManager implements PenjadwalLatar`

**lib/data/seluler/sesi_latar.dart**
- 34: `void beriTahuIsolateUtama()`
- 38: `void Function() dengarkanIsolateLatar(void Function() saatKabar)`
- 60: `String? sesiLebihBaru(String? tersimpan, Session? kini)`
- 71: `bool sesiHabis(AuthException e)`
- 84: `Future<void> pakaiSesiTersimpan( SupabaseClient klien, AppConfig config,`
- 106: `Future<SesiLatar> bukaSesiLatar( AppConfig config,`

**lib/features/seluler/keadaan_notifikasi.dart**
- 17: `final ambangMendekatiProvider = Provider<double>(`
- 23: `class KeadaanNotifikasi`
- 77: `class NotifikasiNotifier extends Notifier<KeadaanNotifikasi>`
- 252: `final notifikasiProvider = NotifierProvider<NotifikasiNotifier, KeadaanNotifikasi>( NotifikasiNotifier.new, );`

**lib/core/seluler/kalender_bursa.dart**
- 9: `enum JenisSel`
- 21: `class SelKalender`
- 62: `List<SelKalender> selBulan(List<TutupHarian> bar, int tahun, int bulan)`
- 119: `bool adaBolong(List<SelKalender> sel)`
- 122: `List<(int, int)> bulanKalender(List<TutupHarian> bar)`
- 130: `int? tingkatKalender(double? persen)`

**lib/core/seluler/jadwal_ringkasan.dart**
- 9: `const int menitMulaiPeriksa = 21 * 60 + 45;`
- 12: `final List<int> pilihanJamRingkasan = [ for (var m = menitMulaiPeriksa; m <= 23 * 60 + 30; m += 15) m, ];`
- 17: `String teksJam(int menit)`
- 21: `int menitDariTeks(Object? teks)`
- 27: `int menitBatas(int menitMulai)`
- 34: `enum AlasanLewati`
- 49: `class JadwalRingkasan`
- 73: `JadwalRingkasan periksaJadwal( DateTime sekarang,`

## Kerangka

**lib/features/seluler/kerangka_seluler.dart**
- 41: `class KerangkaSeluler extends ConsumerStatefulWidget`

**lib/features/seluler/kontrol_cache.dart**
- 36: `typedef KeadaanCache = (`
- 43: `class KeadaanCacheNotifier extends Notifier<KeadaanCache>`
- 68: `final keadaanCacheProvider = NotifierProvider<KeadaanCacheNotifier, KeadaanCache>( KeadaanCacheNotifier.new, );`
- 74: `void bacaUlangKunci(WidgetRef ref, String kunci)`
- 104: `void bacaUlangAnalisa(ProviderContainer wadah)`
- 112: `void akhiriSesiData(ProviderContainer wadah)`
- 164: `Future<void> segarkanSemua(ProviderContainer wadah) async`

**lib/features/seluler/keluar_akun.dart**
- 19: `Future<void> keluarAkun(BuildContext context) async`

**lib/features/seluler/rute_seluler.dart**
- 7: `const String rutMasukSeluler = '/login';`
- 10: `const String rutIhsgSeluler = '/ihsg';`
- 13: `const String rutDetailSeluler = '/detail';`
- 16: `const String rutAnalisaSeluler = '/analisa';`
- 20: `const String rutRingkasanSeluler = '/ihsg/ringkasan';`
- 23: `const String rutSaringSeluler = '/ihsg/saring';`
- 26: `const String rutPetaPanasSeluler = '/ihsg/peta';`
- 29: `const String rutChartSeluler = '/chart';`
- 32: `const String rutChatSeluler = '/chat';`
- 35: `const String rutRiwayatChatSeluler = '/riwayat-chat';`
- 38: `const String rutBeritaSeluler = '/detail/berita';`
- 41: `const String rutPengaturanSeluler = '/pengaturan';`
- 44: `const String rutAturIhsgSeluler = '/pengaturan/kartu-ihsg';`
- 48: `String? pengalihanSeluler(StatusAuth status, String lokasi)`

**lib/main_android.dart**
- 29: `Future<void> main()`
