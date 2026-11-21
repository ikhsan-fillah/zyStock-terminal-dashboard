import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/config/app_config.dart';

void main() {
  group('ModeData.urai', () {
    test('kosong berarti live', () => expect(ModeData.urai(''), ModeData.live));
    test('sample', () => expect(ModeData.urai(' Sample '), ModeData.sample));
    test('tak dikenal menghasilkan null',
        () => expect(ModeData.urai('demo'), isNull));
  });

  group('AppConfig.masalah', () {
    test('live tanpa nilai melaporkan dua nama variabel', () {
      const c = AppConfig(
          supabaseUrl: '', supabasePublishableKey: '', modeMentah: 'live');
      expect(c.masalah, ['SUPABASE_URL', 'SUPABASE_PUBLISHABLE_KEY']);
      expect(c.siap, isFalse);
    });

    test('sample tidak butuh kunci', () {
      const c = AppConfig(
          supabaseUrl: '', supabasePublishableKey: '', modeMentah: 'sample');
      expect(c.siap, isTrue);
    });

    test('mode tak dikenal dilaporkan', () {
      const c = AppConfig(
          supabaseUrl: 'u', supabasePublishableKey: 'k', modeMentah: 'demo');
      expect(c.siap, isFalse);
    });

    test('toString dan masalah tidak membocorkan nilai kunci', () {
      const rahasia = 'sb_publishable_RAHASIA_UJI';
      const c = AppConfig(
          supabaseUrl: 'https://rahasia-uji.invalid',
          supabasePublishableKey: rahasia,
          modeMentah: 'live');
      expect(c.toString(), isNot(contains(rahasia)));
      expect(c.toString(), isNot(contains('rahasia-uji')));
      expect(c.masalah, isEmpty);
    });
  });
}
