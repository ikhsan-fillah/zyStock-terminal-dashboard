import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:zystock/core/swing/analisa_b/konstanta_analisa_b.dart';
import 'package:zystock/core/swing/analisa_b/penjalan_claude.dart';
import 'package:zystock/core/swing/analisa_b/penyebab_gagal.dart';
import 'package:zystock/data/analisa_b/penjalan_claude_contoh.dart';
import 'package:zystock/data/models/price_bar.dart';
import 'package:zystock/data/models/swing_analisa.dart';
import 'package:zystock/data/repositories/analisa_b_repository.dart';
import 'package:zystock/data/repositories/analisa_b_repository_live.dart';
import 'package:zystock/data/repositories/auth_repository.dart';
import 'package:zystock/features/swing/analisa_b/analisa_b_notifier.dart';
import 'package:zystock/features/swing/analisa_b/keadaan_analisa_b.dart';

import '../../shell/fake_auth.dart';
import 'fake_analisa_b.dart';

/// Repositori B yang meneruskan semua panggilan ke implementasi live, supaya
/// pembacaan jaringan di dalam `simpanAnalisaB` ikut teruji.
class _TokoLewatLive extends TokoAnalisaUji {
  _TokoLewatLive(this.live);

  final AnalisaBRepository live;

  @override
  Future<bool> adaAnalisaB(String ticker, DateTime tanggalAcuan) =>
      live.adaAnalisaB(ticker, tanggalAcuan);

  @override
  Future<int> jumlahAnalisaBHariIni() => live.jumlahAnalisaBHariIni();

  @override
  Future<String?> analisaTerakhir(String ticker) =>
      live.analisaTerakhir(ticker);

  @override
  Future<HasilSimpanAnalisaB> simpanAnalisaB(
    AnalisaBUntukSimpan a, {
    bool Function()? dibatalkan,
  }) => live.simpanAnalisaB(a, dibatalkan: dibatalkan);
}

/// Auth uji yang menahan penyegaran sesi kedua (tepat sebelum insert).
class _AuthTahanKedua extends AuthTiruan {
  _AuthTahanKedua() : super(sesi: sesiUji);

  final Completer<void> tahanKedua = Completer<void>();

  @override
  Future<SesiPengguna?> segarkanSesi() async {
    panggilanSegarkan++;
    if (panggilanSegarkan == 2) await tahanKedua.future;
    return sesi;
  }
}

/// Menunggu sampai [syarat] benar.
Future<void> _sampai(bool Function() syarat) async {
  for (var i = 0; i < 500 && !syarat(); i++) {
    await Future<void>.delayed(Duration.zero);
  }
  expect(syarat(), isTrue);
}

/// Baris lama milik pengguna (versi lain) untuk BBCA pada 11 Des.
SwingAnalisa _lama() => SwingAnalisa(
  ticker: 'BBCA',
  tanggal: DateTime.utc(2026, 12, 11),
  id: 'lama-1',
  ruleVersion: 'swing-claude-v1',
);

AnalisaBNotifier _n(ProviderContainer k) => k.read(analisaBProvider.notifier);

KeadaanAnalisaB _s(ProviderContainer k) => k.read(analisaBProvider);

/// Menjalankan alur penuh dan mengembalikan keadaan akhir.
Future<KeadaanAnalisaB> _jalan(
  ProviderContainer k, [
  String kode = 'BBCA',
]) async {
  await _n(k).mulai(kode);
  return _s(k);
}

AnalisaBGagal _gagal(KeadaanAnalisaB s) {
  expect(s, isA<AnalisaBGagal>(), reason: 'keadaan: $s');
  return s as AnalisaBGagal;
}

/// Menunggu sampai alur memanggil penjalan (tahap analisa).
Future<void> _sampaiClaude(PerlengkapanUji p) async {
  for (var i = 0; i < 500 && p.penjalan.permintaanDiterima.isEmpty; i++) {
    await Future<void>.delayed(Duration.zero);
  }
  expect(p.penjalan.permintaanDiterima, isNotEmpty);
}

