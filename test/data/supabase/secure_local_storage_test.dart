import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/data/supabase/secure_local_storage.dart';
import 'package:zystock/data/supabase/supabase_client_provider.dart';

void main() {
  setUp(() => FlutterSecureStorage.setMockInitialValues({}));

  test('kunciSesiDariUrl mengikuti pola bawaan paket', () {
    expect(kunciSesiDariUrl('https://abcdef.supabase.co'),
        'sb-abcdef-auth-token');
  });

  group('SecureLocalStorage', () {
    const kunci = 'sb-uji-auth-token';

    test('belum ada sesi: hasAccessToken false, accessToken null', () async {
      const s = SecureLocalStorage(kunciSesi: kunci);
      expect(await s.hasAccessToken(), isFalse);
      expect(await s.accessToken(), isNull);
    });

    test('persist lalu baca kembali, lalu hapus', () async {
      const s = SecureLocalStorage(kunciSesi: kunci);
      await s.persistSession('{"sesi":"nilai-uji"}');
      expect(await s.hasAccessToken(), isTrue);
      expect(await s.accessToken(), '{"sesi":"nilai-uji"}');

      await s.removePersistedSession();
      expect(await s.hasAccessToken(), isFalse);
      expect(await s.accessToken(), isNull);
    });

    test('sesi dipulihkan oleh instans baru (simulasi buka ulang aplikasi)',
        () async {
      await const SecureLocalStorage(kunciSesi: kunci).persistSession('abc');
      expect(await const SecureLocalStorage(kunciSesi: kunci).accessToken(),
          'abc');
    });
  });

  test('SecureGotrueAsyncStorage: set, get, remove', () async {
    const s = SecureGotrueAsyncStorage();
    await s.setItem(key: 'k', value: 'v');
    expect(await s.getItem(key: 'k'), 'v');
    await s.removeItem(key: 'k');
    expect(await s.getItem(key: 'k'), isNull);
  });
}
