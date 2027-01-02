import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:supabase_flutter/supabase_flutter.dart'
    show
        AuthClientOptions,
        AuthException,
        AuthFlowType,
        AuthRetryableFetchException,
        PostgrestException,
        SupabaseClient;
import 'package:zystock/core/swing/status_sentuh.dart';
import 'package:zystock/data/models/json_helper.dart';
import 'package:zystock/data/models/swing_analisa.dart';
import 'package:zystock/data/models/swing_status.dart';
import 'package:zystock/data/models/watchlist_item.dart';
import 'package:zystock/data/repositories/watchlist_repository_contoh.dart';
import 'package:zystock/data/seluler/cache_json.dart';
import 'package:zystock/data/seluler/codec_cache.dart';
import 'package:zystock/data/seluler/lapisan_cache.dart';
import 'package:zystock/data/seluler/repositori_cache.dart';
import 'package:zystock/features/seluler/panel_broker_summary_hp.dart'
    show pesanGagalBroker;

import 'tiruan_seluler.dart';

/// Kunci utama (bar harga), yang menentukan banner.
const String _kunci = 'bar|KKK|250';

final DateTime _sore = DateTime.utc(2026, 12, 4, 13, 14);

LapisanCache _lapisan(
  CacheJson cache, {
  String? Function()? pemilik,
  DateTime Function()? sekarang,
  Duration batas = const Duration(seconds: 20),
}) {
  final l = LapisanCache(
    cache: cache,
    pemilik: pemilik ?? () => 'pengguna-uji',
    sekarang: sekarang ?? () => _sore,
    batasWaktu: batas,
  );
  addTearDown(l.dispose);
  return l;
}

Future<String> _baca(LapisanCache l, Future<String> Function() server) async {
  final hasil = await l.baca<String>(
    kunci: _kunci,
    dariServer: server,
    keJson: (v) => v,
    dariJson: (j) => j! as String,
  );
  // Penulisan cache tidak ditunggu jalur baca (REV6); tes menunggunya.
  await l.cache.tungguTulis();
  return hasil;
}

