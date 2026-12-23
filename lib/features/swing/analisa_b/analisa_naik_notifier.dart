/// Notifier alur "analisa saham naik tinggi" (17 Des 2026).
///
/// Urutan satu putaran:
///
/// 1. baca sisa kuota simpan hari ini (G5, batas 10) dan kandidat
/// 2. pilih paling banyak 5 saham Big akum. atau sinyal NAIK
///    (`kandidat_naik.dart`) dan TAMPILKAN (keadaan [NaikPilih])
/// 3. pengguna memilih mana yang dianalisa Claude (revisi Ikhsan 18 Des 2026:
///    tidak semuanya langsung dianalisa); tanpa pilihan, tidak ada analisa
/// 4. yang dipilih dianalisa satu per satu TANPA menyimpan (`analisaTahan`,
///    G1-G4, G12-G14)
/// 5. pengguna memilih 0 sampai 5 hasil; 0 berarti semuanya dibuang
/// 6. yang dipilih disimpan satu per satu lewat jalan simpan analisa B
///    (`simpanTahan`: sesi disegarkan, kuota diperiksa ulang, G15, G16)
///
/// Izin tulis: sama dengan analisa otomatis versi B (CLAUDE.md aturan b,
/// PUTUSAN Ikhsan 15 Des 2026 dan 17 Des 2026). Tidak ada tulis lain; hasil yang
/// tidak dipilih tidak pernah dikirim. Hasil ditahan hanya di memori app dan
/// hilang bila app ditutup.
///
/// "Keputusan Claude" (PUTUSAN Ikhsan 23 Des 2026) memakai urutan yang sama;
/// bedanya hanya langkah 2: daftarnya semua saham "perlu keputusan"
/// ([susunAntrean]), tanpa saringan dan tanpa potongan 5. Hasil yang
/// disimpan menggantikan rencana lama lewat G15, jadi sahamnya keluar dari
/// daftar itu. Bukan izin tulis baru.
///
/// Selama putaran, penanda [kunciBatchAnalisaBProvider] terpasang, termasuk
/// pada jeda antar saham dan selama pengguna memilih kandidat, sehingga analisa
/// tunggal tidak menyelip (G4).
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/pemindai/kandidat_naik.dart';
import '../../../core/pemindai/pemindai.dart';
import '../../../core/swing/analisa_b/konstanta_analisa_b.dart';
import '../../../core/swing/analisa_b/penyebab_gagal.dart';
import '../../../core/swing/teks_swing.dart';
import '../../../data/models/swing_analisa.dart';
import '../../../data/models/swing_status.dart';
import '../../../data/repositories/providers_analisa_b.dart';
import '../../ihsg/data_pemindai.dart';
import '../data_swing.dart';
import 'analisa_b_notifier.dart';
import 'hasil_tahan_b.dart';
import 'keadaan_analisa_b.dart';
import 'keadaan_analisa_naik.dart';
import 'kunci_batch_analisa_b.dart';

/// Notifier alur analisa saham naik tinggi.
class AnalisaNaikNotifier extends Notifier<KeadaanAnalisaNaik> {
  int _nomor = 0;
  bool _batal = false;

  @override
  KeadaanAnalisaNaik build() {
    ref.onDispose(() => _batal = true);
    return const NaikSiap();
  }

  /// Benar selama putaran memegang alur analisa (memuat, berjalan, atau
  /// menyimpan).
  bool get sibuk => switch (state) {
    NaikMemuat() || NaikBerjalan() => true,
    NaikHasil(:final fase) => fase == FaseNaik.menyimpan,
    _ => false,
  };

  /// Memulai satu putaran. Hanya dari siap atau tidak-jalan; selain itu
  /// diabaikan.
  Future<void> mulai({ModePutaran mode = ModePutaran.naik}) async {
    final s = state;
    if (s is! NaikSiap && s is! NaikTidakJalan) return;
    // G4: analisa tunggal yang sedang berjalan atau menunggu konfirmasi.
    if (ref.read(analisaBProvider) is! AnalisaBSiap) {
      state = NaikTidakJalan(AlasanNaikTidakJalan.adaAnalisaLain, mode: mode);
      return;
    }
    final nomor = ++_nomor;
    _batal = false;
    state = NaikMemuat(mode: mode);
    _kunci(aktif: true);
    try {
      await _putaran(nomor, mode);
    } finally {
      // Selama memilih kandidat kunci tetap terpasang; dilepas oleh [tutup],
      // [batal], atau akhir analisa.
      if (ref.mounted && nomor == _nomor && state is! NaikPilih) {
        _kunci(aktif: false);
      }
    }
  }

