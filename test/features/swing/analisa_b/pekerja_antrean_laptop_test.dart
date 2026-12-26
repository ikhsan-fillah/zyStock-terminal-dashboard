/// Pekerja antrean "ke laptop" di desktop (PUTUSAN Ikhsan 18 Des 2026):
/// mengambil permintaan HP, menjalankan alur yang sudah ada, dan menutup
/// permintaan dengan status yang jujur.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/swing/analisa_b/penjalan_claude.dart';
import 'package:zystock/bersama/auth_provider.dart';
import 'package:zystock/core/broker/kategori_broker.dart';
import 'package:zystock/core/broker/perhatian.dart';
import 'package:zystock/core/pemindai/pemindai.dart';
import 'package:zystock/core/pemindai/sinyal.dart';
import 'package:zystock/data/analisa_b/pengaturan_claude.dart';
import 'package:zystock/data/analisa_b/penjalan_claude_contoh.dart';
import 'package:zystock/data/models/permintaan_laptop.dart';
import 'package:zystock/data/repositories/permintaan_laptop_repository.dart';
import 'package:zystock/data/repositories/providers_laptop.dart';
import 'package:zystock/features/ihsg/data_pemindai.dart';
import 'package:zystock/features/swing/analisa_b/analisa_b_notifier.dart';
import 'package:zystock/features/swing/analisa_b/analisa_naik_notifier.dart';
import 'package:zystock/features/swing/analisa_b/keadaan_analisa_b.dart';
import 'package:zystock/features/swing/analisa_b/keadaan_analisa_naik.dart';
import 'package:zystock/features/swing/analisa_b/kunci_batch_analisa_b.dart';
import 'package:zystock/features/swing/analisa_b/pekerja_antrean_laptop.dart';

import 'fake_analisa_b.dart';

class _Antrean implements PermintaanLaptopRepository {
  final tahapDilapor = <TahapLaptop>[];

  _Antrean(this.baris);

  List<PermintaanLaptop> baris;
  final List<String> diambil = [];
  final List<String> laporan = [];
  final List<(String, StatusLaptop, String?, int?, int?)> ditutup = [];

  PermintaanLaptop ambilBaris(String id) => baris.firstWhere((p) => p.id == id);

  void _ubah(String id, StatusLaptop s) =>
      baris = [for (final p in baris) p.id == id ? _salin(p, s) : p];

  static PermintaanLaptop _salin(PermintaanLaptop p, StatusLaptop s) =>
      PermintaanLaptop(
        id: p.id,
        jenis: p.jenis,
        status: s,
        dibuat: p.dibuat,
        ticker: p.ticker,
      );

  @override
  Future<List<PermintaanLaptop>> terbaru(DateTime sejak) async => [...baris];

  @override
  Future<String> kirim(JenisLaptop jenis, {String? ticker}) =>
      throw UnimplementedError();

  @override
  Future<bool> batalkan(String id) async {
    _ubah(id, StatusLaptop.batal);
    return true;
  }

  @override
  Future<bool> ambil(String id) async {
    if (ambilBaris(id).status != StatusLaptop.antre) return false;
    diambil.add(id);
    _ubah(id, StatusLaptop.berjalan);
    return true;
  }

  @override
  Future<void> lapor(String id, {TahapLaptop? tahap, String? kemajuan}) async {
    if (kemajuan != null) laporan.add(kemajuan);
    if (tahap != null) tahapDilapor.add(tahap);
  }

  @override
  Future<void> tutup(
    String id,
    StatusLaptop status, {
    String? alasan,
    int? jumlahLolos,
    int? jumlahTersimpan,
  }) async {
    ditutup.add((id, status, alasan, jumlahLolos, jumlahTersimpan));
    if (ambilBaris(id).status != StatusLaptop.batal) _ubah(id, status);
  }
}

/// Mematikan saklar tepat saat `ambil` berjalan (balapan jaringan).
class _MatiSaatAmbil extends _Antrean {
  _MatiSaatAmbil(super.baris, this.matikan);

  final void Function() matikan;

  @override
  Future<bool> ambil(String id) async {
    final ok = await super.ambil(id);
    matikan();
    return ok;
  }
}

class _Galat extends _Antrean {
  _Galat() : super([]);

  @override
  Future<List<PermintaanLaptop>> terbaru(DateTime sejak) =>
      throw Exception('jaringan putus');
}