void main() {
  test('tanpa cache: dari server, lalu disimpan', () async {
    final cache = cacheSementara(addTearDown);
    final l = _lapisan(cache);

    expect(await _baca(l, () async => 'server'), 'server');
    expect(cache.baca('pengguna-uji', _kunci)!.data, 'server');
    expect(l.sajian(_kunci)!.diambilPada, _sore);
    expect(l.offline, isFalse);
  });

  test('ada cache: cache dulu, server di belakang, lalu dipakai', () async {
    final cache = cacheSementara(addTearDown);
    await _baca(_lapisan(cache), () async => 'lama');

    // Sesi app baru dengan cache yang sama.
    final l = _lapisan(cache);
    final datang = l.kunciBaru.first;
    final tahan = Completer<String>();
    var panggilan = 0;
    Future<String> server() {
      panggilan++;
      return tahan.future;
    }

    expect(await _baca(l, server), 'lama');
    tahan.complete('baru');
    expect(await datang, _kunci);
    expect(await _baca(l, server), 'baru');
    expect(
      panggilan,
      1,
      reason: 'hasil belakang layar dipakai, bukan minta lagi',
    );
  });

  test(
    'offline dengan cache: data lama, ditandai offline dan waktunya',
    () async {
      final cache = cacheSementara(addTearDown);
      await _baca(_lapisan(cache), () async => 'lama');

      final l = _lapisan(cache, sekarang: () => DateTime.utc(2026, 12, 6));
      Future<String> putus() async => throw const SocketException('putus');
      expect(await _baca(l, putus), 'lama');
      await pumpEventQueue();
      expect(l.offline, isTrue);
      expect(l.diambilTertinggal, _sore);
      // Bacaan berikutnya (bukan pertama) tetap jatuh ke cache.
      expect(await _baca(l, putus), 'lama');
      expect(l.offline, isTrue);
    },
  );

  test(
    'offline tanpa cache: galat diteruskan, tidak ada angka pengisi',
    () async {
      final l = _lapisan(cacheSementara(addTearDown));

      await expectLater(
        _baca(l, () async => throw const SocketException('putus')),
        throwsA(isA<SocketException>()),
      );
      expect(l.offline, isTrue);
      expect(l.diambilTertinggal, isNull);
    },
  );

  test('batas waktu BUKAN offline: galat server (K-R3)', () async {
    final l = _lapisan(
      cacheSementara(addTearDown),
      batas: const Duration(milliseconds: 20),
    );

    await expectLater(
      _baca(l, () => Completer<String>().future),
      throwsA(isA<TimeoutException>()),
    );
    expect(l.offline, isFalse);
    expect(l.galatServer, isTrue);
    expect(l.sajian(_kunci)!.gagal, JenisGagal.server);
  });

  test('galat server bukan offline', () async {
    final l = _lapisan(cacheSementara(addTearDown));

    await expectLater(
      _baca(l, () async => throw const PostgrestException(message: 'tolak')),
      throwsA(isA<PostgrestException>()),
    );
    expect(l.offline, isFalse);
    expect(l.galatServer, isTrue);
  });

  test('pengelompokan galat', () {
    expect(jenisGagal(AuthRetryableFetchException()), JenisGagal.offline);
    expect(jenisGagal(const AuthException('sesi')), JenisGagal.server);
    expect(jenisGagal(const ParsingGalat('t', 'k', 'a')), JenisGagal.server);
    expect(jenisGagal(StateError('x')), JenisGagal.server);
    expect(jenisGagal(const SocketException('x')), JenisGagal.offline);
    expect(jenisGagal(const HttpException('x')), JenisGagal.offline);
    expect(jenisGagal(TimeoutException('lambat')), JenisGagal.server);
    expect(
      jenisGagal(const PostgrestException(message: '504')),
      JenisGagal.server,
    );
    expect(
      jenisGagal(const PostgrestException(message: 'x', code: '504')),
      JenisGagal.server,
    );
    // Penyegaran token dijawab server (REV13): ada kode status, bukan offline.
    for (final kode in ['500', '502', '503', '504', '520']) {
      expect(
        jenisGagal(AuthRetryableFetchException(statusCode: kode)),
        JenisGagal.server,
        reason: kode,
      );
    }
  });

  test(
    'pesan panel broker: 5xx saat segarkan token bukan "tidak ada koneksi"',
    () {
      expect(
        pesanGagalBroker(AuthRetryableFetchException(statusCode: '504')),
        'Data broker gagal dibaca.',
      );
      expect(
        pesanGagalBroker(AuthRetryableFetchException()),
        'Tidak ada koneksi. Data broker tidak disimpan di HP.',
      );
    },
  );

  // Perbaikan REV13 bertumpu pada perilaku paket `gotrue`: kode status hanya
  // diisi bila server menjawab. `getUser` memakai lapisan fetch yang sama
  // dengan penyegaran token, tanpa pengulangan 12 detiknya.
  test(
    'galat asli gotrue: jawaban 5xx server, putus jaringan offline',
    () async {
      Future<Object> galatDari(
        Future<http.Response> Function(http.Request) server,
      ) async {
        final klien = SupabaseClient(
          'https://contoh.invalid',
          'bukan-kunci',
          authOptions: const AuthClientOptions(
            authFlowType: AuthFlowType.implicit,
            autoRefreshToken: false,
          ),
          httpClient: MockClient(server),
        );
        addTearDown(klien.dispose);
        try {
          await klien.auth.getUser('bukan-token');
        } on Object catch (galat) {
          return galat;
        }
        fail('getUser seharusnya gagal');
      }

      final gerbang = await galatDari(
        (_) async => http.Response('<html>504 Gateway Time-out</html>', 504),
      );
      expect(gerbang, isA<AuthRetryableFetchException>());
      expect(jenisGagal(gerbang), JenisGagal.server);

      final putus = await galatDari(
        (_) async => throw http.ClientException('putus'),
      );
      expect(putus, isA<AuthRetryableFetchException>());
      expect(jenisGagal(putus), JenisGagal.offline);
    },
  );

  test(
    'server tiruan: tiap jenis galat dipetakan ke banner yang benar',
    () async {
      // Satu kunci utama per percobaan; yang dibaca hanya keadaan lapisan.
      final kasus = <String, (Object, bool offline, bool server)>{
        'bar|AAA|250': (const SocketException('putus'), true, false),
        'bar|BBB|250': (AuthRetryableFetchException(), true, false),
        'bar|FFF|250': (
          AuthRetryableFetchException(statusCode: '504'),
          false,
          true,
        ),
        'bar|CCC|250': (TimeoutException('lambat'), false, true),
        'bar|DDD|250': (
          const PostgrestException(message: 'gerbang', code: '504'),
          false,
          true,
        ),
        'bar|EEE|250': (
          const PostgrestException(message: 'galat', code: '500'),
          false,
          true,
        ),
      };
      for (final MapEntry(:key, :value) in kasus.entries) {
        final l = _lapisan(cacheSementara(addTearDown));
        await expectLater(
          l.baca<String>(
            kunci: key,
            dariServer: () async => throw value.$1,
            keJson: (v) => v,
            dariJson: (j) => j! as String,
          ),
          throwsA(anything),
          reason: key,
        );
        expect(l.offline, value.$2, reason: key);
        expect(l.galatServer, value.$3, reason: key);
      }
    },
  );

  test(
    'kunci kesegaran offline tidak memicu banner bila bar berhasil',
    () async {
      final l = _lapisan(cacheSementara(addTearDown));
      await expectLater(
        l.baca<String>(
          kunci: 'kesegaran|BBCA.JK',
          dariServer: () async => throw const SocketException('putus'),
          keJson: (v) => v,
          dariJson: (j) => j! as String,
        ),
        throwsA(isA<SocketException>()),
      );
      expect(l.sajian('kesegaran|BBCA.JK')!.gagal, JenisGagal.offline);
      // Yang menentukan banner hanya kunci utama.
      expect(l.offline, isFalse);
      expect(l.galatServer, isFalse);
      expect(l.diambilTertinggal, isNull);

      expect(await _baca(l, () async => 'ok'), 'ok');
      expect(l.offline, isFalse);
      expect(l.galatServer, isFalse);
    },
  );

  test(
    'kunci kesegaran yang kena batas waktu tidak memicu galat server',
    () async {
      final l = _lapisan(
        cacheSementara(addTearDown),
        batas: const Duration(milliseconds: 20),
      );
      await expectLater(
        l.baca<String>(
          kunci: 'kesegaran|^JKSE',
          dariServer: () => Completer<String>().future,
          keJson: (v) => v,
          dariJson: (j) => j! as String,
        ),
        throwsA(isA<TimeoutException>()),
      );
      expect(l.galatServer, isFalse);
      expect(l.offline, isFalse);
    },
  );

  test('kunci utama: bar, makro (indeks), watchlist; bukan kesegaran', () {
    expect(LapisanCache.kunciUtama('bar|BBCA.JK|250'), isTrue);
    expect(LapisanCache.kunciUtama('makro|^JKSE|250'), isTrue);
    expect(LapisanCache.kunciUtama('watchlist|aktif'), isTrue);
    expect(LapisanCache.kunciUtama('kesegaran|BBCA.JK'), isFalse);
  });

  test('server terjangkau lagi: tanda offline hilang', () async {
    final l = _lapisan(cacheSementara(addTearDown));
    await expectLater(
      _baca(l, () async => throw const SocketException('x')),
      throwsA(anything),
    );
    expect(l.offline, isTrue);

    await l.baca<String>(
      kunci: 'bar|LAIN|250',
      dariServer: () async => 'ok',
      keJson: (v) => v,
      dariJson: (j) => j! as String,
    );
    expect(l.offline, isFalse);
  });

  test(
    'sesi mati di tengah jalan: jawaban kosong tidak menimpa cache',
    () async {
      final cache = cacheSementara(addTearDown);
      await _baca(_lapisan(cache), () async => 'baik');

      String? akun = 'pengguna-uji';
      final l = _lapisan(cache, pemilik: () => akun);
      // Bacaan pertama dari cache; yang di belakang menemukan sesi sudah mati.
      expect(
        await _baca(l, () async {
          akun = null;
          return '';
        }),
        'baik',
      );
      await pumpEventQueue();
      expect(cache.baca('pengguna-uji', _kunci)!.data, 'baik');
      expect(l.galatServer, isTrue);
      expect(l.offline, isFalse);
    },
  );

  test('kegagalan lama tidak menimpa keberhasilan yang lebih baru', () async {
    final cache = cacheSementara(addTearDown);
    await _baca(_lapisan(cache), () async => 'lama');

    final l = _lapisan(cache);
    final lambat = Completer<String>();
    expect(await _baca(l, () => lambat.future), 'lama');
    // Tarik untuk menyegarkan selagi permintaan pertama masih menggantung.
    expect(await _baca(l, () async => 'baru'), 'baru');

    lambat.completeError(const SocketException('batas waktu'));
    await pumpEventQueue();
    expect(l.offline, isFalse);
    expect(cache.baca('pengguna-uji', _kunci)!.data, 'baru');
  });

  test('keberhasilan kunci lain tidak menghapus tanda offline data lama; '
      'kunci itu diminta dibaca ulang', () async {
    final cache = cacheSementara(addTearDown);
    await _baca(_lapisan(cache), () async => 'lama');
    final l = _lapisan(cache);
    await _baca(l, () async => throw const SocketException('x'));
    await pumpEventQueue();
    expect(l.offline, isTrue);

    final diminta = <String>[];
    final langganan = l.kunciBaru.listen(diminta.add);
    addTearDown(langganan.cancel);
    await l.baca<String>(
      kunci: 'bar|LAIN|250',
      dariServer: () async => 'ok',
      keJson: (v) => v,
      dariJson: (j) => j! as String,
    );
    await pumpEventQueue();
    expect(l.offline, isTrue, reason: 'layar masih menampilkan data lama');
    expect(diminta, [_kunci]);

    expect(await _baca(l, () async => 'baru'), 'baru');
    expect(l.offline, isFalse);
  });

  test(
    'lupakanSesi: permintaan yang masih berjalan tidak meninggalkan tanda',
    () async {
      final l = _lapisan(cacheSementara(addTearDown));
      final lambat = Completer<String>();
      final hasil = _baca(l, () => lambat.future);

      l.lupakanSesi();
      lambat.completeError(const SocketException('x'));
      await expectLater(hasil, throwsA(isA<SocketException>()));
      expect(l.offline, isFalse);
      expect(l.sajian(_kunci), isNull);
    },
  );

  test(
    'keluar akun saat permintaan berjalan: tidak ada yang tertulis',
    () async {
      final cache = cacheSementara(addTearDown);
      final l = _lapisan(cache);
      final tahan = Completer<String>();
      final hasil = _baca(l, () => tahan.future);

      l.hapus();
      tahan.complete('rahasia akun lama');
      await hasil;
      expect(isiSemuaCache(cache), isEmpty);
      expect(l.sajian(_kunci), isNull);
    },
  );

  test('belum masuk: tidak membaca dan tidak menulis cache', () async {
    final cache = cacheSementara(addTearDown);
    final l = _lapisan(cache, pemilik: () => null);

    expect(await _baca(l, () async => 'x'), 'x');
    expect(isiSemuaCache(cache), isEmpty);
  });

  test('cache berbentuk salah dianggap tidak ada', () async {
    final cache = cacheSementara(addTearDown);
    cache.tulis(
      'pengguna-uji',
      'k',
      {'bukan': 'teks'},
      diambilPada: _sore,
      generasi: cache.generasi,
    );

    expect(await _baca(_lapisan(cache), () async => 'server'), 'server');
  });

  group('bentuk di cache', () {
    test('harga dan kesegaran bolak-balik utuh', () async {
      final cache = cacheSementara(addTearDown);
      final asal = HargaTiruan();
      await HargaRepositoryCache(
        asal,
        _lapisan(cache),
      ).bar('^JKSE', jumlah: 120);
      await HargaRepositoryCache(asal, _lapisan(cache)).kesegaran('^JKSE');
      await cache.tungguTulis();

      asal.galat = const SocketException('putus');
      final repo = HargaRepositoryCache(asal, _lapisan(cache));
      final bar = await repo.bar('^JKSE', jumlah: 120);
      final baris = (await repo.kesegaran('^JKSE'))!;

      expect(bar.map(barKeJson).toList(), barIhsg().map(barKeJson).toList());
      expect(bar.last.tradeDate, jumat);
      expect(bar.last.volume, 0, reason: 'nol sungguhan tetap nol');
      expect(bar.first.volume, isNull, reason: 'tidak ada tetap null');
      expect(kesegaranKeJson(baris), kesegaranKeJson(segarIhsg()));
    });

    test('analisa swing bolak-balik utuh', () {
      final asli = SwingAnalisa(
        id: 's1',
        ticker: 'BBCA',
        tanggal: jumat,
        bias: BiasSwing.menungguKonfirmasi,
        arah: ArahSwing.turun,
        zonaBawah: 9000,
        zonaAtas: 9100,
        sl: 8800,
        tp1: 9400,
        tp2: 9600,
        keyakinan: 3,
        argumen: const [ArgumenSwing(SumberArgumen.broker, 'akumulasi')],
        syaratBatal: 'tutup di bawah 8.900',
        levelBatal: 8900,
        menggantikanId: 's0',
        hasil: HasilSwing.cutLoss,
      );

      final balik = swingDariJson(swingKeJson(asli));
      expect(swingKeJson(balik), swingKeJson(asli));
      expect(balik.hasil, HasilSwing.cutLoss);
      expect(balik.argumen.single.teks, 'akumulasi');
      // Setiap nilai enum punya teks yang dikenali parser.
      for (final h in HasilSwing.values) {
        final a = SwingAnalisa(ticker: 'BBCA', tanggal: jumat, hasil: h);
        expect(swingDariJson(swingKeJson(a)).hasil, h);
      }
      for (final r in ArahSwing.values) {
        final a = SwingAnalisa(ticker: 'BBCA', tanggal: jumat, arah: r);
        expect(swingDariJson(swingKeJson(a)).arah, r);
      }
    });

    test('status swing dan watchlist bolak-balik utuh', () {
      for (final s in StatusSentuh.values) {
        final asli = SwingStatus(
          swingId: 's1',
          ticker: 'BBCA',
          tanggalAcuan: jumat,
          status: s,
          mendekatiLevel: false,
          dievaluasiPada: _sore,
        );
        final balik = SwingStatus.dariJson(statusSwingKeJson(asli));
        expect(balik.status, s);
        expect(statusSwingKeJson(balik), statusSwingKeJson(asli));
      }
      const w = WatchlistItem(id: '1', ticker: 'BBCA', isActive: true);
      expect(
        watchlistKeJson(WatchlistItem.fromJson(watchlistKeJson(w))),
        watchlistKeJson(w),
      );
      const p = WatchlistItem(
        id: '2',
        ticker: 'CUAN',
        isActive: true,
        pilihan: true,
      );
      expect(
        WatchlistItem.fromJson(watchlistKeJson(p)).pilihan,
        isTrue,
        reason: 'pilihan tidak boleh hilang di cache',
      );
    });

    test('watchlist di HP hanya dibaca (K3)', () async {
      final repo = WatchlistRepositoryCache(
        WatchlistRepositoryContoh(),
        _lapisan(cacheSementara(addTearDown)),
      );
      await expectLater(repo.tambah('BBCA'), throwsUnsupportedError);
      await expectLater(repo.nonaktifkan('BBCA'), throwsUnsupportedError);
      await expectLater(
        repo.ubahBroker('BBCA', nilai: true),
        throwsUnsupportedError,
      );
      await expectLater(
        repo.ubahPilihan('BBCA', nilai: true),
        throwsUnsupportedError,
      );
    });
  });
}