void main() {
  group('jalur sukses', () {
    test('sampai simpan dan baca ulang dari Supabase (G6, G15, G16)', () async {
      final p = PerlengkapanUji(
        toko: TokoAnalisaUji(awal: [_lama()], terpakai: 2),
      );
      final k = p.kontainer();
      addTearDown(k.dispose);
      final riwayat = <KeadaanAnalisaB>[];
      k.listen(analisaBProvider, (_, b) => riwayat.add(b));

      final akhir = await _jalan(k);

      expect(akhir, isA<AnalisaBSelesai>());
      final s = akhir as AnalisaBSelesai;
      // Empat tahap berjalan, urut.
      final tahap = <TahapAnalisaB>[];
      for (final r in riwayat) {
        if (r is AnalisaBBerjalan && (tahap.isEmpty || tahap.last != r.tahap)) {
          tahap.add(r.tahap);
        }
      }
      expect(tahap, TahapAnalisaB.values);
      // Satu baris disimpan; tanggal = tanggal bar acuan (bukan hari ini).
      expect(p.toko.disimpan, hasLength(1));
      final simpan = p.toko.disimpan.single;
      expect(simpan.ticker, 'BBCA');
      expect(simpan.tanggalAcuan, tanggalAcuanUji);
      expect(simpan.zonaBawah, 5650);
      expect(simpan.sl, 5500);
      // G6: sesi disegarkan dua kali.
      expect(p.auth.panggilanSegarkan, 2);
      // G15: menggantikan_id dari analisa terakhir milik sendiri.
      expect(s.baru.menggantikanId, 'lama-1');
      expect(s.lama?.id, 'lama-1');
      // G16: yang tampil adalah baris hasil baca ulang (id dari toko), dan
      // pembacaan ulang terjadi SESUDAH simpan.
      expect(s.baru.id, 'baru-1');
      expect(s.baru.ruleVersion, ruleVersionAnalisaB);
      final urut = p.toko.peristiwa;
      expect(urut.indexOf('baca'), greaterThan(urut.indexOf('simpan')));
      expect(p.swing.panggilanStatus, greaterThanOrEqualTo(1));
      // Prompt memuat ML tanggal acuan dan dikirim sekali.
      expect(p.penjalan.permintaanDiterima, hasLength(1));
      final prompt = p.penjalan.permintaanDiterima.single.prompt;
      expect(prompt, contains('tanggal acuan 2026-12-14'));
      expect(prompt, contains('prob_up 0,2721'));
      // Semua bar yang diminta (bukan hanya 120).
      expect(p.harga.jumlahDiminta, jumlahBarAmbilAnalisaB);
    });

    test('tanpa analisa lama: menggantikan_id null dan lama null', () async {
      final p = PerlengkapanUji();
      final k = p.kontainer();
      addTearDown(k.dispose);
      final s = await _jalan(k) as AnalisaBSelesai;
      expect(s.baru.menggantikanId, isNull);
      expect(s.lama, isNull);
    });

    test('ML tidak ada untuk tanggal acuan: lanjut dengan "-"', () async {
      final p = PerlengkapanUji(ml: [mlUji(DateTime.utc(2026, 12, 11))]);
      final k = p.kontainer();
      addTearDown(k.dispose);
      expect(await _jalan(k), isA<AnalisaBSelesai>());
      expect(
        p.penjalan.permintaanDiterima.single.prompt,
        contains('Tidak ada skor ML'),
      );
    });

    test(
      'baris yang disimpan tidak terbaca ulang: gagal, bukan objek lokal',
      () async {
        final toko = TokoAnalisaUji()..sembunyikanBarisBaru = true;
        final p = PerlengkapanUji(toko: toko);
        final k = p.kontainer();
        addTearDown(k.dispose);
        final g = _gagal(await _jalan(k));
        expect(g.rincian, contains('belum terbaca ulang'));
        expect(g.sudahDikirim, isTrue);
      },
    );
  });

  group('penyebab gagal', () {
    test('tidakada: claude tidak ditemukan', () async {
      final p = PerlengkapanUji(
        penjalan: PenjalanClaudeContoh.urut([
          const HasilMentahClaude(
            akhir: AkhirJalanClaude.tidakAda,
            galat: 'tidak ketemu',
          ),
        ]),
      );
      final k = p.kontainer();
      addTearDown(k.dispose);
      expect(_gagal(await _jalan(k)).penyebab, PenyebabGagal.tidakada);
      expect(p.toko.disimpan, isEmpty);
    });

    test(
      'login: penyegaran sesi pertama gagal, tidak ada yang dibaca',
      () async {
        final auth = AuthGagalKe(1, sesi: sesiUji);
        final p = PerlengkapanUji(auth: auth);
        final k = p.kontainer();
        addTearDown(k.dispose);
        expect(_gagal(await _jalan(k)).penyebab, PenyebabGagal.login);
        expect(p.harga.panggilanBar, 0);
        expect(p.penjalan.permintaanDiterima, isEmpty);
      },
    );

    test(
      'login: penyegaran sesi kedua (sebelum insert) gagal, tidak disimpan',
      () async {
        final auth = AuthGagalKe(2, sesi: sesiUji);
        final p = PerlengkapanUji(auth: auth);
        final k = p.kontainer();
        addTearDown(k.dispose);
        expect(_gagal(await _jalan(k)).penyebab, PenyebabGagal.login);
        expect(p.penjalan.permintaanDiterima, hasLength(1));
        expect(p.toko.disimpan, isEmpty);
      },
    );

    test(
      'kunci: variabel berawalan terlarang terdeteksi, claude tidak dipanggil',
      () async {
        final p = PerlengkapanUji(peringatanKunci: true);
        final k = p.kontainer();
        addTearDown(k.dispose);
        expect(_gagal(await _jalan(k)).penyebab, PenyebabGagal.kunci);
        expect(p.penjalan.permintaanDiterima, isEmpty);
        expect(p.auth.panggilanSegarkan, 0);
      },
    );

    test(
      'langganan: pesan batas pemakaian dipetakan, bukan galat umum (G13)',
      () async {
        final stdout = jsonEncode({
          'type': 'result',
          'is_error': true,
          'result': 'Claude AI usage limit reached',
        });
        final p = PerlengkapanUji(
          penjalan: PenjalanClaudeContoh.urut([hasilStdout(stdout, kode: 1)]),
        );
        final k = p.kontainer();
        addTearDown(k.dispose);
        expect(_gagal(await _jalan(k)).penyebab, PenyebabGagal.langganan);
        expect(p.toko.disimpan, isEmpty);
      },
    );

    test('waktu: batas waktu habis', () async {
      final p = PerlengkapanUji(
        penjalan: PenjalanClaudeContoh.urut([
          const HasilMentahClaude(akhir: AkhirJalanClaude.waktuHabis),
        ]),
      );
      final k = p.kontainer();
      addTearDown(k.dispose);
      expect(_gagal(await _jalan(k)).penyebab, PenyebabGagal.waktu);
    });

    test('periksa: arah tidak cocok aturan MA20, tidak disimpan', () async {
      final rusak = rencanaSah()..['arah'] = 'naik';
      final p = PerlengkapanUji(
        penjalan: PenjalanClaudeContoh.urut([hasilSukses(rusak)]),
      );
      final k = p.kontainer();
      addTearDown(k.dispose);
      final g = _gagal(await _jalan(k));
      expect(g.penyebab, PenyebabGagal.periksa);
      expect(g.rincian, contains('menurut aturan MA20: sideways'));
      expect(p.toko.disimpan, isEmpty);
    });

    test('periksa: isi tidak lolos G14, tidak disimpan', () async {
      final rusak = rencanaSah()..['keyakinan'] = 9;
      final p = PerlengkapanUji(
        penjalan: PenjalanClaudeContoh.urut([hasilSukses(rusak)]),
      );
      final k = p.kontainer();
      addTearDown(k.dispose);
      final g = _gagal(await _jalan(k));
      expect(g.penyebab, PenyebabGagal.periksa);
      expect(g.rincian, contains('keyakinan'));
      expect(p.toko.disimpan, isEmpty);
      // Penyegaran sesi kedua tidak sempat terjadi.
      expect(p.auth.panggilanSegarkan, 1);
    });

    test(
      'periksa: structured_output null dua kali (diulang sekali, G13)',
      () async {
        final kosong = jsonEncode({
          'type': 'result',
          'is_error': false,
          'result': 'x',
          'structured_output': null,
        });
        final p = PerlengkapanUji(
          penjalan: PenjalanClaudeContoh.urut([
            hasilStdout(kosong),
            hasilStdout(kosong),
          ]),
        );
        final k = p.kontainer();
        addTearDown(k.dispose);
        final g = _gagal(await _jalan(k));
        expect(g.penyebab, PenyebabGagal.periksa);
        expect(p.penjalan.jumlahPercobaan, 2);
        expect(p.toko.disimpan, isEmpty);
      },
    );

    test(
      'basi: bar terakhir tertinggal dari hari bursa; claude tidak dipanggil',
      () async {
        final p = PerlengkapanUji(
          bar: barUji(akhir: DateTime.utc(2026, 12, 10)),
          refDate: tanggalAcuanUji,
        );
        final k = p.kontainer();
        addTearDown(k.dispose);
        expect(_gagal(await _jalan(k)).penyebab, PenyebabGagal.basi);
        expect(p.penjalan.permintaanDiterima, isEmpty);
        expect(p.toko.disimpan, isEmpty);
      },
    );

    test('G2: bar kurang dari 60 ditolak sebelum claude dipanggil', () async {
      final p = PerlengkapanUji(bar: barUji(jumlah: 30));
      final k = p.kontainer();
      addTearDown(k.dispose);
      final g = _gagal(await _jalan(k));
      expect(g.penyebab, PenyebabGagal.periksa);
      expect(g.rincian, contains('60'));
      expect(p.penjalan.permintaanDiterima, isEmpty);
    });

    test('G2: bar tanpa harga disingkirkan sebelum dihitung', () async {
      // 62 bar, tetapi 5 di antaranya tanpa harga tutup: sisa 57 < 60.
      final bar = barUji(jumlah: 62);
      final rusak = [
        for (var i = 0; i < bar.length; i++)
          if (i < 5)
            PriceBar(
              ticker: 'BBCA',
              tradeDate: bar[i].tradeDate,
              open: bar[i].open,
              high: bar[i].high,
              low: bar[i].low,
              close: null,
              volume: bar[i].volume,
            )
          else
            bar[i],
      ];
      final p = PerlengkapanUji(bar: rusak);
      final k = p.kontainer();
      addTearDown(k.dispose);
      final g = _gagal(await _jalan(k));
      expect(g.penyebab, PenyebabGagal.periksa);
      expect(p.penjalan.permintaanDiterima, isEmpty);
    });
  });

  group('penjaga sebelum claude', () {
    test(
      'G3: analisa B sudah ada: ditolak dan analisa yang ada ditampilkan',
      () async {
        final ada = SwingAnalisa(
          ticker: 'BBCA',
          tanggal: tanggalAcuanUji,
          id: 'ada-1',
          ruleVersion: ruleVersionAnalisaB,
        );
        final p = PerlengkapanUji(toko: TokoAnalisaUji(awal: [ada]));
        final k = p.kontainer();
        addTearDown(k.dispose);
        final s = await _jalan(k);
        expect(s, isA<AnalisaBDitolak>());
        final d = s as AnalisaBDitolak;
        expect(d.alasan, AlasanDitolakAnalisaB.sudahAda);
        expect(d.analisaAda?.id, 'ada-1');
        expect(p.penjalan.permintaanDiterima, isEmpty);
        expect(p.toko.disimpan, isEmpty);
      },
    );

    test('G3: analisa B versi v1 di tanggal yang sama juga menolak', () async {
      final ada = SwingAnalisa(
        ticker: 'BBCA',
        tanggal: tanggalAcuanUji,
        id: 'v1-1',
        ruleVersion: 'swing-claude-cli-v1',
      );
      final p = PerlengkapanUji(toko: TokoAnalisaUji(awal: [ada]));
      final k = p.kontainer();
      addTearDown(k.dispose);
      final d = await _jalan(k) as AnalisaBDitolak;
      expect(d.alasan, AlasanDitolakAnalisaB.sudahAda);
      expect(d.analisaAda?.id, 'v1-1');
      expect(p.penjalan.permintaanDiterima, isEmpty);
      expect(p.toko.disimpan, isEmpty);
    });

    test('G3: baris versi lain di tanggal yang sama tidak menolak', () async {
      final lain = SwingAnalisa(
        ticker: 'BBCA',
        tanggal: tanggalAcuanUji,
        id: 'lain-1',
        ruleVersion: 'swing-claude-v1',
      );
      final p = PerlengkapanUji(toko: TokoAnalisaUji(awal: [lain]));
      final k = p.kontainer();
      addTearDown(k.dispose);
      final s = await _jalan(k) as AnalisaBSelesai;
      expect(s.baru.menggantikanId, 'lain-1');
    });

    test('G5: 10 dari 10 menolak sebelum claude dipanggil', () async {
      final p = PerlengkapanUji(toko: TokoAnalisaUji(terpakai: 10));
      final k = p.kontainer();
      addTearDown(k.dispose);
      final s = await _jalan(k);
      expect(s, isA<AnalisaBDitolak>());
      final d = s as AnalisaBDitolak;
      expect(d.alasan, AlasanDitolakAnalisaB.kuotaPenuh);
      expect(d.terpakaiHariIni, 10);
      expect(d.batas, batasHarianAnalisaB);
      expect(p.penjalan.permintaanDiterima, isEmpty);
    });

    test('G5: 9 dari 10 masih boleh', () async {
      final p = PerlengkapanUji(toko: TokoAnalisaUji(terpakai: 9));
      final k = p.kontainer();
      addTearDown(k.dispose);
      expect(await _jalan(k), isA<AnalisaBSelesai>());
    });
  });

  group('kunci global G4', () {
    test('permintaan kedua saat berjalan diabaikan di Notifier', () async {
      final tahan = Completer<HasilMentahClaude>();
      final p = PerlengkapanUji(
        penjalan: PenjalanClaudeContoh(penangan: (_, _) => tahan.future),
      );
      final k = p.kontainer();
      addTearDown(k.dispose);
      final f1 = _n(k).mulai('BBCA');
      // Keadaan berjalan terpasang sinkron, sebelum await pertama.
      expect(_s(k), isA<AnalisaBBerjalan>());
      final f2 = _n(k).mulai('BBCA'); // klik ganda
      final f3 = _n(k).mulai('BBRI'); // saham lain
      await _n(k).ajukan('BMRI'); // dialog baru juga ditolak
      expect(_s(k), isA<AnalisaBBerjalan>());
      // Biarkan tahap sampai claude.
      await _sampaiClaude(p);
      tahan.complete(hasilSukses());
      await Future.wait([f1, f2, f3]);
      expect(p.penjalan.permintaanDiterima, hasLength(1));
      expect(p.toko.disimpan, hasLength(1));
      expect(p.toko.disimpan.single.ticker, 'BBCA');
    });

    test('konfirmasi: ajukan, batalkan, ajukan lagi, setuju', () async {
      final p = PerlengkapanUji(toko: TokoAnalisaUji(terpakai: 2));
      final k = p.kontainer();
      addTearDown(k.dispose);
      await _n(k).ajukan('bbca');
      var s = _s(k);
      expect(s, isA<AnalisaBKonfirmasi>());
      expect((s as AnalisaBKonfirmasi).ticker, 'BBCA');
      expect(s.terpakaiHariIni, 2);
      // Ajukan kedua saat dialog terbuka diabaikan.
      await _n(k).ajukan('BBRI');
      expect((_s(k) as AnalisaBKonfirmasi).ticker, 'BBCA');
      _n(k).batalkanKonfirmasi();
      expect(_s(k), isA<AnalisaBSiap>());
      // konfirmasi() tanpa dialog tidak melakukan apa pun.
      await _n(k).konfirmasi();
      expect(p.penjalan.permintaanDiterima, isEmpty);
      await _n(k).ajukan('BBCA');
      await _n(k).konfirmasi();
      expect(_s(k), isA<AnalisaBSelesai>());
    });

    test(
      'setelah selesai, tutup() kembali ke siap dan boleh mulai lagi',
      () async {
        final p = PerlengkapanUji(
          penjalan: PenjalanClaudeContoh.urut([hasilSukses(), hasilSukses()]),
        );
        final k = p.kontainer();
        addTearDown(k.dispose);
        await _jalan(k);
        _n(k).tutup();
        expect(_s(k), isA<AnalisaBSiap>());
        // Saham lain boleh; BBCA yang sama ditolak G3.
        expect(await _jalan(k, 'BBRI'), isA<AnalisaBSelesai>());
      },
    );
  });

  group('pembatalan G12', () {
    test(
      'batal di tengah: hasil yang sempat keluar tidak pernah disimpan',
      () async {
        final tahan = Completer<HasilMentahClaude>();
        final p = PerlengkapanUji(
          penjalan: PenjalanClaudeContoh(penangan: (_, _) => tahan.future),
        );
        final k = p.kontainer();
        addTearDown(k.dispose);
        final f = _n(k).mulai('BBCA');
        await _sampaiClaude(p);
        _n(k).batal();
        final s = _s(k);
        expect(s, isA<AnalisaBBerjalan>());
        expect((s as AnalisaBBerjalan).membatalkan, isTrue);
        // Kunci G4 belum lepas: permintaan baru diabaikan.
        await _n(k).mulai('BBRI');
        expect(p.penjalan.permintaanDiterima, hasLength(1));
        // Proses sempat keluar dengan hasil sah, tetapi sudah dibatalkan.
        expect(p.penjalan.permintaanDiterima.single.token?.dibatalkan, isTrue);
        tahan.complete(hasilSukses());
        await f;
        expect(_s(k), isA<AnalisaBSiap>());
        expect(p.toko.disimpan, isEmpty);
        // Penyegaran sesi kedua (sebelum insert) tidak pernah tercapai.
        expect(p.auth.panggilanSegarkan, 1);
      },
    );

    test('penjalan melapor dibatalkan: kembali ke siap tanpa gagal', () async {
      final p = PerlengkapanUji(
        penjalan: PenjalanClaudeContoh.urut([
          const HasilMentahClaude(akhir: AkhirJalanClaude.dibatalkan),
        ]),
      );
      final k = p.kontainer();
      addTearDown(k.dispose);
      expect(await _jalan(k), isA<AnalisaBSiap>());
      expect(p.toko.disimpan, isEmpty);
    });

    test('batal saat tidak berjalan tidak berpengaruh', () async {
      final p = PerlengkapanUji();
      final k = p.kontainer();
      addTearDown(k.dispose);
      _n(k).batal();
      expect(_s(k), isA<AnalisaBSiap>());
    });

    test(
      'hentikanSemua (app ditutup): membatalkan token dan memanggil penjalan',
      () async {
        final tahan = Completer<HasilMentahClaude>();
        final p = PerlengkapanUji(
          penjalan: PenjalanClaudeContoh(penangan: (_, _) => tahan.future),
        );
        final k = p.kontainer();
        addTearDown(k.dispose);
        final f = _n(k).mulai('BBCA');
        await _sampaiClaude(p);
        await _n(k).hentikanSemua();
        expect(p.penjalan.jumlahHentikan, 1);
        expect(p.penjalan.permintaanDiterima.single.token?.dibatalkan, isTrue);
        tahan.complete(hasilSukses());
        await f;
        expect(p.toko.disimpan, isEmpty);
      },
    );

    test('hentikanSemua tanpa jalan aktif aman', () async {
      final p = PerlengkapanUji();
      final k = p.kontainer();
      addTearDown(k.dispose);
      await _n(k).hentikanSemua();
      expect(p.penjalan.jumlahHentikan, 1);
      expect(_s(k), isA<AnalisaBSiap>());
    });
  });

  group('pembatalan G12 tepat sebelum insert', () {
    test(
      'batal saat repositori live masih membaca analisa terakhir: tanpa POST',
      () async {
        final tahan = Completer<void>();
        final permintaan = <http.Request>[];
        var membacaTerakhir = false;
        final klien = SupabaseClient(
          'https://contoh.invalid',
          'bukan-kunci',
          httpClient: MockClient((r) async {
            permintaan.add(r);
            // Hanya pembacaan `analisaTerakhir` yang memakai `order`.
            if (r.url.queryParameters.containsKey('order')) {
              membacaTerakhir = true;
              await tahan.future;
            }
            return http.Response(
              r.method == 'POST' ? '' : '[]',
              r.method == 'POST' ? 201 : 200,
              headers: {'content-type': 'application/json; charset=utf-8'},
              request: r,
            );
          }),
        );
        addTearDown(klien.dispose);
        final p = PerlengkapanUji(
          toko: _TokoLewatLive(AnalisaBRepositoryLive(klien)),
        );
        final k = p.kontainer();
        addTearDown(k.dispose);
        final f = _n(k).mulai('BBCA');
        await _sampai(() => membacaTerakhir);
        _n(k).batal();
        tahan.complete();
        await f;
        expect(permintaan.where((r) => r.method == 'POST'), isEmpty);
        expect(_s(k), isA<AnalisaBSiap>());
      },
    );

    test('batal saat penyegaran sesi kedua: simpan tidak dipanggil', () async {
      final auth = _AuthTahanKedua();
      final p = PerlengkapanUji(auth: auth);
      final k = p.kontainer();
      addTearDown(k.dispose);
      final f = _n(k).mulai('BBCA');
      await _sampai(() => auth.panggilanSegarkan == 2);
      _n(k).batal();
      auth.tahanKedua.complete();
      await f;
      expect(p.toko.peristiwa, isNot(contains('simpan')));
      expect(_s(k), isA<AnalisaBSiap>());
    });

    test('batal saat tahap periksa: sesi tidak disegarkan lagi', () async {
      final p = PerlengkapanUji();
      final k = p.kontainer();
      addTearDown(k.dispose);
      k.listen(analisaBProvider, (_, s) {
        if (s is AnalisaBBerjalan &&
            s.tahap == TahapAnalisaB.periksa &&
            !s.membatalkan) {
          _n(k).batal();
        }
      });
      expect(await _jalan(k), isA<AnalisaBSiap>());
      expect(p.auth.panggilanSegarkan, 1);
      expect(p.toko.peristiwa, isNot(contains('simpan')));
    });
  });

  group('ML gagal dibaca', () {
    test('lanjut dengan "-" tanpa menunggu pengulangan provider', () async {
      final p = PerlengkapanUji();
      p.mlUjiRepo.galatModel = true;
      final k = p.kontainer();
      addTearDown(k.dispose);
      await _n(k).mulai('BBCA').timeout(const Duration(seconds: 5));
      expect(_s(k), isA<AnalisaBSelesai>());
      expect(
        p.penjalan.permintaanDiterima.single.prompt,
        contains('Tidak ada skor ML'),
      );
    });
  });

  group('baca ulang gagal sesudah insert (G16)', () {
    test('tidak dilaporkan sebagai tidak disimpan', () async {
      final p = PerlengkapanUji();
      p.swing.galatBaca = true;
      final k = p.kontainer();
      addTearDown(k.dispose);
      final g = _gagal(await _jalan(k));
      expect(p.toko.disimpan, hasLength(1));
      expect(g.sudahDikirim, isTrue);
      expect(g.rincian, contains('sudah dikirim ke database'));
    });

    test('batal saat baca ulang: tetap dilaporkan sudah terkirim', () async {
      final p = PerlengkapanUji();
      p.swing.galatBaca = true;
      final k = p.kontainer();
      addTearDown(k.dispose);
      p.swing.saatBaca = () => _n(k).batal();
      final g = _gagal(await _jalan(k));
      expect(p.toko.disimpan, hasLength(1));
      expect(g.rincian, contains('sudah dikirim ke database'));
    });
  });

  group('pipeline harga berhenti (G1)', () {
    test('bar = ref_date tetapi tertinggal dua minggu: basi, claude tidak dipanggil', () async {
      // Selasa 29 Des 2026 09.00 WIB; data berhenti di 14 Des.
      final p = PerlengkapanUji(jam: JamPalsu(DateTime.utc(2026, 12, 29, 2)));
      final k = p.kontainer();
      addTearDown(k.dispose);
      expect(_gagal(await _jalan(k)).penyebab, PenyebabGagal.basi);
      expect(p.penjalan.permintaanDiterima, isEmpty);
      expect(p.toko.disimpan, isEmpty);
    });
  });

  group('galat simpan', () {
    test('23505: dipetakan ke sudah ada, bukan galat umum', () async {
      final toko = TokoAnalisaUji()..galatSimpan = const SudahAdaAnalisaB();
      final p = PerlengkapanUji(toko: toko);
      final k = p.kontainer();
      addTearDown(k.dispose);
      final s = await _jalan(k);
      expect(s, isA<AnalisaBDitolak>());
      expect((s as AnalisaBDitolak).alasan, AlasanDitolakAnalisaB.sudahAda);
    });

    test('42501: izin belum terpasang', () async {
      final toko = TokoAnalisaUji()
        ..galatSimpan = const IzinBelumTerpasangAnalisaB();
      final p = PerlengkapanUji(toko: toko);
      final k = p.kontainer();
      addTearDown(k.dispose);
      final g = _gagal(await _jalan(k));
      expect(g.galatSimpan, isA<IzinBelumTerpasangAnalisaB>());
      expect(g.rincian, contains('42501'));
    });

    test('galat umum saat simpan: gagal dengan pesan galat', () async {
      final toko = TokoAnalisaUji()
        ..galatSimpan = const GalatUmumAnalisaB(
          'Tidak bisa menghubungi server.',
        );
      final p = PerlengkapanUji(toko: toko);
      final k = p.kontainer();
      addTearDown(k.dispose);
      final g = _gagal(await _jalan(k));
      expect(g.galatSimpan, isA<GalatUmumAnalisaB>());
    });
  });

  group('penghitung detik', () {
    test(
      'detik berjalan mengikuti jam yang diinjeksi; pencacah berhenti',
      () async {
        final tahan = Completer<HasilMentahClaude>();
        final p = PerlengkapanUji(
          penjalan: PenjalanClaudeContoh(penangan: (_, _) => tahan.future),
        );
        final k = p.kontainer();
        addTearDown(k.dispose);
        final f = _n(k).mulai('BBCA');
        await _sampaiClaude(p);
        expect(p.jam.pencacahAktif, 1);
        expect((_s(k) as AnalisaBBerjalan).detik, 0);
        p.jam.maju(7);
        expect((_s(k) as AnalisaBBerjalan).detik, 7);
        expect((_s(k) as AnalisaBBerjalan).tahap, TahapAnalisaB.analisa);
        p.jam.maju(5);
        expect((_s(k) as AnalisaBBerjalan).detik, 12);
        tahan.complete(hasilSukses());
        await f;
        expect(p.jam.pencacahAktif, 0);
        expect(_s(k), isA<AnalisaBSelesai>());
      },
    );
  });

  group('jumlah hari ini', () {
    test('provider jumlah dibaca dari repositori', () async {
      final p = PerlengkapanUji(toko: TokoAnalisaUji(terpakai: 3));
      final k = p.kontainer();
      addTearDown(k.dispose);
      expect(await k.read(jumlahAnalisaBHariIniProvider.future), 3);
      await _jalan(k);
      expect(await k.read(jumlahAnalisaBHariIniProvider.future), 4);
    });
  });
}
