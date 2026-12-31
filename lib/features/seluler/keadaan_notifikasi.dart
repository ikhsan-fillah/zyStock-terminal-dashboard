/// Keadaan ringkasan malam dan pengaturan notifikasi untuk UI.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/seluler/ambang_mendekati.dart';
import '../../core/seluler/jadwal_ringkasan.dart';
import '../../core/pemindai/saham_bergerak.dart';
import '../../core/seluler/ketepatan_notifikasi.dart';
import '../../core/config/app_config.dart';
import '../../core/seluler/ringkasan_malam.dart';
import '../../data/repositories/providers.dart';
import '../../data/seluler/pengaturan_seluler.dart';
import '../../data/seluler/providers_seluler.dart';
import '../../data/seluler/ringkasan_contoh.dart';
import '../../data/seluler/simpanan_ringkasan.dart';

/// Ambang "mendekati level" yang berlaku (JR7 sampai JR9).
final ambangMendekatiProvider = Provider<double>(
  (ref) =>
      ref.watch(pengaturanSelulerProvider)?.ambangMendekati ?? ambangBawaan,
);

/// Yang ditampilkan Ringkasan malam dan Pengaturan.
class KeadaanNotifikasi {
  /// Membuat keadaan.
  const KeadaanNotifikasi({
    this.induk = false,
    this.bursa = false,
    this.batasBursa = batasGerakBawaan,
    this.bursaGerak = true,
    this.bursaTanda = true,
    this.bursaGugur = false,
    this.tepat = const [],
    this.saklar = const {},
    this.dibisukan = const [],
    this.diizinkan,
    this.izinDitanya = false,
    this.riwayat = const [],
    this.pemeriksaanTerakhir,
    this.dibaca,
    this.jamRingkasan = menitMulaiPeriksa,
  });

  /// Jam ringkasan pilihan, menit sejak tengah malam WIB (JR1).
  final int jamRingkasan;

  /// Saklar induk.
  final bool induk;

  /// MX2 sampai MX5. Notifikasi jam bursa.
  final bool bursa, bursaGerak, bursaTanda, bursaGugur;
  final int batasBursa;
  final List<CatatanTepat> tepat;

  /// Saklar isi.
  final Map<SaklarRingkasan, bool> saklar;

  /// Saham dibisukan.
  final List<String> dibisukan;

  /// Izin sistem; null bila belum diketahui.
  final bool? diizinkan;

  /// Izin sudah pernah ditanyakan.
  final bool izinDitanya;

  /// Ringkasan tersimpan, terbaru dulu.
  final List<RingkasanMalam> riwayat;

  /// Waktu pemeriksaan latar terakhir.
  final DateTime? pemeriksaanTerakhir;

  /// Tanggal ringkasan terakhir yang sudah dibuka.
  final DateTime? dibaca;

  /// Nilai satu saklar.
  bool nyala(SaklarRingkasan s) => saklar[s] ?? s.bawaan;

  /// Banner "Notifikasi mati" (artboard 15).
  bool get izinDitolak => diizinkan == false && (induk || bursa || izinDitanya);

  /// Ada ringkasan yang belum dibuka (titik di lonceng).
  bool get belumDibaca =>
      riwayat.isNotEmpty &&
      (dibaca == null || riwayat.first.tanggal.isAfter(dibaca!));
}

/// Mengatur saklar, izin, jadwal, dan riwayat.
class NotifikasiNotifier extends Notifier<KeadaanNotifikasi> {
  @override
  KeadaanNotifikasi build() {
    ref.watch(pengaturanSelulerProvider);
    ref.watch(cacheJsonProvider);
    return _baca(null);
  }

  PengaturanSeluler? get _p => ref.read(pengaturanSelulerProvider);

  KeadaanNotifikasi _baca(bool? diizinkan) {
    final p = ref.read(pengaturanSelulerProvider);
    return KeadaanNotifikasi(
      induk: p?.ringkasanMalam ?? false,
      bursa: p?.jamBursa ?? false,
      batasBursa: p?.batasBursa ?? batasGerakBawaan,
      bursaGerak: p?.bursaGerak ?? true,
      bursaTanda: p?.bursaTanda ?? true,
      bursaGugur: p?.bursaGugur ?? false,
      tepat: p?.tepatBursa ?? const [],
      saklar: {
        if (p != null)
          for (final s in SaklarRingkasan.values) s: p.saklar(s),
      },
      dibisukan: p?.dibisukan ?? const [],
      diizinkan: diizinkan,
      izinDitanya: p?.izinDitanya ?? false,
      riwayat: _riwayat(),
      pemeriksaanTerakhir: p?.pemeriksaanTerakhir,
      dibaca: p?.ringkasanDibaca,
      jamRingkasan: p?.jamRingkasan ?? menitMulaiPeriksa,
    );
  }

  List<RingkasanMalam> _riwayat() {
    if (ref.read(appConfigProvider).mode == ModeData.sample) {
      return ringkasanContoh;
    }
    final cache = ref.read(cacheJsonProvider);
    final akun = ref.read(authRepositoryProvider).sesiSaatIni?.userId;
    if (cache == null || akun == null) return const [];
    return SimpananRingkasan(cache).daftar(akun);
  }

  void _perbarui([bool? diizinkan]) {
    if (ref.mounted) state = _baca(diizinkan ?? state.diizinkan);
  }

  /// Membaca ulang dari penyimpanan dan sistem (isolate latar menulis di
  /// belakang, izin bisa diubah di pengaturan Android).
  Future<void> muat() async {
    await _p?.muatUlang();
    final izin = await _aman(
      'izin',
      () async => ref.read(pengirimNotifikasiProvider)?.diizinkan(),
    );
    _perbarui(izin);
  }