  /// Mencentang atau melepas centang [kode] untuk DIANALISA. Hanya pada
  /// keadaan memilih dan paling banyak [NaikPilih.batasPilih].
  void alihAnalisa(String kode) {
    final s = state;
    if (s is! NaikPilih || !s.item.any((i) => i.kode == kode)) return;
    final baru = {...s.dipilih};
    if (!baru.remove(kode)) {
      if (baru.length >= s.batasPilih) return;
      baru.add(kode);
    }
    state = s.salin(dipilih: baru);
  }

  /// Mencentang semua untuk DIANALISA, atau sebanyak [NaikPilih.batasPilih]
  /// dari atas bila sisa kuota kurang. Bila sudah penuh: melepas semuanya.
  void alihSemua() {
    final s = state;
    if (s is! NaikPilih) return;
    state = s.salin(
      dipilih: s.dipilih.length >= s.batasPilih
          ? const {}
          : {for (final i in s.item.take(s.batasPilih)) i.kode},
    );
  }

  /// Menganalisa kandidat yang dicentang (urut peringkat), tanpa menyimpan.
  /// Tanpa centang: diabaikan (pakai [tutup] untuk tidak menganalisa apa pun).
  Future<void> analisaTerpilih() async {
    final s = state;
    if (s is! NaikPilih || s.dipilih.isEmpty) return;
    if (ref.read(analisaBProvider) is! AnalisaBSiap) return;
    final nomor = ++_nomor;
    _batal = false;
    final terpilih = [
      for (final i in s.item)
        if (s.dipilih.contains(i.kode)) i,
    ];
    state = NaikBerjalan(
      item: terpilih,
      sisaKuota: s.sisaKuota,
      lolosSemua: s.lolosSemua,
      mode: s.mode,
    );
    try {
      await _analisa(nomor, terpilih, s);
    } finally {
      if (ref.mounted && nomor == _nomor) _kunci(aktif: false);
    }
  }

  /// Membatalkan putaran: sedang memuat, memilih, atau menganalisa. Tidak ada
  /// yang disimpan. Tidak berlaku saat menyimpan.
  void batal() {
    final s = state;
    if (s is NaikMemuat || s is NaikPilih) {
      _nomor++;
      state = const NaikSiap();
      _kunci(aktif: false);
    } else if (s is NaikBerjalan) {
      _batal = true;
      state = s.salin(membatalkan: true);
      ref.read(analisaBProvider.notifier).batal();
    }
  }

  /// Mencentang atau melepas centang [kode]. Hanya hasil yang lolos, hanya
  /// pada fase memilih, dan paling banyak [NaikHasil.batasPilih].
  void alih(String kode) {
    final s = state;
    if (s is! NaikHasil || s.fase != FaseNaik.memilih) return;
    final ada = s.item.where((i) => i.kode == kode).firstOrNull;
    if (ada == null || ada.status != StatusItemNaik.lolos) return;
    final baru = {...s.dipilih};
    if (!baru.remove(kode)) {
      if (baru.length >= s.batasPilih) return;
      baru.add(kode);
    }
    state = s.salin(dipilih: baru);
  }

  /// Menutup layar hasil atau pesan dan kembali ke siap. Pada fase memilih ini
  /// berarti membuang semua hasil (0 dipilih). Diabaikan saat sibuk.
  void tutup() {
    if (sibuk) return;
    // Menutup saat memilih kandidat: tidak ada yang dianalisa. Kunci batch
    // yang terpasang sejak memilih dilepas.
    if (state is NaikPilih) _kunci(aktif: false);
    state = const NaikSiap();
  }

  /// Menyimpan hasil yang dicentang satu per satu. Tanpa centang: diabaikan
  /// (pakai [tutup] untuk membuang semuanya).
  Future<void> simpanTerpilih() async {
    final s = state;
    if (s is! NaikHasil || s.fase != FaseNaik.memilih || s.dipilih.isEmpty) {
      return;
    }
    if (ref.read(analisaBProvider) is! AnalisaBSiap) return;
    final nomor = ++_nomor;
    state = s.salin(fase: FaseNaik.menyimpan);
    _kunci(aktif: true);
    try {
      for (final dari in s.item) {
        if (!s.dipilih.contains(dari.kode) || dari.hasil == null) continue;
        final hasil = await ref
            .read(analisaBProvider.notifier)
            .simpanTahan(dari.hasil!);
        if (!ref.mounted || nomor != _nomor) return;
        _ganti(
          dari.kode,
          (i) => i.salin(simpan: _hasilSimpan(dari.kode, hasil)),
        );
      }
      final akhir = state;
      if (akhir is NaikHasil) state = akhir.salin(fase: FaseNaik.selesai);
    } finally {
      if (ref.mounted && nomor == _nomor) _kunci(aktif: false);
    }
  }

