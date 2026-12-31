import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/seluler/susunan_ihsg.dart';

void main() {
  group('SusunanIhsg', () {
    test('bawaan: semua tampil, urutan deklarasi, IHSG paling atas', () {
      const s = SusunanIhsg.bawaan;
      expect(s.urut, KartuTabIhsg.values);
      expect(s.urut.first, KartuTabIhsg.ihsg);
      expect(s.sembunyi, isEmpty);
      expect(s.jumlahTampil, s.jumlah);
      expect(s.sudahBawaan, isTrue);
    });

    test('pindah mengubah urutan dan tidak mengubah pilihan tampil', () {
      final s = SusunanIhsg.bawaan
          .atur(KartuTabIhsg.ml, tampil: false)
          .pindah(3, 2);
      // MI4: petak Bergerak dan BUY SELL kini di urutan kedua.
      expect(s.urut[1], KartuTabIhsg.petakSinyal);
      expect(s.urut[3], KartuTabIhsg.watchlist);
      expect(s.urut[2], KartuTabIhsg.petaPanas);
      expect(s.tampilkah(KartuTabIhsg.ml), isFalse);
      expect(s.sudahBawaan, isFalse);
    });

    test('kartu IHSG tidak bisa dipindah', () {
      const s = SusunanIhsg.bawaan;
      expect(identical(s.pindah(0, 3), s), isTrue);
      expect(s.pindah(0, 3).urut.first, KartuTabIhsg.ihsg);
    });

    test('tidak ada kartu yang bisa melewati IHSG ke atas', () {
      final s = SusunanIhsg.bawaan.pindah(5, 0);
      expect(s.urut.first, KartuTabIhsg.ihsg);
      expect(s.urut[1], KartuTabIhsg.teknikal);
    });

    test('indeks di luar rentang diabaikan atau dijepit', () {
      const s = SusunanIhsg.bawaan;
      expect(identical(s.pindah(-1, 2), s), isTrue);
      expect(identical(s.pindah(99, 2), s), isTrue);
      final akhir = s.pindah(2, 99); // MI4: daftar saham di indeks 2
      expect(akhir.urut.last, KartuTabIhsg.watchlist);
    });

    test('kartu IHSG tidak bisa disembunyikan', () {
      const s = SusunanIhsg.bawaan;
      final h = s.atur(KartuTabIhsg.ihsg, tampil: false);
      expect(identical(h, s), isTrue);
      expect(h.tampilkah(KartuTabIhsg.ihsg), isTrue);
      expect(h.tampil.first, KartuTabIhsg.ihsg);
    });

    test('sembunyikan lalu tampilkan lagi; hitungan ikut', () {
      final s = SusunanIhsg.bawaan
          .atur(KartuTabIhsg.berita, tampil: false)
          .atur(KartuTabIhsg.ml, tampil: false);
      expect(s.jumlahTampil, s.jumlah - 2);
      expect(s.tampil, isNot(contains(KartuTabIhsg.berita)));
      final lagi = s.atur(KartuTabIhsg.ml, tampil: true);
      expect(lagi.jumlahTampil, s.jumlah - 1);
      expect(lagi.tampil, contains(KartuTabIhsg.ml));
    });

    test('kembalikan menghapus urutan dan pilihan', () {
      final s = SusunanIhsg.bawaan
          .pindah(5, 1)
          .atur(KartuTabIhsg.saring, tampil: false)
          .kembalikan();
      expect(s.sudahBawaan, isTrue);
      expect(s.urut, KartuTabIhsg.values);
    });

    test('simpan dan baca kembali memberi susunan yang sama', () {
      final s = SusunanIhsg.bawaan
          .pindah(6, 1)
          .atur(KartuTabIhsg.pasarGlobal, tampil: false);
      final b = SusunanIhsg.dariJson(s.keJson());
      expect(b.urut, s.urut);
      expect(b.sembunyi, s.sembunyi);
    });

    test('kartu baru yang belum ada di simpanan muncul di posisi bawaan', () {
      // Simpanan lama tanpa "teknikal" dan "ml".
      final lama = jsonEncode({
        'urut': [
          'ihsg',
          'berita',
          'watchlist',
          'peta_panas',
          'saring',
          'status_data',
          'swing',
          'pasar_global',
        ],
        'sembunyi': <String>[],
      });
      final s = SusunanIhsg.dariJson(lama);
      expect(s.urut.length, KartuTabIhsg.values.length);
      // "teknikal" menyusul kartu bawaan sebelumnya, "saring".
      expect(
        s.urut.indexOf(KartuTabIhsg.teknikal),
        s.urut.indexOf(KartuTabIhsg.saring) + 1,
      );
      // "ml" menyusul "swing".
      expect(
        s.urut.indexOf(KartuTabIhsg.ml),
        s.urut.indexOf(KartuTabIhsg.swing) + 1,
      );
      // Urutan pilihan pengguna tetap.
      // MI4: kartu baru menyusul IHSG, lalu pilihan pengguna.
      expect(s.urut[1], KartuTabIhsg.petakSinyal);
      expect(s.urut[2], KartuTabIhsg.berita);
      expect(s.tampilkah(KartuTabIhsg.teknikal), isTrue);
    });

    test('kartu yang sudah dihapus dari kode diabaikan', () {
      final s = SusunanIhsg.dariJson(
        jsonEncode({
          'urut': ['ihsg', 'kartu_lama', 'berita'],
          'sembunyi': ['kartu_lama', 'ml'],
        }),
      );
      expect(s.urut.length, KartuTabIhsg.values.length);
      expect(s.urut.toSet(), KartuTabIhsg.values.toSet());
      expect(s.sembunyi, {KartuTabIhsg.ml});
    });

    test('simpanan yang menaruh IHSG di bawah atau menyembunyikannya', () {
      final s = SusunanIhsg.dariJson(
        jsonEncode({
          'urut': ['berita', 'ihsg', 'ml'],
          'sembunyi': ['ihsg'],
        }),
      );
      expect(s.urut.first, KartuTabIhsg.ihsg);
      expect(s.tampilkah(KartuTabIhsg.ihsg), isTrue);
    });

    test('duplikat dibuang', () {
      final s = SusunanIhsg.dariJson(
        jsonEncode({
          'urut': ['ihsg', 'ml', 'ml', 'berita'],
          'sembunyi': <String>[],
        }),
      );
      expect(s.urut.where((k) => k == KartuTabIhsg.ml).length, 1);
    });

    test(
      'isi rusak atau bentuk tak dikenal memberi bawaan, tanpa melempar',
      () {
        for (final teks in [
          null,
          '',
          'bukan json',
          '[]',
          '42',
          '{"urut": 5, "sembunyi": "x"}',
        ]) {
          expect(
            SusunanIhsg.dariJson(teks).sudahBawaan,
            isTrue,
            reason: '$teks',
          );
        }
      },
    );

    test('kunci tiap kartu unik dan tidak kosong', () {
      final kunci = KartuTabIhsg.values.map((k) => k.kunci).toList();
      expect(kunci.toSet().length, kunci.length);
      expect(kunci.every((k) => k.isNotEmpty), isTrue);
      expect(KartuTabIhsg.values.where((k) => k.terkunci), [KartuTabIhsg.ihsg]);
    });
  });

  test('susunan lama mendapat Rekap dan Kalender sesudah Teknikal (RK1)', () {
    final s = SusunanIhsg.dariJson(
      '{"urut":["ihsg","berita","teknikal","watchlist"],"sembunyi":["ml"]}',
    );
    final kunci = [for (final k in s.urut) k.kunci];
    final t = kunci.indexOf('teknikal');
    expect(kunci.sublist(t + 1, t + 3), ['rekap_ihsg', 'kalender_bursa']);
    // Urutan pilihan pengguna tidak berubah.
    expect(kunci.indexOf('berita'), lessThan(t));
    expect(t, lessThan(kunci.indexOf('watchlist')));
    expect(kunci, hasLength(13));
  });
}
