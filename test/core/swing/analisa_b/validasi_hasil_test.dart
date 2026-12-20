import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/swing/analisa_b/konstanta_analisa_b.dart';
import 'package:zystock/core/swing/analisa_b/validasi_hasil.dart';

import 'berkas_contoh.dart';

/// Rencana sah dengan tutup acuan 5.800 (BBCA). Tiap tes rusak mengubah satu
/// kolom saja.
Map<String, dynamic> _sah() => {
  'arah': 'sideways',
  'bias': 'menunggu_konfirmasi',
  'zona_bawah': 5650,
  'zona_atas': 5750,
  'sl': 5500,
  'tp1': 6000,
  'tp2': 6175,
  'keyakinan': 3,
  'argumen': [
    {'sumber': 'teknikal', 'teks': 'MA20 5.880,00; MA50 5.584,10.'},
    {'sumber': 'ml', 'teks': 'prob_up dekat base_rate.'},
  ],
  'syarat_batal': 'Tutup harian di bawah 5.500.',
  'level_batal': 5500,
};

const double _tutup = 5800;

HasilValidasiB _cek(
  Map<String, dynamic> s, {
  double tutup = _tutup,
  double? ma20,
  double? ma20Lalu,
  double? ambang,
}) => validasiHasilB(
  s,
  tutupAcuan: tutup,
  ma20: ma20,
  ma20LimaBarSebelumnya: ma20Lalu,
  ambangSidewaysMa20: ambang,
);

Set<KodeAlasanValidasi> _gagal(HasilValidasiB h) {
  expect(h, isA<ValidasiGagal>(), reason: 'seharusnya gagal');
  return (h as ValidasiGagal).kode;
}

Map<String, dynamic> _ubah(void Function(Map<String, dynamic>) f) {
  final m = _sah();
  f(m);
  return m;
}

