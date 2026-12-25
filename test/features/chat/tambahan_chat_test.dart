// Data tambahan chat umum (CH8c) disusun dari repositori mode sample.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/config/app_config.dart';
import 'package:zystock/data/repositories/providers.dart';
import 'package:zystock/features/chat/tambahan_chat.dart';

import '../shell/fake_harga.dart';

Future<List<TambahanChat>> _susun(String tanya, {String kode = 'BBCA'}) {
  final wadah = ProviderContainer(
    overrides: [
      appConfigProvider.overrideWithValue(
        const AppConfig(
          supabaseUrl: '',
          supabasePublishableKey: '',
          modeMentah: 'sample',
        ),
      ),
      hargaRepositoryProvider.overrideWithValue(const HargaTiruan()),
    ],
  );
  addTearDown(wadah.dispose);
  return wadah.read(penyusunTambahanChatProvider)(tanya, kode);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'saham yang disebut: datanya lengkap dengan angka untuk dicek',
    () async {
      final hasil = await _susun('bandingkan sama mmix');
      expect([for (final t in hasil) t.nama], ['MMIX']);
      expect(hasil.single.teks, contains('# Data saham MMIX'));
      expect(hasil.single.angka['tutup'], isNotEmpty);
    },
  );

  test('pertanyaan watchlist: satu baris per saham watchlist', () async {
    final hasil = await _susun('saham apa di watchlist yang menarik?');
    expect([for (final t in hasil) t.nama], ['Watchlist']);
    expect(hasil.single.teks, contains('# Ringkasan watchlist ('));
    expect(hasil.single.teks, contains('\nBBCA | '));
  });

  test('pertanyaan valuasi: fundamental saham yang dibuka', () async {
    final hasil = await _susun('PER-nya berapa?');
    expect([for (final t in hasil) t.nama], ['Fundamental BBCA']);
    expect(hasil.single.teks, contains('# Fundamental BBCA'));
  });

  test('di chat IHSG tidak ada fundamental indeks', () async {
    expect(await _susun('PER berapa?', kode: '^JKSE'), isEmpty);
  });

  test('pertanyaan biasa tidak menambah apa pun', () async {
    expect(await _susun('support satunya di mana?'), isEmpty);
  });
}
