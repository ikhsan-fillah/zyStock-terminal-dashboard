// Simpanan chat di HP (CP27) dan pilihan repositori per mode (CP3).
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/chat_hp/model_chat_hp.dart';
import 'package:zystock/core/config/app_config.dart';
import 'package:zystock/data/repositories/chat_hp_repository_contoh.dart';
import 'package:zystock/data/repositories/providers.dart'
    show appConfigProvider;
import 'package:zystock/data/repositories/providers_chat_hp.dart';
import 'package:zystock/data/seluler/cache_json.dart';
import 'package:zystock/data/seluler/chat_hp_cache.dart';
import 'package:zystock/data/seluler/lapisan_cache.dart';

class _Putus extends ChatHpRepositoryContoh {
  bool putus = false;

  /// Dijalankan di tengah permintaan [daftar].
  void Function()? ditengah;

  @override
  Future<List<ChatHp>> daftar() async {
    if (putus) throw const GalatChatHp(JenisGalatChatHp.jaringan);
    final hasil = await super.daftar();
    ditengah?.call();
    return hasil;
  }
}

void main() {
  late Directory akar;
  late CacheJson cache;
  late _Putus server;
  String? akun;
  late ChatHpRepositoryCache repo;

  setUp(() {
    akar = Directory.systemTemp.createTempSync('chat_hp_cache');
    cache = CacheJson(akar);
    server = _Putus();
    akun = 'akun-1';
    repo = ChatHpRepositoryCache(
      server,
      LapisanCache(cache: cache, pemilik: () => akun),
    );
  });

  tearDown(() {
    if (akar.existsSync()) akar.deleteSync(recursive: true);
  });

  test('daftar dari server disimpan untuk dibaca saat offline', () async {
    expect(repo.tersimpan(), isNull);
    final chat = await repo.buatChat('BBCA');
    await repo.kirim(chat, 'satu');
    await repo.daftar();
    await cache.tungguTulis();
    server.putus = true;
    await expectLater(repo.daftar(), throwsA(isA<GalatChatHp>()));
    final lama = repo.tersimpan()!;
    expect(lama.single.kode, 'BBCA');
    expect(lama.single.pesan.single.pertanyaan, 'satu');
  });

  test('keluar akun membuang simpanan', () async {
    await repo.buatChat('BBCA');
    await repo.daftar();
    await cache.tungguTulis();
    cache.hapusSemua();
    expect(repo.tersimpan(), isNull);
  });

  test('akun lain tidak membaca simpanan akun sebelumnya', () async {
    await repo.buatChat('BBCA');
    await repo.daftar();
    await cache.tungguTulis();
    akun = 'akun-2';
    expect(repo.tersimpan(), isNull);
    akun = null;
    expect(repo.tersimpan(), isNull);
  });

  test('keluar akun di tengah permintaan: tidak ada yang ditulis', () async {
    await repo.buatChat('BBCA');
    server.ditengah = () => cache.hapusSemua();
    await repo.daftar();
    await cache.tungguTulis();
    expect(repo.tersimpan(), isNull);
  });

  test('chat yang dihapus hilang juga dari simpanan', () async {
    final a = await repo.buatChat('BBCA');
    await repo.buatChat('BBRI');
    await repo.daftar();
    await cache.tungguTulis();
    await repo.hapusChat(a);
    await cache.tungguTulis();
    expect(repo.tersimpan()!.map((c) => c.kode), ['BBRI']);
  });

  group('pilihan repositori', () {
    ProviderContainer wadah(String mode) {
      final c = ProviderContainer(
        overrides: [
          appConfigProvider.overrideWithValue(
            AppConfig(
              supabaseUrl: '',
              supabasePublishableKey: '',
              modeMentah: mode,
            ),
          ),
          chatHpRepositoryProvider.overrideWith(chatHpUntukMode),
        ],
      );
      addTearDown(c.dispose);
      return c;
    }

    test('mode contoh: repositori contoh, tersedia', () async {
      final c = wadah('sample');
      expect(c.read(chatHpRepositoryProvider), isA<ChatHpRepositoryContoh>());
      expect(await c.read(chatHpTersediaProvider.future), isTrue);
    });

    test('live tanpa klien Supabase: tidak ada, tombol tersembunyi', () async {
      final c = wadah('live');
      expect(c.read(chatHpRepositoryProvider), isNull);
      expect(await c.read(chatHpTersediaProvider.future), isFalse);
    });
  });
}