  Future<T?> _aman<T>(String tahap, Future<T?> Function() kerja) async {
    try {
      return await kerja();
    } on Object catch (e) {
      if (ref.mounted) {
        ref
            .read(berkasSelulerProvider)
            ?.catatan
            .catat(tahap, e, waktu: DateTime.now());
      }
      return null;
    }
  }

  Future<void> _jadwalkan() async {
    final penjadwal = ref.read(penjadwalLatarProvider);
    if (penjadwal == null) return;
    await _aman<void>(
      'jadwal',
      // MN3. Salah satu saklar menyala cukup.
      () => _p?.ringkasanMalam == true || _p?.jamBursa == true
          ? penjadwal.jadwalkan()
          : penjadwal.batalkan(),
    );
  }

  /// Saklar induk: menjadwalkan atau membatalkan pekerjaan.
  Future<void> aturInduk(bool nilai) async {
    await _p?.aturRingkasanMalam(nilai);
    _perbarui();
    await _jadwalkan();
  }

  /// MX2. Saklar jam bursa. Tanpa izin saklar tetap mati.
  Future<void> aturBursa(bool nilai) async {
    if (nilai) {
      final izin = await _aman(
        'izin',
        () async => ref.read(pengirimNotifikasiProvider)?.diizinkan(),
      );
      if (izin == false) {
        _perbarui(false);
        return;
      }
    }
    await _p?.aturJamBursa(nilai);
    _perbarui();
    await _jadwalkan();
  }

  Future<void> aturBatasBursa(int batas) async {
    await _p?.aturBatasBursa(batas);
    _perbarui();
  }

  Future<void> aturBursaGerak(bool nilai) async {
    await _p?.aturBursaGerak(nilai);
    _perbarui();
  }

  Future<void> aturBursaTanda(bool nilai) async {
    await _p?.aturBursaTanda(nilai);
    _perbarui();
  }

  Future<void> aturBursaGugur(bool nilai) async {
    await _p?.aturBursaGugur(nilai);
    _perbarui();
  }

  /// Menyimpan jam ringkasan (JR5).
  Future<void> aturJam(int menit) async {
    await _p?.aturJamRingkasan(menit);
    _perbarui();
  }

  /// Menyimpan ambang "mendekati level" (JR7).
  Future<void> aturAmbang(double persen) async {
    await _p?.aturAmbangMendekati(persen);
    ref.invalidate(ambangMendekatiProvider);
  }

  /// Saklar isi.
  Future<void> aturSaklar(SaklarRingkasan s, bool nilai) async {
    await _p?.aturSaklar(s, nilai);
    _perbarui();
  }

  /// Membisukan atau membunyikan saham.
  Future<void> aturBisu(String kode, {required bool bisu}) async {
    await _p?.aturBisu(kode, bisu: bisu);
    _perbarui();
  }

  bool _memeriksaIzin = false;

  /// Android 13 (API 33) baru punya dialog izin notifikasi.
  static const int _sdkDialogIzin = 33;

  /// Apakah layar penjelasan izin perlu tampil sebelum saklar dinyalakan:
  /// sekali saja, hanya bila belum diizinkan, dan tidak di Android 12 ke bawah.
  /// Versi yang tidak terbaca dianggap 13 ke atas. Null berarti pemeriksaan
  /// lain masih berjalan (ketukan ganda), jadi ketukan ini diabaikan.
  Future<bool?> perluJelaskanIzin() async {
    if (_memeriksaIzin) return null;
    if (state.izinDitanya || state.diizinkan == true) return false;
    _memeriksaIzin = true;
    try {
      final sdk = await _aman(
        'versi android',
        () async => ref.read(sistemHpProvider)?.sdk(),
      );
      return sdk == null || sdk >= _sdkDialogIzin;
    } finally {
      _memeriksaIzin = false;
    }
  }

  /// Penjelasan izin sudah dijawab "Nanti saja".
  Future<void> tundaIzin() async {
    await _p?.catatIzinDitanya();
    _perbarui();
  }

  /// Meminta izin sistem.
  Future<void> mintaIzin() async {
    await _p?.catatIzinDitanya();
    final izin = await _aman(
      'minta izin',
      () async => ref.read(pengirimNotifikasiProvider)?.mintaIzin(),
    );
    _perbarui(izin);
  }

  /// Membuka pengaturan notifikasi Android.
  Future<void> bukaPengaturanIzin() => _aman<void>(
    'pengaturan notifikasi',
    () async => ref.read(pengirimNotifikasiProvider)?.bukaPengaturan(),
  );

  /// Dipanggil setelah masuk: lupakan tanda sesi berakhir dan jadwalkan lagi.
  Future<void> masukSesi() async {
    await _p?.aturSesiBerakhirDiberitahu(false);
    await _jadwalkan();
    await muat();
  }

  /// Menandai ringkasan [tanggal] sudah dibuka.
  Future<void> tandaiDibaca(DateTime tanggal) async {
    final p = _p;
    // Tanpa penyimpanan tandanya tidak bisa berubah: mengganti keadaan di
    // sini hanya membuat layar membangun ulang tanpa henti.
    if (p == null) return;
    if (state.dibaca != null && !tanggal.isAfter(state.dibaca!)) return;
    await p.catatDibaca(tanggal);
    _perbarui();
  }
}

/// Keadaan notifikasi.
final notifikasiProvider =
    NotifierProvider<NotifikasiNotifier, KeadaanNotifikasi>(
      NotifikasiNotifier.new,
    );
