import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:zystock/core/orbit/orbit_model.dart';
import 'package:zystock/core/seluler/ringkasan_malam.dart';
import 'package:zystock/core/seluler/teks_ringkasan.dart';
import 'package:zystock/core/status/freshness_status.dart';
import 'package:zystock/core/swing/status_sentuh.dart';
import 'package:zystock/data/models/freshness_row.dart';
import 'package:zystock/data/models/price_bar.dart';
import 'package:zystock/data/models/swing_analisa.dart';
import 'package:zystock/data/models/swing_status.dart';
import 'package:zystock/data/models/watchlist_item.dart';
import 'package:zystock/data/repositories/harga_repository.dart';
import 'package:zystock/data/repositories/orbit_repository.dart';
import 'package:zystock/data/repositories/ringkasan_repository.dart';
import 'package:zystock/data/repositories/swing_repository.dart';
import 'package:zystock/data/repositories/watchlist_repository.dart';
import 'package:zystock/data/seluler/cache_json.dart';
import 'package:zystock/data/seluler/catatan_galat.dart';
import 'package:zystock/data/seluler/pemeriksa_malam.dart';
import 'package:zystock/data/seluler/penanda_keluar.dart';
import 'package:zystock/data/seluler/pengaturan_seluler.dart';
import 'package:zystock/data/seluler/pengirim_notifikasi.dart';
import 'package:zystock/data/seluler/sesi_latar.dart';
import 'package:zystock/data/seluler/simpanan_ringkasan.dart';

import 'tiruan_notifikasi.dart';

/// Jumat 4 Des 2026.
final _jumat = DateTime.utc(2026, 12, 4);

DateTime _wib(int jam, int menit) => DateTime.utc(2026, 12, 4, jam - 7, menit);

class _Swing implements SwingRepository {
  List<SwingAnalisa> analisa = [
    SwingAnalisa(
      id: '1',
      ticker: 'MMIX',
      tanggal: DateTime.utc(2026, 11, 23),
      zonaBawah: 100,
      zonaAtas: 105,
      sl: 90,
      tp1: 120,
      tp2: 130,
    ),
  ];
  StatusSentuh status = StatusSentuh.menungguEntry;
  DateTime dievaluasi = _wib(21, 30);
  DateTime barTerakhir = _jumat;
  Object? galat;
  void Function()? saatDibaca;
  List<SwingStatus> statusLain = [];

  @override
  Future<List<SwingAnalisa>> semua({int batas = 200}) async {
    saatDibaca?.call();
    if (galat != null) throw galat!;
    return analisa;
  }

  @override
  Future<List<SwingStatus>> statusSemua() async => [
    SwingStatus(
      swingId: '1',
      ticker: 'MMIX',
      tanggalAcuan: DateTime.utc(2026, 11, 23),
      status: status,
      dievaluasiPada: dievaluasi,
      barTerakhir: barTerakhir,
    ),
    ...statusLain,
  ];
}

class _Watchlist implements WatchlistRepository {
  @override
  Future<List<WatchlistItem>> baca({bool hanyaAktif = true}) async => const [
    WatchlistItem(
      id: 'w1',
      ticker: 'MMIX',
      isActive: true,
      brokerCollect: true,
    ),
  ];

  @override
  dynamic noSuchMethod(Invocation i) => throw StateError('HP hanya membaca');

  @override
  Future<void> ubahPilihan(String kode, {required bool nilai}) =>
      throw UnimplementedError();
}

class _Harga implements HargaRepository {
  /// 9 bar sesudah 23 Nov sampai 4 Des (24 Nov sampai 4 Des tanpa akhir pekan).
  @override
  Future<List<PriceBar>> bar(String ticker, {int jumlah = 1300}) async => [
    for (final h in [23, 24, 25, 26, 27, 30])
      PriceBar(
        ticker: ticker,
        tradeDate: DateTime.utc(2026, 11, h),
        close: 110,
      ),
    for (final h in [1, 2, 3, 4])
      PriceBar(
        ticker: ticker,
        tradeDate: DateTime.utc(2026, 12, h),
        close: 111,
      ),
  ];