void main() {
  // PUTUSAN Ikhsan 16 Des 2026: level_batal boleh sama dengan zona_bawah.
  // Tiga dari enam hasil uji nyata (CBRE 252/252 dua kali, COCO sonnet 67/67)
  // memakai nilai yang sama, jadi keenamnya harus lolos.
  group('enam hasil uji nyata (harga tutup dari contoh/prompt_*.txt)', () {
    for (final h in daftarHasilUji) {
      test('${h.berkas}: lolos', () {
        final so = hasilUji(h.berkas)['structured_output'];
        final acuan = acuanDariPrompt(h.kode);
        // Dengan cek arah MA20 aktif, seperti di app (PUTUSAN 16 Des 2026).
        final hasil = validasiHasilB(
          so,
          tutupAcuan: acuan.tutup,
          ma20: acuan.ma20,
          ma20LimaBarSebelumnya: acuan.ma20Lalu,
          ambangSidewaysMa20: ambangSidewaysMa20AnalisaB,
        );
        expect(hasil is ValidasiGagal ? hasil.alasan.join('\n') : '', isEmpty);
        expect(hasil, isA<ValidasiLolos>());
        final r = (hasil as ValidasiLolos).rencana;
        expect(r.keyakinan, inInclusiveRange(1, 5));
        expect(r.argumen.length, inInclusiveRange(2, 5));
      });
    }

    test('semua butir G14 lain lolos pada keenamnya (level_batal null)', () {
      for (final h in daftarHasilUji) {
        final so = Map<String, dynamic>.of(
          hasilUji(h.berkas)['structured_output'] as Map<String, dynamic>,
        )..['level_batal'] = null;
        final hasil = validasiHasilB(
          so,
          tutupAcuan: acuanDariPrompt(h.kode).tutup,
        );
        expect(hasil, isA<ValidasiLolos>(), reason: h.berkas);
      }
    });

    test('rencana bertipe memuat angka dari JSON', () {
      final so = hasilUji('BBCA_sonnet_uji4')['structured_output'] as Map;
      final r = (validasiHasilB(so, tutupAcuan: 5800) as ValidasiLolos).rencana;
      expect(r.zonaBawah, so['zona_bawah']);
      expect(r.zonaAtas, so['zona_atas']);
      expect(r.sl, so['sl']);
      expect(r.tp1, so['tp1']);
      expect(r.tp2, so['tp2']);
      expect(r.arah, so['arah']);
      expect(r.levelBatal, so['level_batal']);
    });
  });

  group('kasus sah dan kasus rusak', () {
    test('dasar sah lolos', () {
      expect(_cek(_sah()), isA<ValidasiLolos>());
    });

    test('level_batal null boleh', () {
      expect(_cek(_ubah((m) => m['level_batal'] = null)), isA<ValidasiLolos>());
    });

    test('meleset kurang dari satu fraksi: dibulatkan ke terdekat dan dicatat',
        () {
      // sl 5.510 (tick 25) -> 5.500; tp1 6.002 -> 6.000; pecahan 6.000,5 -> 6.000.
      final h = _cek(_ubah((m) => m['sl'] = 5510));
      expect(h, isA<ValidasiLolos>());
      final lolos = h as ValidasiLolos;
      expect(lolos.rencana.sl, 5500);
      expect(lolos.pembulatan.map((p) => (p.nama, p.asli, p.hasil)), [
        ('sl', 5510.0, 5500),
      ]);

      final tp1 = _cek(_ubah((m) => m['tp1'] = 6002)) as ValidasiLolos;
      expect(tp1.rencana.tp1, 6000);
      expect(tp1.pembulatan.single.tick, 25);

      final pecahan = _cek(_ubah((m) => m['tp1'] = 6000.5)) as ValidasiLolos;
      expect(pecahan.rencana.tp1, 6000);
    });

    test('masukan tidak diubah: pembulatan memakai salinan', () {
      final m = _ubah((m) => m['sl'] = 5510);
      validasiHasilB(m, tutupAcuan: _tutup);
      expect(m['sl'], 5510);
    });

    test('tick per harga masing-masing (saham harga rendah)', () {
      // Tutup 258: tick 2 untuk 200-<500; 1 untuk <200.
      final s = {
        ..._sah(),
        'zona_bawah': 250,
        'zona_atas': 262,
        'sl': 240,
        'tp1': 280,
        'tp2': 300,
        'level_batal': 240,
      };
      expect(_cek(s, tutup: 258), isA<ValidasiLolos>());
      // 251 (tick 2) dibulatkan ke 252, bukan ditolak.
      final bulat = _cek({...s, 'zona_bawah': 251}, tutup: 258);
      expect(bulat, isA<ValidasiLolos>());
      expect((bulat as ValidasiLolos).rencana.zonaBawah, 252);
    });

    test('nilai di bawah Rp1 tidak dibulatkan dan tetap ditolak', () {
      expect(
        _gagal(_cek(_ubah((m) => m['tp1'] = 0.5))),
        contains(KodeAlasanValidasi.levelBukanTick),
      );
    });

    test('urutan tetap diperiksa setelah pembulatan', () {
      // tp2 349 (tick 2) -> 350; tp1 350 tidak lagi di bawah tp2 350.
      final s = {
        ..._sah(),
        'zona_bawah': 290,
        'zona_atas': 296,
        'sl': 270,
        'tp1': 350,
        'tp2': 349,
        'level_batal': 270,
      };
      final h = _cek(s, tutup: 300);
      expect(_gagal(h), contains(KodeAlasanValidasi.urutanLevel));
    });

    test('CUAN-like: tp2 349 (fraksi 2) dibulatkan ke 350 dan lolos', () {
      final s = {
        ..._sah(),
        'zona_bawah': 290,
        'zona_atas': 296,
        'sl': 270,
        'tp1': 320,
        'tp2': 349,
        'level_batal': 270,
      };
      final h = _cek(s, tutup: 300);
      expect(h, isA<ValidasiLolos>());
      final lolos = h as ValidasiLolos;
      expect(lolos.rencana.tp2, 350);
      expect(teksPembulatanFraksi(lolos.pembulatan), [
        'tp2 349,00 dibulatkan ke 350 (fraksi 2).',
      ]);
    });

    test('urutan terbalik', () {
      expect(
        _gagal(_cek(_ubah((m) => m['sl'] = 5700))),
        contains(KodeAlasanValidasi.urutanLevel),
      );
      expect(
        _gagal(
          _cek(
            _ubah((m) {
              m['zona_bawah'] = 5750;
              m['zona_atas'] = 5650;
            }),
          ),
        ),
        contains(KodeAlasanValidasi.urutanLevel),
      );
      expect(
        _gagal(_cek(_ubah((m) => m['tp1'] = 5750))),
        contains(KodeAlasanValidasi.urutanLevel),
      );
      expect(
        _gagal(_cek(_ubah((m) => m['tp2'] = 6000))),
        contains(KodeAlasanValidasi.urutanLevel),
      );
      // sl == zona_bawah tidak boleh (harus <).
      expect(
        _gagal(_cek(_ubah((m) => m['sl'] = 5650))),
        contains(KodeAlasanValidasi.urutanLevel),
      );
    });

    test('zona_bawah == zona_atas diperbolehkan', () {
      expect(
        _cek(
          _ubah((m) {
            m['zona_atas'] = 5650;
          }),
        ),
        isA<ValidasiLolos>(),
      );
    });

    test('level bukan angka, nol, atau negatif', () {
      expect(
        _gagal(_cek(_ubah((m) => m['sl'] = '5500'))),
        contains(KodeAlasanValidasi.levelBukanAngka),
      );
      expect(
        _gagal(_cek(_ubah((m) => m.remove('tp2')))),
        contains(KodeAlasanValidasi.levelBukanAngka),
      );
      expect(
        _gagal(_cek(_ubah((m) => m['sl'] = 0))),
        contains(KodeAlasanValidasi.levelTakPositif),
      );
      expect(
        _gagal(_cek(_ubah((m) => m['sl'] = -25))),
        contains(KodeAlasanValidasi.levelTakPositif),
      );
    });

    test('keyakinan 0, 6, pecahan, teks, null', () {
      for (final v in <Object?>[0, 6, 2.5, '3', null, -1]) {
        expect(
          _gagal(_cek(_ubah((m) => m['keyakinan'] = v))),
          contains(KodeAlasanValidasi.keyakinanTakSah),
          reason: '$v',
        );
      }
      for (final v in <Object?>[1, 5, 4.0]) {
        expect(
          _cek(_ubah((m) => m['keyakinan'] = v)),
          isA<ValidasiLolos>(),
          reason: '$v',
        );
      }
    });

    test('argumen 1 butir, 6 butir, bukan daftar', () {
      expect(
        _gagal(
          _cek(
            _ubah(
              (m) => m['argumen'] = [
                {'sumber': 'teknikal', 'teks': 'MA20 5.880,00.'},
              ],
            ),
          ),
        ),
        contains(KodeAlasanValidasi.argumenJumlah),
      );
      expect(
        _gagal(
          _cek(
            _ubah(
              (m) => m['argumen'] = [
                for (var i = 0; i < 6; i++)
                  {'sumber': 'teknikal', 'teks': 'x$i'},
              ],
            ),
          ),
        ),
        contains(KodeAlasanValidasi.argumenJumlah),
      );
      expect(
        _gagal(_cek(_ubah((m) => m['argumen'] = 'teknikal'))),
        contains(KodeAlasanValidasi.argumenJumlah),
      );
    });

    test('argumen tanpa teknikal', () {
      expect(
        _gagal(
          _cek(
            _ubah(
              (m) => m['argumen'] = [
                {'sumber': 'ml', 'teks': 'a'},
                {'sumber': 'broker', 'teks': 'b'},
              ],
            ),
          ),
        ),
        contains(KodeAlasanValidasi.argumenTanpaTeknikal),
      );
    });

    test('argumen: sumber tak sah, teks kosong, butir bukan objek', () {
      expect(
        _gagal(
          _cek(
            _ubah(
              (m) => m['argumen'] = [
                {'sumber': 'teknikal', 'teks': 'a'},
                {'sumber': 'berita', 'teks': 'b'},
              ],
            ),
          ),
        ),
        contains(KodeAlasanValidasi.argumenButirTakSah),
      );
      expect(
        _gagal(
          _cek(
            _ubah(
              (m) => m['argumen'] = [
                {'sumber': 'teknikal', 'teks': 'a'},
                {'sumber': 'ml', 'teks': '   '},
              ],
            ),
          ),
        ),
        contains(KodeAlasanValidasi.argumenButirTakSah),
      );
      expect(
        _gagal(
          _cek(
            _ubah(
              (m) => m['argumen'] = [
                {'sumber': 'teknikal', 'teks': 'a'},
                'ml',
              ],
            ),
          ),
        ),
        contains(KodeAlasanValidasi.argumenButirTakSah),
      );
    });

    test('level_batal > zona_bawah ditolak, <= zona_bawah boleh', () {
      expect(_cek(_ubah((m) => m['level_batal'] = 5650)), isA<ValidasiLolos>());
      expect(
        _gagal(_cek(_ubah((m) => m['level_batal'] = 5700))),
        contains(KodeAlasanValidasi.levelBatalTakDiBawahZona),
      );
      expect(_cek(_ubah((m) => m['level_batal'] = 5625)), isA<ValidasiLolos>());
    });

    test('level_batal tidak positif atau bukan tick', () {
      expect(
        _gagal(_cek(_ubah((m) => m['level_batal'] = 0))),
        contains(KodeAlasanValidasi.levelBatalTakSah),
      );
      expect(
        _gagal(_cek(_ubah((m) => m['level_batal'] = -5))),
        contains(KodeAlasanValidasi.levelBatalTakSah),
      );
      expect(
        _gagal(_cek(_ubah((m) => m['level_batal'] = 0.5))),
        contains(KodeAlasanValidasi.levelBatalBukanTick),
      );
      // 5.512 dibulatkan ke 5.500 (tick 25), bukan ditolak.
      final bulat = _cek(_ubah((m) => m['level_batal'] = 5512));
      expect((bulat as ValidasiLolos).rencana.levelBatal, 5500);
      expect(
        _gagal(_cek(_ubah((m) => m.remove('level_batal')))),
        contains(KodeAlasanValidasi.bentukSalah),
      );
    });

    test('bias naik hanya bila arah naik', () {
      expect(
        _gagal(
          _cek(
            _ubah((m) {
              m['arah'] = 'turun';
              m['bias'] = 'naik';
            }),
          ),
        ),
        contains(KodeAlasanValidasi.biasNaikTanpaArahNaik),
      );
      expect(
        _gagal(_cek(_ubah((m) => m['bias'] = 'naik'))),
        contains(KodeAlasanValidasi.biasNaikTanpaArahNaik),
      );
      expect(
        _cek(
          _ubah((m) {
            m['arah'] = 'naik';
            m['bias'] = 'naik';
          }),
        ),
        isA<ValidasiLolos>(),
      );
    });

    test('arah dan bias di luar CHECK database', () {
      expect(
        _gagal(_cek(_ubah((m) => m['arah'] = 'up'))),
        contains(KodeAlasanValidasi.arahTakSah),
      );
      expect(
        _gagal(_cek(_ubah((m) => m['bias'] = 'turun'))),
        contains(KodeAlasanValidasi.biasTakSah),
      );
    });

    test('zona 20% dari harga tutup ditolak (atas dan bawah)', () {
      final atas = _ubah((m) {
        m['sl'] = 6900;
        m['zona_bawah'] = 6950;
        m['zona_atas'] = 7000;
        m['tp1'] = 7200;
        m['tp2'] = 7500;
        m['level_batal'] = 6900;
      });
      expect(
        _gagal(_cek(atas)),
        contains(KodeAlasanValidasi.zonaJauhDariTutup),
      );
      final bawah = _ubah((m) {
        m['sl'] = 4500;
        m['zona_bawah'] = 4600;
        m['zona_atas'] = 4650;
        m['tp1'] = 5000;
        m['tp2'] = 5500;
        m['level_batal'] = 4500;
      });
      expect(
        _gagal(_cek(bawah)),
        contains(KodeAlasanValidasi.zonaJauhDariTutup),
      );
    });

    test('zona tepat di batas +-15% masih boleh', () {
      // 5.800 * 0,85 = 4.930; * 1,15 = 6.670.
      final s = _ubah((m) {
        m['sl'] = 4900;
        m['zona_bawah'] = 4930 + 20; // 4.950 (kelipatan 10 di bawah 5.000)
        m['zona_atas'] = 6650;
        m['tp1'] = 6700;
        m['tp2'] = 6800;
        m['level_batal'] = 4900;
      });
      expect(_cek(s), isA<ValidasiLolos>());
    });

    test('tutup acuan tidak valid: tidak bisa diperiksa, ditolak', () {
      expect(
        _gagal(_cek(_sah(), tutup: 0)),
        contains(KodeAlasanValidasi.tutupAcuanTakValid),
      );
      expect(
        _gagal(_cek(_sah(), tutup: double.nan)),
        contains(KodeAlasanValidasi.tutupAcuanTakValid),
      );
    });

    test('syarat_batal harus teks', () {
      expect(
        _gagal(_cek(_ubah((m) => m['syarat_batal'] = null))),
        contains(KodeAlasanValidasi.syaratBatalTakSah),
      );
    });

    test('bukan objek JSON: hasil bertipe, bukan exception', () {
      for (final v in <Object?>[null, 'x', 5, <Object?>[]]) {
        expect(_gagal(validasiHasilB(v, tutupAcuan: _tutup)), {
          KodeAlasanValidasi.bentukSalah,
        }, reason: '$v');
      }
    });

    test('banyak kesalahan sekaligus: semua alasan dikumpulkan', () {
      final h = _cek({
        'arah': 'turun',
        'bias': 'naik',
        'zona_bawah': 0.5, // di bawah Rp1: tidak dibulatkan, tetap bukan tick
        'zona_atas': 5650,
        'sl': 5700,
        'tp1': 6000,
        'tp2': 6175,
        'keyakinan': 0,
        'argumen': [
          {'sumber': 'ml', 'teks': 'a'},
        ],
        'syarat_batal': 'x',
        'level_batal': 5700,
      });
      final kode = _gagal(h);
      expect(
        kode,
        containsAll([
          KodeAlasanValidasi.biasNaikTanpaArahNaik,
          KodeAlasanValidasi.levelBukanTick,
          KodeAlasanValidasi.urutanLevel,
          KodeAlasanValidasi.keyakinanTakSah,
          KodeAlasanValidasi.argumenJumlah,
          KodeAlasanValidasi.argumenTanpaTeknikal,
          KodeAlasanValidasi.levelBatalTakDiBawahZona,
        ]),
      );
      expect((h as ValidasiGagal).alasan, isNotEmpty);
    });
  });

  group('arah dengan aturan MA20 (USULAN, aktif bila ambang diberikan)', () {
    test('ambang null = NONAKTIF: arah naik di bawah MA20 tidak ditolak', () {
      final s = _ubah((m) => m['arah'] = 'naik');
      expect(_cek(s, ma20: 5880, ma20Lalu: 5757.5), isA<ValidasiLolos>());
    });

    test(
      'ambang ada tetapi MA20 tidak ada: tidak bisa diperiksa, dilewati',
      () {
        final s = _ubah((m) => m['arah'] = 'naik');
        expect(_cek(s, ambang: 0), isA<ValidasiLolos>());
      },
    );

    test(
      'ambang 0: tutup di bawah MA20 naik -> sideways; arah naik ditolak',
      () {
        final s = _ubah((m) => m['arah'] = 'naik');
        expect(
          _gagal(_cek(s, ma20: 5880, ma20Lalu: 5757.5, ambang: 0)),
          contains(KodeAlasanValidasi.arahTakCocokMa20),
        );
        expect(
          _cek(_sah(), ma20: 5880, ma20Lalu: 5757.5, ambang: 0),
          isA<ValidasiLolos>(),
        );
      },
    );

    test('pesan galat memuat arah dan angka MA20 format Indonesia', () {
      final h = _cek(
        _ubah((m) => m['arah'] = 'naik'),
        ma20: 5880,
        ma20Lalu: 5757.5,
        ambang: ambangSidewaysMa20AnalisaB,
      );
      expect(
        (h as ValidasiGagal).alasan.map((a) => a.teks),
        contains(
          'Arah dari Claude: naik; menurut aturan MA20: sideways '
          '(tutup 5.800, MA20 5.880,00, 5 bar sebelumnya 5.757,50).',
        ),
      );
    });

    test('MA20 sama dengan 5 bar sebelumnya berarti sideways', () {
      HasilValidasiB cek(String arah) => _cek(
        _ubah((m) => m['arah'] = arah),
        ma20: 5700,
        ma20Lalu: 5700,
        ambang: ambangSidewaysMa20AnalisaB,
      );
      expect(cek('sideways'), isA<ValidasiLolos>());
      for (final arah in ['naik', 'turun']) {
        expect(
          _gagal(cek(arah)),
          contains(KodeAlasanValidasi.arahTakCocokMa20),
          reason: arah,
        );
      }
    });

    test('selisih mentah di bawah 0,005 yang hilang setelah dibulatkan '
        'berarti sideways', () {
      // Mentah: MA20 naik 0,002. Di prompt keduanya tampil 5.700,00.
      HasilValidasiB cek(String arah) => _cek(
        _ubah((m) => m['arah'] = arah),
        ma20: 5700.003,
        ma20Lalu: 5700.001,
        ambang: ambangSidewaysMa20AnalisaB,
      );
      expect(cek('sideways'), isA<ValidasiLolos>());
      expect(
        _gagal(cek('naik')),
        contains(KodeAlasanValidasi.arahTakCocokMa20),
      );
    });

    test('arahMenurutMa20: naik, turun, sideways, dan ambang', () {
      String? f(double t, double m, double l, double a) => arahMenurutMa20(
        tutup: t,
        ma20: m,
        ma20LimaBarSebelumnya: l,
        ambang: a,
      );
      expect(f(6000, 5880, 5757.5, 0), 'naik');
      expect(f(70, 74.3, 76.15, 0), 'turun');
      expect(f(5800, 5880, 5757.5, 0), 'sideways');
      // Kemiringan 2,13%: ambang 3% membuatnya sideways.
      expect(f(6000, 5880, 5757.5, 0.03), 'sideways');
      expect(f(70, 74.3, 76.15, 0.03), 'sideways');
      // Kemiringan 4,9% di bawah ambang 5%: sideways.
      expect(f(110, 104.9, 100, 0.05), 'sideways');
      expect(f(110, 105.1, 100, 0.05), 'naik');
      // Masukan tidak bermakna.
      expect(f(100, 100, 0, 0), isNull);
      expect(f(double.nan, 100, 100, 0), isNull);
    });

    test('aturan MA20 (ambang 0) cocok dengan arah di keenam hasil uji', () {
      final ringkas = <String>[];
      for (final h in daftarHasilUji) {
        final so = hasilUji(h.berkas)['structured_output'] as Map;
        final a = acuanDariPrompt(h.kode);
        final dugaan = arahMenurutMa20(
          tutup: a.tutup,
          ma20: a.ma20,
          ma20LimaBarSebelumnya: a.ma20Lalu,
          ambang: 0,
        );
        ringkas.add('${h.berkas}: arah ${so['arah']}, aturan MA20 $dugaan');
        expect(dugaan, so['arah'], reason: h.berkas);
      }
      expect(ringkas, hasLength(6));
    });
  });
}