PermintaanLaptop _p(
  String id,
  JenisLaptop jenis, {
  String? ticker,
  StatusLaptop status = StatusLaptop.antre,
}) => PermintaanLaptop(
  id: id,
  jenis: jenis,
  status: status,
  dibuat: DateTime.now(),
  ticker: ticker,
);

BarisPemindai _b(String kode) => BarisPemindai(
  kode: kode,
  tanggal: tanggalAcuanUji,
  tutup: 5700,
  sinyal: const SinyalSaham(label: LabelSinyal.naik, skor: 5, maks: 6),
  alasanServer: const [
    AlasanPerhatian(JenisAlasan.big, 'BIG ▲', arah: ArahKategori.akumulasi),
  ],
);

({ProviderContainer k, PekerjaAntreanLaptop pekerja}) _siap(
  PerlengkapanUji p,
  _Antrean? repo, {
  bool terima = true,
}) {
  final k = p.kontainer([
    permintaanLaptopRepositoryProvider.overrideWithValue(repo),
    barisPemindaiProvider.overrideWith((ref) async => [_b('AAAA'), _b('BBBB')]),
  ]);
  addTearDown(k.dispose);
  // Saklar "Terima permintaan dari HP" mati bawaannya; tes menyalakannya.
  k.read(terimaDariHpProvider.notifier).atur(terima: terima);
  final pekerja = PekerjaAntreanLaptop(k.read(_ref), mulaiPewaktu: false);
  return (k: k, pekerja: pekerja);
}

final _ref = Provider<Ref>((ref) => ref);

Future<void> _tungguMasuk(ProviderContainer k) async {
  for (var i = 0; i < 200 && k.read(authProvider) is! AuthMasuk; i++) {
    await Future<void>.delayed(Duration.zero);
  }
  expect(k.read(authProvider), isA<AuthMasuk>());
}