  @override
  Future<FreshnessRow?> kesegaran(String ticker) async => null;
}

class _Ringkasan implements RingkasanRepository {
  DateTime hargaSampai = _jumat;
  bool brokerAda = true;
  Set<String> tanpaHarga = {};

  @override
  Future<List<FreshnessRow>> kesegaran(List<String> kode) async => [
    for (final k in kode)
      if (!tanpaHarga.contains(k))
        FreshnessRow(ticker: k, lastDate: hargaSampai),
  ];

  @override
  Future<Set<String>> brokerMasuk(DateTime tanggal, List<String> kode) async =>
      brokerAda ? kode.toSet() : {};
}

class _Orbit implements OrbitRepository {
  DateTime? tanggal = _jumat;
  Object? galat;

  @override
  Future<OrbitSnapshot> baca() async {
    if (galat != null) throw galat!;
    if (tanggal == null) return OrbitSnapshot.kosong;
    return OrbitSnapshot(
      matahari: null,
      sektor: const [],
      saham: [
        OrbitSaham(
          kode: 'MMIX',
          hari: [OrbitHari(tanggal: tanggal)],
        ),
      ],
    );
  }
}

class _Rig {
  _Rig(this.folder, this.pengaturan)
    : cache = CacheJson(Directory('${folder.path}/cache')),
      penanda = PenandaKeluar(File('${folder.path}/penanda')),
      catatan = CatatanGalat(File('${folder.path}/log.txt'));

  final Directory folder;
  final PengaturanSeluler pengaturan;
  final CacheJson cache;
  final PenandaKeluar penanda;
  final CatatanGalat catatan;
  final PengirimTiruan notifikasi = PengirimTiruan();
  final _Swing swing = _Swing();
  final _Ringkasan ringkasan = _Ringkasan();
  final _Orbit orbit = _Orbit();
  SesiLatar? sesi;
  int sesiDibuka = 0;

  Future<HasilPeriksa> jalankan(DateTime waktu, {bool uji = false}) =>
      PemeriksaMalam(
        pengaturan: pengaturan,
        cache: cache,
        penanda: penanda,
        catatan: catatan,
        notifikasi: notifikasi,
        sekarang: () => waktu,
        bukaSesi: () async {
          sesiDibuka++;
          return sesi ??
              SesiSiap(
                userId: 'u1',
                sumber: SumberRingkasan(
                  swing: swing,
                  watchlist: _Watchlist(),
                  harga: _Harga(),
                  ringkasan: ringkasan,
                  orbit: orbit,
                ),
              );
        },
      ).jalankan(uji: uji);

  List<RingkasanMalam> get tersimpan => SimpananRingkasan(cache).daftar('u1');
}

Future<_Rig> _rig({bool nyala = true}) async {
  SharedPreferencesAsyncPlatform.instance =
      InMemorySharedPreferencesAsync.empty();
  final pengaturan = await PengaturanSeluler.buka();
  await pengaturan.aturRingkasanMalam(nyala);
  final folder = Directory.systemTemp.createTempSync('zy_malam');
  addTearDown(() => folder.deleteSync(recursive: true));
  return _Rig(folder, pengaturan);
}

String _jwt(int exp) {
  String b(Map<String, Object> m) =>
      base64Url.encode(utf8.encode(jsonEncode(m))).replaceAll('=', '');
  return '${b({'alg': 'HS256'})}.${b({'exp': exp, 'sub': 'u1'})}.x';
}

String _sesiJson(int exp, String segar, {String user = 'u1'}) => jsonEncode({
  'access_token': _jwt(exp),
  'token_type': 'bearer',
  'refresh_token': segar,
  'user': {
    'id': user,
    'app_metadata': <String, Object>{},
    'user_metadata': <String, Object>{},
    'aud': 'authenticated',
    'created_at': '2026-01-01T00:00:00Z',
  },
});