  // ---------------------------------------------------------------------

  Future<void> _putaran(int nomor, ModePutaran mode) async {
    bool usang() => !ref.mounted || nomor != _nomor;

    final int terpakai;
    try {
      terpakai = await ref
          .read(analisaBRepositoryProvider)
          .jumlahAnalisaBHariIni();
    } on Object {
      if (!usang()) {
        state = NaikTidakJalan(AlasanNaikTidakJalan.dataGagal, mode: mode);
      }
      return;
    }
    if (usang()) return;
    if (terpakai >= batasHarianAnalisaB) {
      state = NaikTidakJalan(
        AlasanNaikTidakJalan.kuotaPenuh,
        terpakai: terpakai,
        mode: mode,
      );
      return;
    }
    final sisa = batasHarianAnalisaB - terpakai;
    if (mode == ModePutaran.keputusan) {
      await _muatKeputusan(usang, sisa, terpakai);
      return;
    }

    ref.invalidate(barisPemindaiProvider);
    final List<BarisPemindai> semua;
    try {
      semua = await ref.read(barisPemindaiProvider.future);
    } on Object {
      if (!usang()) {
        state = NaikTidakJalan(
          AlasanNaikTidakJalan.dataGagal,
          terpakai: terpakai,
        );
      }
      return;
    }
    if (usang()) return;

    // Saham yang sudah punya analisa B untuk tanggal data ini dilewati. Daftar
    // gagal dibaca: lanjut tanpa pengecualian; G3 tetap menolak di alur analisa.
    final acuan = tanggalDataTerbaru(semua);
    var sudah = <String>{};
    try {
      final daftar = await ref.read(swingDasarProvider.future);
      if (acuan != null) {
        sudah = {
          for (final a in daftar)
            if (ruleVersionCliAnalisaB.contains(a.ruleVersion) &&
                a.tanggal.year == acuan.year &&
                a.tanggal.month == acuan.month &&
                a.tanggal.day == acuan.day)
              a.ticker,
        };
      }
    } on Object {
      sudah = {};
    }
    if (usang()) return;

    final pilihan = pilihKandidatNaik(semua, sudahDianalisa: sudah);
    if (pilihan.kosong) {
      state = NaikTidakJalan(
        AlasanNaikTidakJalan.tidakAdaKandidat,
        pilihan: pilihan,
        terpakai: terpakai,
      );
      return;
    }

    // Hanya tampilkan: tidak ada analisa sebelum pengguna memilih.
    state = NaikPilih(
      item: [for (final b in pilihan.terpilih) ItemNaik(baris: b)],
      dipilih: const {},
      sisaKuota: sisa,
      lolosSemua: pilihan.lolosSemua,
    );
  }

  /// Menampilkan semua saham "perlu keputusan" untuk dipilih.
  Future<void> _muatKeputusan(
    bool Function() usang,
    int sisa,
    int terpakai,
  ) async {
    // Antrean disusun dari hasil baca ini, bukan dari [antreanSwingProvider]
    // sesudah menunggu Pemindai: baca ulang berkala yang gagal di tengahnya
    // akan terbaca sebagai "tidak ada saham".
    final Map<String, SwingStatus> status;
    final List<SwingAnalisa> antrean;
    try {
      final daftar = await ref.read(swingDasarProvider.future);
      status = petaStatusPerId(await ref.read(swingStatusDasarProvider.future));
      antrean = susunAntrean(urutkanSwing(daftar), status);
    } on Object {
      if (!usang()) {
        state = NaikTidakJalan(
          AlasanNaikTidakJalan.dataGagal,
          terpakai: terpakai,
          mode: ModePutaran.keputusan,
        );
      }
      return;
    }
    // Sinyal hanya keterangan tambahan: gagal dibaca berarti "sinyal -".
    var pemindai = const <String, BarisPemindai>{};
    try {
      pemindai = {
        for (final b in await ref.read(barisPemindaiProvider.future)) b.kode: b,
      };
    } on Object {
      pemindai = const {};
    }
    if (usang()) return;

    final item = <String, ItemNaik>{};
    for (final a in antrean) {
      final kode = a.ticker;
      item.putIfAbsent(
        kode,
        () => ItemNaik(
          baris: pemindai[kode] ?? BarisPemindai(kode: kode),
          sebab: _sebab(a, status[a.id]),
        ),
      );
    }
    if (item.isEmpty) {
      state = NaikTidakJalan(
        AlasanNaikTidakJalan.tidakAdaKandidat,
        terpakai: terpakai,
        mode: ModePutaran.keputusan,
      );
      return;
    }
    final urut = item.keys.toList()..sort();
    state = NaikPilih(
      item: [for (final k in urut) item[k]!],
      dipilih: const {},
      sisaKuota: sisa,
      lolosSemua: urut.length,
      mode: ModePutaran.keputusan,
    );
  }

