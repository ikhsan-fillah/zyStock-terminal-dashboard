// Pembantu tes alur analisa B (B5): tiruan repository, jam, dan penjalan.
// Bukan tes. Semua data adalah karangan uji, bukan data pasar.
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:zystock/core/swing/analisa_b/konstanta_analisa_b.dart';
import 'package:zystock/core/swing/analisa_b/penjalan_claude.dart';
import 'package:zystock/data/analisa_b/penjalan_claude_contoh.dart';
import 'package:zystock/data/analisa_b/penyedia_aset_analisa_b.dart';
import 'package:zystock/data/analisa_b/providers_penjalan_claude.dart';
import 'package:zystock/data/models/broker_models.dart';
import 'package:zystock/data/models/freshness_row.dart';
import 'package:zystock/data/models/market_signal.dart';
import 'package:zystock/data/models/ml_cycle.dart';
import 'package:zystock/data/models/ml_model_info.dart';
import 'package:zystock/data/models/ml_prediction.dart';
import 'package:zystock/data/models/price_bar.dart';
import 'package:zystock/data/models/swing_analisa.dart';
import 'package:zystock/data/models/swing_status.dart';
import 'package:zystock/data/repositories/analisa_b_repository.dart';
import 'package:zystock/data/repositories/auth_repository.dart';
import 'package:zystock/data/repositories/broker_lanjutan_repository_contoh.dart';
import 'package:zystock/data/repositories/broker_repository.dart';
import 'package:zystock/data/repositories/harga_repository.dart';
import 'package:zystock/data/repositories/ml_repository.dart';
import 'package:zystock/data/repositories/providers.dart';
import 'package:zystock/data/repositories/providers_analisa_b.dart';
import 'package:zystock/data/repositories/swing_repository.dart';
import 'package:zystock/core/broker/flow/seri_flow.dart';
import 'package:zystock/features/swing/analisa_b/jam_analisa_b.dart';
import 'package:zystock/features/swing/data_swing.dart';

import '../../shell/fake_auth.dart';

/// Hari bursa terakhir pada data uji (Senin).
final DateTime tanggalAcuanUji = DateTime.utc(2026, 12, 14);

/// Selasa 15 Des 2026 09.00 WIB (sebelum cron 20.00 WIB): hari bursa
/// seharusnya Senin 14 Des.
final DateTime sekarangUji = DateTime.utc(2026, 12, 15, 2);

/// Sesi uji.
const SesiPengguna sesiUji = SesiPengguna(userId: 'pengguna-uji');

/// Bar harian uji: [jumlah] hari kerja berakhir di [akhir]; tutup terakhir
/// 5.800. [kodeTutup] boleh menimpa tutup tiap bar.
List<PriceBar> barUji({
  String ticker = 'BBCA',
  int jumlah = 80,
  DateTime? akhir,
}) {
  var t = akhir ?? tanggalAcuanUji;
  final tanggal = <DateTime>[];
  while (tanggal.length < jumlah) {
    if (t.weekday <= 5) tanggal.add(t);
    t = t.subtract(const Duration(days: 1));
  }
  final urut = tanggal.reversed.toList();
  return [
    for (var i = 0; i < urut.length; i++)
      PriceBar(
        ticker: ticker,
        tradeDate: urut[i],
        open: 5750.0 + (i % 7) * 5,
        high: 5900.0 + (i % 5) * 5,
        low: 5650.0 + (i % 3) * 5,
        // MA20 sedikit di atas tutup terakhir dan masih naik: menurut aturan
        // MA20 arahnya sideways, sama dengan [rencanaSah].
        close: i == urut.length - 1 ? 5800.0 : 5780.0 + (i % 9) * 5,
        volume: 90000000 + i * 1000,
        source: 'yahoo',
      ),
  ];
}

/// Rencana sah untuk tutup 5.800 (kelipatan tick 25; sama dengan contoh B2).
Map<String, dynamic> rencanaSah() => {
  'arah': 'sideways',
  'bias': 'menunggu_konfirmasi',
  'zona_bawah': 5650,
  'zona_atas': 5750,
  'sl': 5500,
  'tp1': 6000,
  'tp2': 6175,
  'keyakinan': 3,
  'argumen': [
    {'sumber': 'teknikal', 'teks': 'MA20 di atas harga tutup.'},
    {'sumber': 'ml', 'teks': 'prob_up dekat base_rate.'},
  ],
  'syarat_batal': 'Tutup harian di bawah 5.500.',
  'level_batal': 5500,
};