void main() {
  test('terkirim sekali per tanggal bursa, cache ikut terisi', () async {
    final r = await _rig();

    expect(await r.jalankan(_wib(21, 45)), HasilPeriksa.terkirim);
    expect(r.notifikasi.terkirim, hasLength(1));
    expect(r.tersimpan.single.tanggal, _jumat);
    // Isi cache watchlist dan analisa (R9).
    expect(
      r.cache.baca('u1', 'swing|${SwingRepository.batasAnalisa}'),
      isNotNull,
    );
    expect(r.cache.baca('u1', 'swing_status'), isNotNull);
    expect(r.cache.baca('u1', 'watchlist|aktif'), isNotNull);
    expect(r.pengaturan.pemeriksaanTerakhir, isNotNull);

    expect(await r.jalankan(_wib(22, 45)), HasilPeriksa.bukanWaktunya);
    expect(r.notifikasi.terkirim, hasLength(1));
  });

  test('9 bar sesudah acuan dan masih menunggu: akan kedaluwarsa', () async {
    final r = await _rig();
    await r.jalankan(_wib(22, 0));
    expect(
      r.tersimpan.single.bagian[BagianRingkasan.kedaluwarsaBesok]!.map(
        (b) => b.kode,
      ),
      ['MMIX'],
    );
  });

  test('malam berikutnya membandingkan dengan catatan', () async {
    final r = await _rig();
    await r.jalankan(_wib(22, 0));
    expect(r.tersimpan.single.bagian[BagianRingkasan.status], isNull);

    r.swing
      ..status = StatusSentuh.batalSebelumEntry
      ..dievaluasi = DateTime.utc(2026, 12, 7, 14, 30)
      ..barTerakhir = DateTime.utc(2026, 12, 7);
    r.ringkasan.hargaSampai = DateTime.utc(2026, 12, 7);
    r.orbit.tanggal = DateTime.utc(2026, 12, 7);
    await r.jalankan(DateTime.utc(2026, 12, 7, 15));

    final berubah = r.tersimpan.first.bagian[BagianRingkasan.status]!;
    expect(berubah.single.ke, StatusSentuh.batalSebelumEntry);
    expect(r.tersimpan, hasLength(2));
  });

  test('data belum masuk: menunggu sampai 22.15, lalu menyebutnya', () async {
    final r = await _rig();
    r.ringkasan.hargaSampai = DateTime.utc(2026, 12, 3);

    expect(await r.jalankan(_wib(22, 14)), HasilPeriksa.menungguData);
    // Ulang berjeda WorkManager berlipat ganda dan bisa melompati 22.15;
    // menunggu data cukup sampai pemeriksaan berkala berikutnya.
    expect(HasilPeriksa.menungguData.perluDiulang, isFalse);
    expect(HasilPeriksa.cobaLagi.perluDiulang, isTrue);
    expect(r.notifikasi.terkirim, isEmpty);
    expect(r.tersimpan, isEmpty);

    expect(await r.jalankan(_wib(22, 15)), HasilPeriksa.terkirim);
    expect(
      kalimatBelumMasuk(r.notifikasi.terkirim.single),
      'Data Jum, 4 Des belum lengkap: harga',
    );
  });

  test('jam ringkasan pilihan dipakai pemeriksa latar (JR1, JR2)', () async {
    final r = await _rig();
    await r.pengaturan.aturJamRingkasan(22 * 60 + 30);
    expect(await r.jalankan(_wib(22, 0)), HasilPeriksa.bukanWaktunya);
    r.ringkasan.brokerAda = false;
    expect(await r.jalankan(_wib(22, 59)), HasilPeriksa.menungguData);
    expect(await r.jalankan(_wib(23, 0)), HasilPeriksa.terkirim);
  });

  for (final (ambang, status, dekat) in [
    (2.0, StatusSentuh.menungguEntry, false),
    (4.0, StatusSentuh.menungguEntry, true),
    // Sudah entry dan tidak ditandai server: harganya tetap harus diambil.
    (3.0, StatusSentuh.entryTersentuh, true),
  ]) {
    test('ambang $ambang pada ${status.name} (JR8)', () async {
      final r = await _rig();
      await r.pengaturan.aturAmbangMendekati(ambang);
      r.swing
        ..status = status
        ..analisa = [
          SwingAnalisa(
            id: '1',
            ticker: 'MMIX',
            tanggal: DateTime.utc(2026, 11, 23),
            zonaBawah: 100,
            zonaAtas: 107,
            sl: 108,
            tp1: 120,
            tp2: 130,
          ),
        ];
      await r.jalankan(_wib(22, 0));
      final ringkasan = r.tersimpan.single;
      expect(
        ringkasan.bagian[BagianRingkasan.mendekati]?.map((b) => b.kode) ?? [],
        dekat ? ['MMIX'] : isEmpty,
      );
      expect(ringkasan.ambang, ambang);
    });
  }

  test('broker belum masuk juga ditunggu', () async {
    final r = await _rig();
    r.ringkasan.brokerAda = false;
    expect(await r.jalankan(_wib(22, 0)), HasilPeriksa.menungguData);
  });

  test('status belum memakai bar hari itu: ditunggu lalu disebut', () async {
    final r = await _rig();
    r.swing.barTerakhir = DateTime.utc(2026, 12, 3);

    expect(await r.jalankan(_wib(22, 0)), HasilPeriksa.menungguData);
    expect(await r.jalankan(_wib(22, 15)), HasilPeriksa.terkirim);
    expect(
      kalimatBelumMasuk(r.tersimpan.single),
      'Data Jum, 4 Des belum lengkap: status swing',
    );
    // Daftar kosong dari evaluasi yang belum lengkap bukan "0".
    expect(r.tersimpan.single.bagian[BagianRingkasan.mendekati], isNull);
  });

  test('analisa selesai tidak membuat harga ditunggu', () async {
    final r = await _rig();
    r.swing.analisa = [
      ...r.swing.analisa,
      SwingAnalisa(id: '2', ticker: 'LAMA', tanggal: DateTime.utc(2026, 10, 1)),
    ];
    r.swing.statusLain = [
      SwingStatus(
        swingId: '2',
        ticker: 'LAMA',
        tanggalAcuan: DateTime.utc(2026, 10, 1),
        status: StatusSentuh.kedaluwarsa,
        dievaluasiPada: _wib(21, 30),
      ),
    ];
    r.ringkasan.tanpaHarga = {'LAMA'};

    expect(await r.jalankan(_wib(22, 0)), HasilPeriksa.terkirim);
    expect(r.tersimpan.single.kesegaran.harga, FreshnessStatus.segar);
  });

  test('angka harian gagal: ditunggu, lalu disebut', () async {
    final r = await _rig();
    r.orbit.galat = const SocketException('putus');

    expect(await r.jalankan(_wib(22, 0)), HasilPeriksa.menungguData);
    expect(await r.jalankan(_wib(22, 15)), HasilPeriksa.terkirim);
    expect(
      kalimatBelumMasuk(r.tersimpan.single),
      'Data Jum, 4 Des belum lengkap: angka harian',
    );
  });

  test('hanya galat token yang berarti harus masuk ulang', () {
    expect(
      sesiHabis(
        const AuthApiException('x', statusCode: '400', code: 'session_expired'),
      ),
      isTrue,
    );
    expect(sesiHabis(const AuthException('Invalid Refresh Token')), isTrue);
    expect(
      sesiHabis(
        const AuthApiException(
          'Too many requests',
          statusCode: '429',
          code: 'over_request_rate_limit',
        ),
      ),
      isFalse,
    );
  });

  test('offline: tanpa notifikasi palsu, log tanpa pesan galat', () async {
    final r = await _rig();
    r.swing.galat = const SocketException('rahasia.contoh token=abc');

    expect(await r.jalankan(_wib(22, 30)), HasilPeriksa.cobaLagi);
    expect(r.notifikasi.terkirim, isEmpty);
    expect(r.tersimpan, isEmpty);
    expect(r.pengaturan.ringkasanTerakhir, isNull);
    expect(r.catatan.baca(), contains('ringkasan | jaringan'));
    expect(r.catatan.baca(), isNot(contains('token')));
    expect(r.catatan.baca(), isNot(contains('rahasia')));
  });

  test('sesi berakhir: satu notifikasi, lalu berhenti', () async {
    final r = await _rig();
    r.sesi = const SesiBerakhir();

    expect(await r.jalankan(_wib(21, 45)), HasilPeriksa.sesiBerakhir);
    expect(await r.jalankan(_wib(22, 45)), HasilPeriksa.sesiBerakhir);
    expect(r.notifikasi.masuk, 1);
    expect(r.sesiDibuka, 1);
  });

  test('izin ditolak: ringkasan tetap disimpan', () async {
    final r = await _rig();
    r.notifikasi.izin = false;
    expect(
      await r.jalankan(_wib(22, 0)),
      HasilPeriksa.tersimpanTanpaNotifikasi,
    );
    expect(r.tersimpan, hasLength(1));
    expect(r.notifikasi.terkirim, isEmpty);
  });

  test('keluar akun selagi berjalan: tidak ada yang tertinggal', () async {
    final r = await _rig();
    r.swing.saatDibaca = r.penanda.naikkan;

    expect(await r.jalankan(_wib(22, 0)), HasilPeriksa.tanpaSesi);
    expect(r.tersimpan, isEmpty);
    expect(r.cache.baca('u1', 'swing|${SwingRepository.batasAnalisa}'), isNull);
    expect(r.notifikasi.terkirim, isEmpty);
  });

  test('saklar induk mati: sesi tidak dibuka', () async {
    final r = await _rig(nyala: false);
    expect(await r.jalankan(_wib(22, 0)), HasilPeriksa.dimatikan);
    expect(r.sesiDibuka, 0);
  });

  test('mode uji: mengirim tanpa menyimpan apa pun', () async {
    final r = await _rig(nyala: false);
    expect(await r.jalankan(_wib(9, 0), uji: true), HasilPeriksa.terkirim);
    expect(r.tersimpan, isEmpty);
    expect(r.pengaturan.ringkasanTerakhir, isNull);
    expect(r.cache.baca('u1', 'swing|${SwingRepository.batasAnalisa}'), isNull);
  });

  test('hanya sesi akun yang sama dan lebih baru yang dipakai app', () {
    final kini = Session.fromJson(
      jsonDecode(_sesiJson(1000, 'lama')) as Map<String, dynamic>,
    )!;
    final baru = _sesiJson(2000, 'baru');
    expect(sesiLebihBaru(baru, kini), baru);
    expect(sesiLebihBaru(_sesiJson(500, 'tua'), kini), isNull);
    expect(sesiLebihBaru(_sesiJson(2000, 'lama'), kini), isNull);
    expect(sesiLebihBaru(_sesiJson(2000, 'baru', user: 'u2'), kini), isNull);
    expect(sesiLebihBaru('rusak', kini), isNull);
    expect(sesiLebihBaru(null, kini), isNull);
  });

  test('ketukan notifikasi diterjemahkan', () {
    expect(tujuanDari('ringkasan', null), isA<BukaRingkasan>());
    expect(tujuanDari('ringkasan', 'buka'), isA<BukaRingkasan>());
    final bisu = tujuanDari('ringkasan', 'bisu:MMIX');
    expect(bisu, isA<BisukanSaham>());
    expect((bisu! as BisukanSaham).kode, 'MMIX');
    expect(tujuanDari('masuk', null), isA<BukaMasuk>());
    expect(tujuanDari('lain', null), isNull);
    expect(tujuanDari(null, null), isNull);
  });
}