  static String _sebab(SwingAnalisa a, SwingStatus? s) => [
    'Analisa ${tanggalPendek(a.tanggal)}',
    ?s?.status.nama,
    ?s?.keputusan?.label.nama,
    if (s?.hariMenungguKeputusan case final h?)
      'sisa ${SwingStatus.batasHariKeputusan - h} hari bursa',
  ].join(' · ');

  /// Menganalisa [daftar] satu per satu tanpa menyimpan, lalu menampilkan
  /// hasil untuk dipilih.
  Future<void> _analisa(
    int nomor,
    List<ItemNaik> daftar,
    NaikPilih asal,
  ) async {
    bool usang() => !ref.mounted || nomor != _nomor;
    for (final dari in daftar) {
      if (_batal) break;
      _ganti(dari.kode, (i) => i.salin(status: StatusItemNaik.berjalan));
      final h = await ref
          .read(analisaBProvider.notifier)
          .analisaTahan(dari.kode);
      if (usang()) return;
      _ganti(dari.kode, (i) => _setelahAnalisa(i, h));
    }
    if (usang()) return;
    if (_batal) {
      state = const NaikSiap();
      return;
    }
    final akhir = state;
    if (akhir is NaikBerjalan) {
      state = NaikHasil(
        item: akhir.item,
        dipilih: const {},
        sisaKuota: asal.sisaKuota,
        lolosSemua: asal.lolosSemua,
        mode: asal.mode,
      );
    }
  }

  ItemNaik _setelahAnalisa(ItemNaik i, HasilTahanB h) => switch (h) {
    TahanLolos() => i.salin(status: StatusItemNaik.lolos, hasil: h),
    TahanTidakLolos(:final keadaan) => i.salin(
      status: keadaan is AnalisaBDitolak
          ? StatusItemNaik.ditolak
          : StatusItemNaik.gagal,
      alasan: keadaan,
    ),
    TahanBatal() when _batal => i.salin(status: StatusItemNaik.batal),
    TahanBatal() => i.salin(
      status: StatusItemNaik.gagal,
      alasan: AnalisaBGagal(
        ticker: i.kode,
        penyebab: PenyebabGagal.periksa,
        rincian: 'Analisa tidak dijalankan: ada analisa lain yang berjalan.',
        tanpaHasil: GagalTanpaHasilB.aplikasi,
      ),
    ),
  };

  /// [AnalisaBSiap] dari `simpanTahan` berarti tidak dijalankan atau dibatalkan;
  /// untuk layar itu disebut gagal supaya tidak terbaca "tersimpan".
  KeadaanAnalisaB _hasilSimpan(String kode, KeadaanAnalisaB hasil) =>
      hasil is AnalisaBSiap
      ? AnalisaBGagal(
          ticker: kode,
          penyebab: PenyebabGagal.periksa,
          rincian: 'Penyimpanan tidak dijalankan: ada analisa lain berjalan.',
          tanpaHasil: GagalTanpaHasilB.aplikasi,
        )
      : hasil;

  /// Mengganti satu item pada keadaan berjalan atau hasil.
  void _ganti(String kode, ItemNaik Function(ItemNaik) ubah) {
    List<ItemNaik> peta(List<ItemNaik> d) => [
      for (final i in d) i.kode == kode ? ubah(i) : i,
    ];
    final s = state;
    if (s is NaikBerjalan) {
      state = s.salin(item: peta(s.item));
    } else if (s is NaikHasil) {
      state = s.salin(item: peta(s.item));
    }
  }

  void _kunci({required bool aktif}) =>
      ref.read(kunciBatchAnalisaBProvider.notifier).atur(aktif: aktif);
}

/// Notifier analisa saham naik tinggi. Satu instance untuk seluruh app.
final analisaNaikProvider =
    NotifierProvider<AnalisaNaikNotifier, KeadaanAnalisaNaik>(
      AnalisaNaikNotifier.new,
    );