/// Stdout `claude -p --output-format json` yang sukses dengan [rencana].
String stdoutSukses([Map<String, dynamic>? rencana]) => jsonEncode({
  'type': 'result',
  'subtype': 'success',
  'is_error': false,
  'result': 'selesai',
  'structured_output': rencana ?? rencanaSah(),
  'usage': {'input_tokens': 100, 'output_tokens': 50},
  'total_cost_usd': 0.01,
});

/// Hasil mentah sukses.
HasilMentahClaude hasilSukses([Map<String, dynamic>? rencana]) =>
    HasilMentahClaude(
      akhir: AkhirJalanClaude.selesai,
      kodeKeluar: 0,
      stdout: stdoutSukses(rencana),
    );

/// Hasil mentah selesai dengan stdout bebas.
HasilMentahClaude hasilStdout(String stdout, {int kode = 0}) =>
    HasilMentahClaude(
      akhir: AkhirJalanClaude.selesai,
      kodeKeluar: kode,
      stdout: stdout,
    );

/// Repositori harga uji.
class HargaUji implements HargaRepository {
  HargaUji(this.daftarBar, {this.refDate});

  List<PriceBar> daftarBar;
  DateTime? refDate;
  int panggilanBar = 0;
  int panggilanKesegaran = 0;
  int? jumlahDiminta;

  @override
  Future<List<PriceBar>> bar(String ticker, {int jumlah = 1300}) async {
    panggilanBar++;
    jumlahDiminta = jumlah;
    return daftarBar;
  }

  @override
  Future<FreshnessRow?> kesegaran(String ticker) async {
    panggilanKesegaran++;
    return FreshnessRow(
      ticker: ticker,
      lastDate: daftarBar.isEmpty ? null : daftarBar.last.tradeDate,
      refDate: refDate,
    );
  }
}

/// Repositori ML uji: satu model produksi dan prediksi yang diberikan.
class MlUji implements MlRepository {
  MlUji(this.daftar);

  List<MlPrediction> daftar;

  /// Bila true, pembacaan daftar model melempar.
  bool galatModel = false;

  @override
  Future<List<MlPrediction>> prediksi(
    String ticker, {
    int batas = 30,
    String? modelVersion,
  }) async => daftar;

  @override
  Future<List<MlModelInfo>> semuaModel() async {
    if (galatModel) throw Exception('model tidak terbaca');
    return const [
      MlModelInfo(version: 'ml-logit-ta-tb10-2026-11-01', isActive: true),
    ];
  }

  @override
  Future<List<MlModelInfo>> modelAktif() async => semuaModel();

  @override
  Future<List<MlPrediction>> prediksiSelesai(
    String modelVersion, {
    int batas = 5000,
  }) async => const [];

  @override
  Future<List<MlPrediction>> prediksiKalibrasi(
    String modelVersion, {
    int batas = 5000,
  }) async => const [];

  @override
  Future<List<MlCycle>> siklus(String ticker) async => const [];

  @override
  Future<List<MarketSignal>> sinyalPasar({int batas = 30}) async => const [];
}

/// Prediksi ML uji pada [tanggal].
MlPrediction mlUji(DateTime tanggal) => MlPrediction(
  ticker: 'BBCA',
  tradeDate: tanggal,
  modelVersion: 'ml-logit-ta-tb10-2026-11-01',
  horizonDays: 10,
  probUp: 0.2721,
  baseRate: 0.2722,
  signal: SinyalMl.netral,
  upperPct: 0.0727,
  lowerPct: 0.0678,
  closePrice: 5800,
);

/// Repositori broker uji: tanpa data (null untuk semua rentang) kecuali diisi.
/// [latest] untuk rentang Latest (dibaca panel), [semua] dan [asing] untuk 7D.
class BrokerUji implements BrokerRepository {
  BrokerUji({this.semua, this.asing, this.latest});

  BrokerRingkasan? latest;
  BrokerRingkasan? semua;
  BrokerRingkasan? asing;

  @override
  Future<BrokerRingkasan?> ringkasan(
    String ticker, {
    DateTime? tanggal,
    String rentang = 'Latest',
    String investor = 'all',
  }) async => rentang == '7D' ? (investor == 'all' ? semua : asing) : latest;

