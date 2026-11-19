import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/data/repositories/repositori_auth.dart';
import 'package:zystock/features/shell/auth_provider.dart';
import 'package:zystock/features/shell/pengalihan.dart';
import 'package:zystock/features/shell/rute.dart';

void main() {
  const masuk = AuthMasuk(SesiPengguna(userId: 'u1'));
  const keluar = AuthKeluar();

  group('belum login -> /login', () {
    test('dari /', () => expect(tentukanPengalihan(keluar, '/'), rutLogin));
    test('dari /cek',
        () => expect(tentukanPengalihan(keluar, rutCek), rutLogin));
    test('dari /galeri',
        () => expect(tentukanPengalihan(keluar, rutGaleri), rutLogin));
    test('sudah di /login tidak dialihkan lagi',
        () => expect(tentukanPengalihan(keluar, rutLogin), isNull));
  });

  group('sudah login -> /', () {
    test('dari /login', () => expect(tentukanPengalihan(masuk, rutLogin), '/'));
    test('di /', () => expect(tentukanPengalihan(masuk, '/'), isNull));
    test('di /cek tetap',
        () => expect(tentukanPengalihan(masuk, rutCek), isNull));
  });
}
