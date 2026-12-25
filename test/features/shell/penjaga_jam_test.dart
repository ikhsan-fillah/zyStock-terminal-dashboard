// Aplikasi desktop dibiarkan terbuka semalaman: "hari ini" harus berganti dan
// data dibaca ulang, walaupun tidak ada kabar dari Realtime. Jam karangan.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/bersama/data_status.dart';
import 'package:zystock/bersama/pembaru_live.dart';
import 'package:zystock/core/config/app_config.dart';
import 'package:zystock/data/models/kondisi_jenuh_harian.dart';
import 'package:zystock/data/models/price_bar.dart';
import 'package:zystock/data/repositories/kondisi_jenuh_repository.dart';
import 'package:zystock/data/repositories/providers.dart';
import 'package:zystock/features/ihsg/data_pemindai.dart';
import 'package:zystock/features/utama/data_utama.dart';

import 'fake_harga.dart';

class _HargaDihitung extends HargaTiruan {
  int dibaca = 0;

  @override
  Future<List<PriceBar>> bar(String ticker, {int jumlah = 1300}) {
    dibaca++;
    return super.bar(ticker, jumlah: jumlah);
  }
}

class _KondisiDihitung implements KondisiJenuhRepository {
  int dibaca = 0;

  @override
  Future<List<KondisiJenuhHarian>> semua() async {
    dibaca++;
    return const [];
  }
}

/// Selasa 22 Des 2026 pada jam WIB tertentu (atau tanggal [tgl]).
DateTime _wib(int jam, [int menit = 0, int tgl = 22]) =>
    DateTime.utc(2026, 12, tgl, jam, menit).subtract(const Duration(hours: 7));

void main() {
  testWidgets('jam berganti saat harinya berganti, data dibaca ulang', (
    tester,
  ) async {
    var sekarang = _wib(19);
    final harga = _HargaDihitung();
    final kondisi = _KondisiDihitung();
    final wadah = ProviderContainer(
      overrides: [
        appConfigProvider.overrideWithValue(
          const AppConfig(
            supabaseUrl: '',
            supabasePublishableKey: '',
            modeMentah: 'sample',
          ),
        ),
        hargaRepositoryProvider.overrideWithValue(harga),
        kondisiJenuhRepositoryProvider.overrideWithValue(kondisi),
        sumberJamProvider.overrideWithValue(() => sekarang),
      ],
    );
    wadah.listen(penjagaJamProvider, (_, _) {});
    wadah.listen(barUtamaProvider('BBCA'), (_, _) {});
    wadah.listen(kondisiJenuhProvider, (_, _) {});
    await tester.pumpAndSettle();
    expect(wadah.read(waktuSekarangProvider), _wib(19));
    expect(harga.dibaca, 1);

    // Menit demi menit pada hari yang sama: tidak ada yang dibaca ulang.
    sekarang = _wib(19, 30);
    await tester.pump(selangPeriksaJam);
    await tester.pumpAndSettle();
    expect(wadah.read(waktuSekarangProvider), _wib(19));
    expect(harga.dibaca, 1);

    // Data hari ini seharusnya sudah masuk (21:00 WIB).
    sekarang = _wib(21, 5);
    await tester.pump(selangPeriksaJam);
    await tester.pumpAndSettle();
    expect(wadah.read(waktuSekarangProvider), _wib(21, 5));
    expect(harga.dibaca, 2);
    expect(kondisi.dibaca, 2);

    // Sesudah job kondisi jenuh (21.35): hanya kondisinya yang dibaca ulang.
    sekarang = _wib(21, 41);
    await tester.pump(selangPeriksaJam);
    await tester.pumpAndSettle();
    expect(kondisi.dibaca, 3);
    expect(harga.dibaca, 2);
    await tester.pump(selangPeriksaJam);
    await tester.pumpAndSettle();
    expect(kondisi.dibaca, 3);

    // Ganti tanggal (laptop menyala semalaman).
    sekarang = _wib(0, 5, 23);
    await tester.pump(selangPeriksaJam);
    await tester.pumpAndSettle();
    expect(wadah.read(waktuSekarangProvider), _wib(0, 5, 23));
    expect(harga.dibaca, 3);

    wadah.dispose();
  });
}