  @override
  Future<List<HariFlow>?> seriFlow(
    String ticker, {
    int jumlahHari = 15,
  }) async => null;
}

/// Toko analisa uji: satu penyimpanan di memori yang dipakai bersama oleh
/// [AnalisaBRepository] (tulis) dan [SwingRepository] (baca ulang, G16).
class TokoAnalisaUji implements AnalisaBRepository {
  TokoAnalisaUji({List<SwingAnalisa>? awal, this.terpakai = 0})
    : baris = [...?awal];

  /// Baris yang dibaca ulang lewat [SwingRepository].
  final List<SwingAnalisa> baris;

  /// Jumlah analisa B hari ini sebelum jalan ini.
  int terpakai;

  /// Bila true, [jumlahAnalisaBHariIni] melempar (mis. jaringan putus).
  bool gagalJumlah = false;

  /// Galat yang dilempar [simpanAnalisaB] bila diisi.
  GalatSimpanAnalisaB? galatSimpan;

  /// Bila true, baris yang disimpan TIDAK muncul saat dibaca ulang.
  bool sembunyikanBarisBaru = false;

  /// Isi yang dikirim ke [simpanAnalisaB].
  final List<AnalisaBUntukSimpan> disimpan = [];

  /// Urutan peristiwa (untuk memeriksa urutan G6/simpan/baca ulang).
  final List<String> peristiwa = [];

  int _urutan = 0;

  static bool _samaHari(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  @override
  Future<bool> adaAnalisaB(String ticker, DateTime tanggalAcuan) async {
    peristiwa.add('ada');
    return baris.any(
      (a) =>
          a.ticker == ticker &&
          ruleVersionCliAnalisaB.contains(a.ruleVersion) &&
          _samaHari(a.tanggal, tanggalAcuan),
    );
  }

  @override
  Future<int> jumlahAnalisaBHariIni() async {
    peristiwa.add('jumlah');
    if (gagalJumlah) throw StateError('jaringan uji putus');
    return terpakai + disimpan.length;
  }

  @override
  Future<String?> analisaTerakhir(String ticker) async {
    SwingAnalisa? t;
    for (final a in baris) {
      if (a.ticker != ticker) continue;
      if (t == null || !a.tanggal.isBefore(t.tanggal)) t = a;
    }
    return t?.id;
  }

  @override
  Future<HasilSimpanAnalisaB> simpanAnalisaB(
    AnalisaBUntukSimpan a, {
    bool Function()? dibatalkan,
  }) async {
    peristiwa.add('simpan');
    final galat = galatSimpan;
    if (galat != null) throw galat;
    final menggantikan = await analisaTerakhir(a.ticker);
    if (dibatalkan?.call() ?? false) throw const SimpanAnalisaBDibatalkan();
    disimpan.add(a);
    if (!sembunyikanBarisBaru) {
      baris.add(
        SwingAnalisa(
          ticker: a.ticker,
          tanggal: a.tanggalAcuan,
          id: 'baru-${++_urutan}',
          arah: a.arah,
          bias: a.bias,
          zonaBawah: a.zonaBawah,
          zonaAtas: a.zonaAtas,
          sl: a.sl,
          tp1: a.tp1,
          tp2: a.tp2,
          keyakinan: a.keyakinan,
          argumen: a.argumen,
          syaratBatal: a.syaratBatal,
          levelBatal: a.levelBatal,
          menggantikanId: menggantikan,
          ruleVersion: ruleVersionAnalisaB,
        ),
      );
    }
    return HasilSimpanAnalisaB(menggantikanId: menggantikan);
  }
}

/// Repositori swing uji yang membaca dari [toko].
class SwingUji implements SwingRepository {
  SwingUji(this.toko);

  final TokoAnalisaUji toko;
  int panggilanSemua = 0;
  int panggilanStatus = 0;

  /// Baris `swing_status` yang dibaca.
  List<SwingStatus> status = const [];

  /// Bila true, pembacaan status melempar.
  bool galatStatus = false;

  /// Bila true, pembacaan daftar analisa melempar.
  bool galatBaca = false;

  /// Dipanggil pada tiap pembacaan daftar, sebelum hasil dikembalikan.
  void Function()? saatBaca;