void main() {
  test('versi B: diambil, dianalisa, disimpan, ditutup selesai', () async {
    final p = PerlengkapanUji();
    final repo = _Antrean([_p('r1', JenisLaptop.b, ticker: 'BBCA')]);
    final s = _siap(p, repo);
    await _tungguMasuk(s.k);

    await s.pekerja.periksa();

    expect(repo.diambil, ['r1']);
    expect(p.toko.disimpan, hasLength(1));
    expect(repo.ditutup.single.$2, StatusLaptop.selesai);
    expect(repo.laporan, contains('Claude menganalisa BBCA'));
    expect(s.pekerja.idAktif, isNull);
  });

  // AL7
  test('versi B: tiap tahap dilaporkan sekali, berurutan', () async {
    final p = PerlengkapanUji();
    final repo = _Antrean([_p('r1', JenisLaptop.b, ticker: 'BBCA')]);
    final s = _siap(p, repo);
    await _tungguMasuk(s.k);

    await s.pekerja.periksa();

    expect(repo.tahapDilapor, TahapLaptop.values);
  });

  test('versi B gagal di tengah: tahap berhenti, langganan ditutup', () async {
    const tidakAda = HasilMentahClaude(
      akhir: AkhirJalanClaude.tidakAda,
      galat: 'tidak ketemu',
    );
    final p = PerlengkapanUji(
      penjalan: PenjalanClaudeContoh.urut([tidakAda, tidakAda]),
    );
    final repo = _Antrean([_p('r1', JenisLaptop.b, ticker: 'BBCA')]);
    final s = _siap(p, repo);
    await _tungguMasuk(s.k);

    await s.pekerja.periksa();
    expect(repo.ditutup.single.$2, StatusLaptop.gagal);
    expect(repo.tahapDilapor, [TahapLaptop.ambilData, TahapLaptop.analisa]);

    // Analisa berikutnya dari laptop sendiri tidak ikut dilaporkan.
    await s.k.read(analisaBProvider.notifier).mulai('BBCA');
    expect(repo.tahapDilapor, hasLength(2));
  });

  test('saklar terima dari HP mati: permintaan dibiarkan antre', () async {
    final p = PerlengkapanUji();
    final repo = _Antrean([_p('r1', JenisLaptop.b, ticker: 'BBCA')]);
    final s = _siap(p, repo, terima: false);
    await _tungguMasuk(s.k);

    await s.pekerja.periksa();

    expect(repo.diambil, isEmpty);
    expect(p.penjalan.permintaanDiterima, isEmpty);
    expect(repo.ambilBaris('r1').status, StatusLaptop.antre);
  });

  test('saklar dimatikan tepat saat ambil: Claude tidak dijalankan', () async {
    final p = PerlengkapanUji();
    late ProviderContainer k;
    final repo = _MatiSaatAmbil([
      _p('r1', JenisLaptop.b, ticker: 'BBCA'),
    ], () => k.read(terimaDariHpProvider.notifier).atur(terima: false));
    final s = _siap(p, repo);
    k = s.k;
    await _tungguMasuk(k);
    final riwayat = <String?>[];
    k.listen<String?>(
      permintaanHpAktifProvider,
      (_, baru) => riwayat.add(baru),
    );

    await s.pekerja.periksa();

    expect(p.penjalan.permintaanDiterima, isEmpty);
    expect(repo.ditutup.single.$2, StatusLaptop.gagal);
    expect(repo.ditutup.single.$3, contains('tidak menerima'));
    expect(riwayat, ['r1', null]);
  });

  test('penanda aktif menyala selama permintaan HP dikerjakan', () async {
    final p = PerlengkapanUji();
    final repo = _Antrean([_p('r1', JenisLaptop.b, ticker: 'BBCA')]);
    final s = _siap(p, repo);
    await _tungguMasuk(s.k);
    final riwayat = <String?>[];
    s.k.listen<String?>(
      permintaanHpAktifProvider,
      (_, baru) => riwayat.add(baru),
    );

    await s.pekerja.periksa();

    expect(riwayat, ['r1', null]);
    expect(s.k.read(permintaanHpAktifProvider), isNull);
  });

  test('tanpa repositori (mode contoh): tidak melakukan apa pun', () async {
    final p = PerlengkapanUji();
    final s = _siap(p, null);
    await _tungguMasuk(s.k);
    await s.pekerja.periksa();
    expect(p.penjalan.permintaanDiterima, isEmpty);
  });

  test('yang tertua diambil dulu, satu per putaran', () async {
    final p = PerlengkapanUji();
    // terbaru dulu: r2 lebih baru dari r1.
    final repo = _Antrean([
      _p('r2', JenisLaptop.b, ticker: 'TLKM'),
      _p('r1', JenisLaptop.b, ticker: 'BBCA'),
    ]);
    final s = _siap(p, repo);
    await _tungguMasuk(s.k);
    await s.pekerja.periksa();
    expect(repo.diambil, ['r1']);
    expect(repo.ambilBaris('r2').status, StatusLaptop.antre);
  });

  test('laptop sibuk (kunci batch): permintaan dibiarkan antre', () async {
    final p = PerlengkapanUji();
    final repo = _Antrean([_p('r1', JenisLaptop.b, ticker: 'BBCA')]);
    final s = _siap(p, repo);
    await _tungguMasuk(s.k);
    s.k.read(kunciBatchAnalisaBProvider.notifier).atur(aktif: true);
    await s.pekerja.periksa();
    expect(repo.diambil, isEmpty);
    expect(p.penjalan.permintaanDiterima, isEmpty);
  });

  test(
    'naik: menunggu pilihan di laptop, ditutup tanpa menganalisa = batal',
    () async {
      final p = PerlengkapanUji();
      final repo = _Antrean([_p('n1', JenisLaptop.naik)]);
      final s = _siap(p, repo);
      await _tungguMasuk(s.k);

      final f = s.pekerja.periksa();
      for (
        var i = 0;
        i < 500 && s.k.read(analisaNaikProvider) is! NaikPilih;
        i++
      ) {
        await Future<void>.delayed(Duration.zero);
      }
      expect(s.k.read(analisaNaikProvider), isA<NaikPilih>());
      // Claude belum dipanggil sebelum pengguna memilih di laptop.
      expect(p.penjalan.permintaanDiterima, isEmpty);
      for (var i = 0; i < 50; i++) {
        await Future<void>.delayed(Duration.zero);
      }
      expect(repo.ambilBaris('n1').status, StatusLaptop.menungguPilihan);

      s.k.read(analisaNaikProvider.notifier).tutup();
      await f;
      expect(repo.ditutup.last.$2, StatusLaptop.batal);
      expect(p.penjalan.permintaanDiterima, isEmpty);
      expect(p.toko.disimpan, isEmpty);
    },
  );

  test('naik: pilih, analisa, simpan 1 = selesai dengan jumlah', () async {
    final p = PerlengkapanUji(
      penjalan: PenjalanClaudeContoh.urut([hasilSukses(), hasilSukses()]),
    );
    final repo = _Antrean([_p('n1', JenisLaptop.naik)]);
    final s = _siap(p, repo);
    await _tungguMasuk(s.k);
    final n = s.k.read(analisaNaikProvider.notifier);

    final f = s.pekerja.periksa();
    for (
      var i = 0;
      i < 500 && s.k.read(analisaNaikProvider) is! NaikPilih;
      i++
    ) {
      await Future<void>.delayed(Duration.zero);
    }
    n
      ..alihAnalisa('AAAA')
      ..alihAnalisa('BBBB');
    await n.analisaTerpilih();
    final h = s.k.read(analisaNaikProvider) as NaikHasil;
    expect(h.item.where((i) => i.status == StatusItemNaik.lolos), hasLength(2));
    n.alih('AAAA');
    await n.simpanTerpilih();
    await f;

    final akhir = repo.ditutup.last;
    expect(akhir.$2, StatusLaptop.selesai);
    expect(akhir.$4, 2);
    expect(akhir.$5, 1);
    expect(p.toko.disimpan, hasLength(1));
  });

  test(
    'naik: HP membatalkan saat menunggu pilihan, dialog laptop ditutup',
    () async {
      final p = PerlengkapanUji();
      final repo = _Antrean([_p('n1', JenisLaptop.naik)]);
      final s = _siap(p, repo);
      await _tungguMasuk(s.k);

      final f = s.pekerja.periksa();
      for (
        var i = 0;
        i < 500 && s.k.read(analisaNaikProvider) is! NaikPilih;
        i++
      ) {
        await Future<void>.delayed(Duration.zero);
      }
      for (var i = 0; i < 50; i++) {
        await Future<void>.delayed(Duration.zero);
      }
      await repo.batalkan('n1'); // dari HP
      await s.pekerja.periksa(); // putaran berikutnya melihat batal
      await f;

      expect(s.k.read(analisaNaikProvider), isA<NaikSiap>());
      expect(s.k.read(kunciBatchAnalisaBProvider), isFalse);
      expect(repo.ambilBaris('n1').status, StatusLaptop.batal);
      expect(p.toko.disimpan, isEmpty);
    },
  );
  test(
    'naik: disapu server (kedaluwarsa) saat menunggu: dialog laptop ditutup',
    () async {
      final p = PerlengkapanUji();
      final repo = _Antrean([_p('n1', JenisLaptop.naik)]);
      final s = _siap(p, repo);
      await _tungguMasuk(s.k);

      final f = s.pekerja.periksa();
      for (
        var i = 0;
        i < 500 && s.k.read(analisaNaikProvider) is! NaikPilih;
        i++
      ) {
        await Future<void>.delayed(Duration.zero);
      }
      for (var i = 0; i < 50; i++) {
        await Future<void>.delayed(Duration.zero);
      }
      repo._ubah('n1', StatusLaptop.kedaluwarsa);
      await s.pekerja.periksa();
      await f;

      expect(s.k.read(analisaNaikProvider), isA<NaikSiap>());
      expect(s.k.read(kunciBatchAnalisaBProvider), isFalse);
    },
  );

  test(
    'dialog konfirmasi terbuka: tidak diambil dan tidak ditimpa (G4)',
    () async {
      final p = PerlengkapanUji();
      final repo = _Antrean([_p('r1', JenisLaptop.b, ticker: 'BBCA')]);
      final s = _siap(p, repo);
      await _tungguMasuk(s.k);
      await s.k.read(analisaBProvider.notifier).ajukan('TLKM');
      expect(s.k.read(analisaBProvider), isA<AnalisaBKonfirmasi>());

      await s.pekerja.periksa();

      expect(repo.diambil, isEmpty);
      expect(repo.ambilBaris('r1').status, StatusLaptop.antre);
      expect(s.k.read(analisaBProvider), isA<AnalisaBKonfirmasi>());
    },
  );

  test('periksa tidak melempar walau repositori galat', () async {
    final p = PerlengkapanUji();
    final s = _siap(p, _Galat());
    await _tungguMasuk(s.k);
    await s.pekerja.periksa();
    expect(s.pekerja.idAktif, isNull);
  });
}
