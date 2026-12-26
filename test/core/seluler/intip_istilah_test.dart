import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/broker/kategori_broker.dart';
import 'package:zystock/core/seluler/intip.dart';
import 'package:zystock/core/pemindai/jenuh_bawah.dart';
import 'package:zystock/core/pemindai/teks_jenuh.dart';
import 'package:zystock/core/seluler/istilah.dart';

void main() {
  group('Intip: arah 7D', () {
    const campur = KategoriKelompok(
      d7: ArahKategori.akumulasi,
      m1: ArahKategori.distribusi,
      m3: ArahKategori.kosong,
    );

    test('saham tanpa data broker menjadi kosong, bukan tebakan', () {
      expect(arah7dIntip(null, cukup: true), ArahKategori.kosong);
      expect(arah7dIntip(null, cukup: false), ArahKategori.kosong);
    });

    test('hari 7D dan 1M belum lengkap ditulis kosong', () {
      expect(arah7dIntip(campur, cukup: false), ArahKategori.kosong);
    });

    test('data lengkap memakai arah 7D saja', () {
      expect(arah7dIntip(campur, cukup: true), ArahKategori.akumulasi);
      expect(
        arah7dIntip(
          const KategoriKelompok(
            d7: ArahKategori.distribusi,
            m1: ArahKategori.akumulasi,
            m3: ArahKategori.akumulasi,
          ),
          cukup: true,
        ),
        ArahKategori.distribusi,
      );
    });

    test('kata arah', () {
      expect(kataArahIntip(ArahKategori.akumulasi), 'Akum');
      expect(kataArahIntip(ArahKategori.distribusi), 'Dist');
      expect(kataArahIntip(ArahKategori.kosong), '-');
    });
  });

  group('Intip: Stoch RSI', () {
    test('angka ditulis desimal Indonesia, tanpa data "-"', () {
      expect(teksStochIntip(45.2), 'Stoch RSI 45,2');
      expect(teksStochIntip(null), 'Stoch RSI -');
    });

    test('zona: batas 20 dan 80 netral, di luar jenuh', () {
      expect(teksZonaStochIntip(null), '-');
      expect(teksZonaStochIntip(19.9), 'Jenuh jual');
      expect(teksZonaStochIntip(20), '◆ Netral');
      expect(teksZonaStochIntip(50), '◆ Netral');
      expect(teksZonaStochIntip(80), '◆ Netral');
      expect(teksZonaStochIntip(80.1), 'Jenuh beli');
    });

    test('nol sungguhan tetap zona, bukan "-"', () {
      expect(teksZonaStochIntip(0), 'Jenuh jual');
      expect(teksStochIntip(0), 'Stoch RSI 0,0');
    });
  });

  group('Penjelasan istilah', () {
    test('delapan istilah, semuanya berjudul dan berpenjelasan', () {
      expect(Istilah.values, hasLength(8));
      for (final i in Istilah.values) {
        expect(i.judul, isNotEmpty);
        expect(i.penjelasan, isNotEmpty);
      }
    });

    test('prob_up bukan peluang naik dan dibanding base_rate sekitar 0,27', () {
      final t = Istilah.probUp.penjelasan;
      expect(t, contains('menyentuh batas atas lebih dulu'));
      expect(t, contains('bukan peluang naik'));
      expect(t, contains('Bandingkan dengan base_rate sekitar 0,27.'));
    });

    test('hanya Stoch RSI yang punya tiga zona', () {
      expect(Istilah.stochRsi.zona, hasLength(3));
      for (final i in Istilah.values.where((i) => i != Istilah.stochRsi)) {
        expect(i.zona, isEmpty);
      }
    });

    test('Jenuh bawah: tiga kondisi, support, dan kalimat wajib', () {
      const i = Istilah.jenuhBawah;
      expect(i.kondisiJenuh.map((e) => e.kondisi), KondisiJenuh.values);
      expect(i.kondisiJenuh.first.arti, contains('sampai 5 hari bursa'));
      expect(i.kondisiJenuh[1].arti, contains('sampai 4 hari bursa'));
      expect(i.kotak?.isi, contains('20 hari sebelum Pantau'));
      expect(i.peringatan, kalimatKondisiJenuh);
      expect(i.catatan, contains('286 hari'));
      expect(i.catatan, contains('usulan'));
    });

    test('teks statis Saham B tidak memuat angka yang bisa berubah', () {
      expect(Istilah.sahamB.penjelasan, isNot(matches(RegExp(r'\d'))));
    });
  });

  test('jariIntip (IT2): ke sudut terjauh, juga bila titik di luar kartu', () {
    expect(jariIntip(0, 0, 30, 40), 50);
    expect(jariIntip(30, 40, 30, 40), 50);
    expect(jariIntip(0, 40, 30, 40), 50);
    expect(jariIntip(15, 20, 30, 40), 25);
    expect(jariIntip(30, -10, 30, 40), closeTo(58.31, 0.01));
  });
}