  @override
  Future<List<SwingAnalisa>> semua({int batas = 200}) async {
    panggilanSemua++;
    toko.peristiwa.add('baca');
    saatBaca?.call();
    if (galatBaca) throw Exception('daftar tidak terbaca');
    return [...toko.baris];
  }

  @override
  Future<List<SwingStatus>> statusSemua() async {
    panggilanStatus++;
    if (galatStatus) throw Exception('status tidak terbaca');
    return status;
  }
}

/// Auth uji yang gagal pada penyegaran ke-[ke] (1 atau 2).
class AuthGagalKe extends AuthTiruan {
  AuthGagalKe(this.ke, {super.sesi});

  final int ke;

  @override
  Future<SesiPengguna?> segarkanSesi() async {
    panggilanSegarkan++;
    return panggilanSegarkan == ke ? null : sesi;
  }
}

/// Jam palsu: waktu diatur tangan, tik dipicu tangan.
class JamPalsu implements JamAnalisaB {
  JamPalsu(this.sekarangPalsu);

  DateTime sekarangPalsu;
  final List<void Function()> _pencacah = [];

  @override
  DateTime sekarang() => sekarangPalsu;

  @override
  void Function() ulangi(Duration selang, void Function() saatTik) {
    _pencacah.add(saatTik);
    return () => _pencacah.remove(saatTik);
  }

  /// Jumlah pencacah yang masih hidup.
  int get pencacahAktif => _pencacah.length;

  /// Memajukan waktu [detik] lalu memicu satu tik.
  void maju(int detik) {
    sekarangPalsu = sekarangPalsu.add(Duration(seconds: detik));
    for (final f in [..._pencacah]) {
      f();
    }
  }
}

/// Semua tiruan untuk satu kontainer uji.
class PerlengkapanUji {
  PerlengkapanUji({
    List<PriceBar>? bar,
    DateTime? refDate,
    TokoAnalisaUji? toko,
    AuthTiruan? auth,
    PenjalanClaudeContoh? penjalan,
    List<MlPrediction>? ml,
    BrokerUji? broker,
    JamPalsu? jam,
    this.peringatanKunci = false,
  }) : harga = HargaUji(bar ?? barUji(), refDate: refDate ?? tanggalAcuanUji),
       toko = toko ?? TokoAnalisaUji(),
       auth = auth ?? AuthTiruan(sesi: sesiUji),
       penjalan = penjalan ?? PenjalanClaudeContoh.urut([hasilSukses()]),
       mlUjiRepo = MlUji(ml ?? [mlUji(tanggalAcuanUji)]),
       broker = broker ?? BrokerUji(),
       jam = jam ?? JamPalsu(sekarangUji);

  final HargaUji harga;
  final TokoAnalisaUji toko;
  final AuthTiruan auth;
  final PenjalanClaudeContoh penjalan;
  final MlUji mlUjiRepo;
  final BrokerUji broker;
  final JamPalsu jam;
  final bool peringatanKunci;

  late final SwingUji swing = SwingUji(toko);

  /// Kontainer dengan semua tiruan terpasang. [tambahan] untuk provider lain
  /// (tidak boleh menimpa ulang yang sudah ditimpa di sini).
  ProviderContainer kontainer([List<Override> tambahan = const []]) {
    final k = ProviderContainer(
      overrides: [
        ...tambahan,
        authRepositoryProvider.overrideWithValue(auth),
        hargaRepositoryProvider.overrideWithValue(harga),
        mlRepositoryProvider.overrideWithValue(mlUjiRepo),
        brokerRepositoryProvider.overrideWithValue(broker),
        brokerLanjutanRepositoryProvider.overrideWithValue(
          const BrokerLanjutanRepositoryContoh(),
        ),
        swingRepositoryProvider.overrideWithValue(swing),
        analisaBRepositoryProvider.overrideWithValue(toko),
        penjalanClaudeProvider.overrideWithValue(penjalan),
        peringatanEnvTerlarangProvider.overrideWithValue(peringatanKunci),
        penyediaAsetAnalisaBProvider.overrideWithValue(
          (jalur) async => 'isi-$jalur',
        ),
        jamAnalisaBProvider.overrideWithValue(jam),
        selangSwingProvider.overrideWithValue(null),
      ],
    );
    return k;
  }
}
