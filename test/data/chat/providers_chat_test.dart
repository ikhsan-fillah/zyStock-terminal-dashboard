import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/config/app_config.dart';
import 'package:zystock/data/chat/penjalan_chat_contoh.dart';
import 'package:zystock/data/chat/penjalan_chat_live.dart';
import 'package:zystock/data/chat/providers_chat.dart';
import 'package:zystock/data/chat/riwayat_chat_berkas.dart';
import 'package:zystock/data/chat/riwayat_chat_memori.dart';
import 'package:zystock/data/repositories/providers.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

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
      ],
    );
    addTearDown(c.dispose);
    return c;
  }

  test('mode sample: tiruan dan memori, tanpa claude dan tanpa disk', () {
    final c = wadah('sample');
    expect(c.read(penjalanChatProvider), isA<PenjalanChatContoh>());
    expect(c.read(riwayatChatProvider), isA<RiwayatChatMemori>());
  });

  test('mode live: penjalan live dan riwayat berkas', () {
    final c = wadah('live');
    expect(c.read(penjalanChatProvider), isA<PenjalanChatLive>());
    expect(c.read(riwayatChatProvider), isA<RiwayatChatBerkas>());
  });

  test('prompt sistem terdaftar sebagai aset dan sama dengan paket', () async {
    final teks = await wadah('sample').read(teksSistemChatProvider.future);
    final paket = File('docs/2026-12-23/chat-desktop/aset/sistem_chat.v2.txt')
        .readAsStringSync();
    String rata(String s) => s.replaceAll('\r\n', '\n').trim();
    expect(rata(teks), rata(paket));
  });

  test('teks sistem HP = sistem chat ditambah tambahan HP (CP10)', () async {
    final c = wadah('sample');
    final hp = await c.read(teksSistemChatHpProvider.future);
    final dasar = await c.read(teksSistemChatProvider.future);
    final tambahan = File(
      'docs/2026-12-25/hp-gerak-chat/aset/tambahan_hp.v1.txt',
    ).readAsStringSync();
    String rata(String s) => s.replaceAll('\r\n', '\n').trim();
    expect(rata(hp), '${rata(dasar)}\n\n${rata(tambahan)}');
  });
}
