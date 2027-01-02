/// Notifier alur analisa swing otomatis versi B (desktop). B5, bagian alur.
///
/// Urutan satu jalan (prompt B5 butir 2; batasan G1-G16):
///
/// 1. G6 segarkan sesi -> G1/G2 tanggal acuan -> G3 sudah ada -> G5 kuota
/// 2. susun prompt -> jalankan `claude` -> G13 baca keluaran
/// 3. G14 validasi isi -> cek batal
/// 4. G6 segarkan sesi lagi -> simpan (G15) -> baca ulang daftar (G16)
///
/// Kunci global G4: satu analisa untuk seluruh app. Dijaga DI SINI (keadaan
/// diganti secara sinkron sebelum `await` pertama), bukan hanya di tombol.
/// Kunci baru lepas setelah alur benar-benar berhenti, termasuk setelah
/// pembatalan.
///
/// Pembatalan G12: [TokenBatalClaude] diperiksa setelah setiap `await` dan
/// sekali lagi di dalam repositori tepat sebelum insert. Hasil yang sudah
/// dibatalkan tidak pernah disimpan.
///
/// USULAN (jawaban bawaan laporan-b0, belum disetujui Ikhsan): 1 tanggal acuan
/// = bar terakhir saham itu, basi lewat `acuanHariBursa` dengan `ref_date`;
/// 8 broker 7D agregasi baru; 9 ML tidak ada -> "-" dan lanjut; 14 boleh
/// sebelum 20.00 WIB bila bar hari itu sudah ada.
library;

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/swing/analisa_b/baca_keluaran.dart';
import '../../../core/swing/analisa_b/hari_wib.dart';
import '../../../core/swing/analisa_b/indikator_analisa_b.dart';
import '../../../core/swing/analisa_b/konstanta_analisa_b.dart';
import '../../../core/swing/analisa_b/lingkungan_claude.dart'
    show awalanEnvDibuang;
import '../../../core/swing/analisa_b/penjalan_claude.dart';
import '../../../core/swing/analisa_b/penyebab_gagal.dart';
import '../../../core/swing/analisa_b/penyusun_prompt.dart';
import '../../../core/swing/analisa_b/tanggal_acuan.dart';
import '../../../core/swing/analisa_b/validasi_hasil.dart';
import '../../../data/analisa_b/penyedia_aset_analisa_b.dart';
import '../../../data/analisa_b/providers_penjalan_claude.dart';
import '../../../data/models/price_bar.dart';
import '../../../data/models/swing_analisa.dart';
import '../../../data/repositories/analisa_b_repository.dart';
import '../../../data/repositories/providers.dart';
import '../../../data/repositories/providers_analisa_b.dart';
import '../../utama/data_utama.dart';
import '../data_swing.dart';
import 'data_berita_b.dart';
import 'data_pendukung_analisa_b.dart';
import 'hasil_tahan_b.dart';
import 'jam_analisa_b.dart';
import 'keadaan_analisa_b.dart';
import 'kunci_batch_analisa_b.dart';
import 'pemetaan_data_analisa_b.dart';
import 'pemetaan_teknikal_b.dart';
import 'saklar_analisa_b.dart';

// Tetap diekspor dari sini supaya impor lama (dan tes) tidak berubah.
export 'saklar_analisa_b.dart';

export 'data_pendukung_analisa_b.dart' show jumlahBarAmbilAnalisaB;

/// Selang pembaruan penghitung detik pada tampilan berjalan.
const Duration selangDetikAnalisaB = Duration(seconds: 1);

/// Selang pemeriksaan pergantian hari WIB dan pembacaan ulang jumlah yang
/// gagal.
const Duration selangPeriksaHariAnalisaB = Duration(minutes: 1);

/// Awal hari WIB berjalan (G5); berganti sendiri lewat tengah malam. Diperiksa
/// berkala, bukan sekali pada tengah malam, supaya tetap benar sesudah
/// komputer tidur.
final hariWibAnalisaBProvider = Provider<DateTime>((ref) {
  final jam = ref.watch(jamAnalisaBProvider);
  final hari = awalHariWib(jam.sekarang());
  ref.onDispose(
    jam.ulangi(selangPeriksaHariAnalisaB, () {
      if (awalHariWib(jam.sekarang()) != hari) ref.invalidateSelf();
    }),
  );
  return hari;
});

/// Jumlah analisa B milik pengguna yang sudah dibuat hari ini (WIB), untuk
/// panel "Permintaan hari ini (n dari 5)". Dibaca ulang setelah tiap alur
/// berakhir, saat hari WIB berganti, dan berkala selama pembacaan gagal.
/// Untuk ditampilkan pakai [terpakaiAnalisaBHariIniProvider].
final jumlahAnalisaBHariIniProvider = FutureProvider<int>((ref) async {
  ref.watch(hariWibAnalisaBProvider);
  final jam = ref.watch(jamAnalisaBProvider);
  final repo = ref.watch(analisaBRepositoryProvider);
  try {
    return await repo.jumlahAnalisaBHariIni();
  } on Object {
    if (ref.mounted) {
      ref.onDispose(jam.ulangi(selangPeriksaHariAnalisaB, ref.invalidateSelf));
    }
    rethrow;
  }
}, retry: (_, _) => null);

/// Jumlah hari ini yang boleh ditampilkan; null (ditulis "-", aturan d) bila
/// belum terbaca, gagal dibaca, atau yang tersimpan masih angka hari lain.
final terpakaiAnalisaBHariIniProvider = Provider<int?>((ref) {
  final jumlah = ref.watch(jumlahAnalisaBHariIniProvider);
  return jumlah.hasError || jumlah.isReloading ? null : jumlah.value;
});

/// Notifier alur analisa B.
class AnalisaBNotifier extends Notifier<KeadaanAnalisaB> {
  TokenBatalClaude? _token;
  int _nomorJalan = 0;

  /// Diisi alur mode tahan saat hasil lolos validasi; dibaca [analisaTahan].
  TahanLolos? _tahan;
  void Function()? _hentiPencacah;

  @override
  KeadaanAnalisaB build() {
    ref.onDispose(() {
      // Penutupan provider (mis. app ditutup): hentikan pencacah dan batalkan
      // jalan yang masih ada supaya tidak ada hasil yang disimpan sesudahnya.
      _hentiPencacah?.call();
      _hentiPencacah = null;
      _token?.batal();
    });
    return const AnalisaBSiap();
  }

  /// Benar bila kunci global G4 terpasang (ada konfirmasi atau jalan aktif).
  bool get terkunci => state is AnalisaBBerjalan;

  // ---------------------------------------------------------------------
  // Metode publik untuk tampilan dan cangkang.
  // ---------------------------------------------------------------------

  /// Mengajukan analisa [ticker]: menampilkan dialog konfirmasi. Hanya dari
  /// keadaan siap, selesai, gagal, atau ditolak; selain itu (konfirmasi lain
  /// terbuka atau sedang berjalan) diabaikan di sini (G4).
  Future<void> ajukan(String ticker) async {
    // G4: diperiksa dan dipasang secara sinkron, sebelum await. Putaran analisa
    // saham naik tinggi memegang alur sampai selesai.
    if (ref.read(kunciBatchAnalisaBProvider)) return;
    if (!_boleh(dariKonfirmasi: false)) return;
    final kode = ticker.trim().toUpperCase();
    if (kode.isEmpty) return;
    state = AnalisaBKonfirmasi(kode);
    int? terpakai;
    try {
      terpakai = await ref
          .read(analisaBRepositoryProvider)
          .jumlahAnalisaBHariIni();
    } on Object {
      // Hanya info tambahan di dialog; null ditampilkan "-".
      terpakai = null;
    }
    if (!ref.mounted) return;
    final s = state;
    if (s is AnalisaBKonfirmasi && s.ticker == kode) {
      state = AnalisaBKonfirmasi(kode, terpakaiHariIni: terpakai);
    }
  }

  /// Menutup dialog konfirmasi tanpa menjalankan apa pun.
  void batalkanKonfirmasi() {
    if (state is AnalisaBKonfirmasi) state = const AnalisaBSiap();
  }

  /// Pengguna menyetujui dialog: menjalankan alur untuk saham pada keadaan
  /// konfirmasi. Diabaikan bila keadaan bukan konfirmasi (klik ganda; G4).
  Future<void> konfirmasi() async {
    final s = state;
    if (s is! AnalisaBKonfirmasi) return;
    await _jalankan(s.ticker);
  }

  /// Menjalankan alur untuk [ticker] tanpa dialog (mis. dari tes atau dari
  /// jalur yang sudah punya konfirmasinya sendiri). Diabaikan bila sedang
  /// berjalan, atau dialog konfirmasi untuk saham lain terbuka (G4).
  Future<void> mulai(String ticker) async {
    final kode = ticker.trim().toUpperCase();
    final s = state;
    if (ref.read(kunciBatchAnalisaBProvider)) return;
    if (s is AnalisaBKonfirmasi && s.ticker != kode) return;
    if (!_boleh(dariKonfirmasi: true)) return;
    if (kode.isEmpty) return;
    await _jalankan(kode);
  }

  /// Menganalisa [ticker] sampai lolos pemeriksaan (G14) TANPA menyimpan.
  /// Dipakai analisa saham naik tinggi: hasil ditahan dulu, lalu pengguna
  /// memilih yang disimpan lewat [simpanTahan]. Penjaga G1-G5, kunci G4,
  /// pembatalan G12, dan validasi G14 sama dengan analisa tunggal. Sesudah
  /// selesai keadaan kembali ke siap; hasilnya ada pada nilai kembalian.
  Future<HasilTahanB> analisaTahan(String ticker) async {
    final kode = ticker.trim().toUpperCase();
    if (kode.isEmpty || !_boleh(dariKonfirmasi: false)) {
      return const TahanBatal();
    }
    _tahan = null;
    final akhir = await _jalankan(kode, tahan: true);
    final hasil = _tahan;
    _tahan = null;
    if (hasil != null) return hasil;
    if (akhir is AnalisaBGagal || akhir is AnalisaBDitolak) {
      return TahanTidakLolos(akhir);
    }
    return const TahanBatal();
  }

  /// Menyimpan hasil yang ditahan [hasil] lewat jalan simpan yang sama dengan
  /// analisa tunggal (G6 segarkan sesi, G15 menggantikan, G16 baca ulang).
  /// Kuota harian (G5) diperiksa ulang tepat sebelum menyimpan. Kembali:
  /// [AnalisaBSelesai], [AnalisaBGagal], atau [AnalisaBDitolak]; [AnalisaBSiap]
  /// berarti dibatalkan dan tidak tersimpan. Keadaan notifier kembali ke siap.
  Future<KeadaanAnalisaB> simpanTahan(TahanLolos hasil) async {
    if (!_boleh(dariKonfirmasi: false)) return const AnalisaBSiap();
    return _jalankan(hasil.ticker, simpan: hasil);
  }

  /// Membatalkan jalan aktif (G12). Hasil yang sudah dibatalkan tidak pernah
  /// disimpan. Keadaan tetap berjalan (dengan `membatalkan` true) sampai alur
  /// berhenti, lalu kembali ke siap.
  void batal() {
    final s = state;
    if (s is! AnalisaBBerjalan) return;
    _token?.batal();
    state = s.salin(membatalkan: true);
  }

  /// Menutup tampilan selesai, gagal, atau ditolak dan kembali ke siap.
  /// Diabaikan saat berjalan.
  void tutup() {
    if (state is AnalisaBBerjalan) return;
    state = const AnalisaBSiap();
  }

  /// Dipanggil saat app ditutup (G12): membatalkan jalan aktif lalu meminta
  /// penjalan membunuh proses `claude`. Aman dipanggil tanpa jalan aktif.
  Future<void> hentikanSemua() async {
    _token?.batal();
    await ref.read(penjalanClaudeProvider).hentikanSemua();
  }

  // ---------------------------------------------------------------------
  // Alur.
  // ---------------------------------------------------------------------

  bool _boleh({required bool dariKonfirmasi}) => switch (state) {
    AnalisaBSiap() ||
    AnalisaBSelesai() ||
    AnalisaBGagal() ||
    AnalisaBDitolak() => true,
    AnalisaBKonfirmasi() => dariKonfirmasi,
    AnalisaBBerjalan() => false,
  };

  /// Menjalankan satu alur. [tahan]: berhenti sesudah validasi (hasil ke
  /// [_tahan]). [simpan]: hanya tahap simpan untuk hasil yang ditahan. Kembali
  /// keadaan akhir; pada mode [tahan] dan [simpan] notifier sendiri kembali ke
  /// siap (tampilan batch yang menampilkan hasilnya).
  Future<KeadaanAnalisaB> _jalankan(
    String ticker, {
    bool tahan = false,
    TahanLolos? simpan,
  }) async {
    // G4: keadaan berjalan dipasang SEBELUM await pertama.
    final token = TokenBatalClaude();
    final nomor = ++_nomorJalan;
    _token = token;
    final jam = ref.read(jamAnalisaBProvider);
    final mulai = jam.sekarang();
    state = AnalisaBBerjalan(
      ticker: ticker,
      tahap: simpan == null ? TahapAnalisaB.ambilData : TahapAnalisaB.simpan,
      detik: 0,
    );
    _hentiPencacah?.call();
    _hentiPencacah = jam.ulangi(selangDetikAnalisaB, () {
      if (nomor != _nomorJalan) return;
      final s = state;
      if (s is! AnalisaBBerjalan) return;
      final detik = jam.sekarang().difference(mulai).inSeconds;
      if (detik != s.detik) state = s.salin(detik: detik);
    });

    KeadaanAnalisaB akhir;
    try {
      akhir = simpan != null
          ? await _simpanDanBacaUlang(
              ticker,
              simpan.tanggal,
              simpan.rencana,
              token,
              jam,
              mulai,
              periksaKuota: true,
            )
          : await _alur(ticker, token, jam, mulai, tahan: tahan);
    } on _Henti catch (h) {
      akhir = h.keadaan ?? const AnalisaBSiap();
    } on Object catch (e) {
      akhir = AnalisaBGagal(
        ticker: ticker,
        penyebab: PenyebabGagal.periksa,
        rincian: 'Galat tak terduga (${e.runtimeType}).',
        tanpaHasil: GagalTanpaHasilB.aplikasi,
      );
    }
    _hentiPencacah?.call();
    _hentiPencacah = null;
    if (!ref.mounted || nomor != _nomorJalan) return const AnalisaBSiap();
    _token = null;
    // G12: jalan yang dibatalkan kembali ke siap. Pengecualian: analisa yang
    // sudah terkirim ke database tetap ditampilkan, terbaca ulang atau belum
    // (pembatalan sesudah insert tidak membatalkan apa pun).
    final terkirim =
        akhir is AnalisaBSelesai ||
        (akhir is AnalisaBGagal && akhir.sudahDikirim);
    final tampil = (token.dibatalkan && !terkirim)
        ? const AnalisaBSiap()
        : akhir;
    // Mode batch: hasil tampil di layar batch, bukan di lapisan analisa tunggal.
    state = (tahan || simpan != null) ? const AnalisaBSiap() : tampil;
    ref.invalidate(jumlahAnalisaBHariIniProvider);
    return tampil;
  }

  void _tahap(TahapAnalisaB t) {
    final s = state;
    if (s is AnalisaBBerjalan) state = s.salin(tahap: t);
  }

  /// Berhenti bila jalan sudah dibatalkan atau notifier sudah dibuang.
  void _periksaBatal(TokenBatalClaude token) {
    if (token.dibatalkan || !ref.mounted) throw const _Henti(null);
  }

  Never _gagal(
    String ticker,
    PenyebabGagal penyebab,
    String rincian, {
    GalatSimpanAnalisaB? galatSimpan,
    bool sudahDikirim = false,
    GagalTanpaHasilB? tanpaHasil,
  }) => throw _Henti(
    AnalisaBGagal(
      ticker: ticker,
      penyebab: penyebab,
      rincian: rincian,
      galatSimpan: galatSimpan,
      sudahDikirim: sudahDikirim,
      tanpaHasil: tanpaHasil,
    ),
  );

  Future<KeadaanAnalisaB> _alur(
    String ticker,
    TokenBatalClaude token,
    JamAnalisaB jam,
    DateTime mulai, {
    bool tahan = false,
  }) async {
    final auth = ref.read(authRepositoryProvider);
    final repoB = ref.read(analisaBRepositoryProvider);

    // G7: kunci API di environment Windows. USULAN: ditolak sebelum apa pun
    // (lebih ketat dari G7 yang hanya membuang variabelnya dari proses anak
    // dan memberi peringatan), karena tujuh penyebab artboard memuat "kunci".
    if (ref.read(peringatanEnvTerlarangProvider)) {
      _gagal(
        ticker,
        PenyebabGagal.kunci,
        'Variabel lingkungan berawalan $awalanEnvDibuang terdeteksi.',
      );
    }

    // ---- Tahap 1: ambil data -------------------------------------------
    // G6: sesi disegarkan sebelum mulai.
    if (await auth.segarkanSesi() == null) {
      _gagal(
        ticker,
        PenyebabGagal.login,
        'Sesi login tidak bisa disegarkan (belum masuk atau koneksi '
        'bermasalah).',
      );
    }
    _periksaBatal(token);

    // Kesegaran: ref_date server, dibaca ulang supaya tidak memakai cache.
    ref.invalidate(kesegaranProvider(ticker));
    DateTime? refDate;
    var refTerpercaya = false;
    try {
      refDate = (await ref.read(kesegaranProvider(ticker).future))?.refDate;
      refTerpercaya = refDate != null;
    } on Object {
      // Tanpa ref_date, basi diputuskan dari jam (hariBursaSeharusnya).
    }
    _periksaBatal(token);

    final List<BarHargaB> bar;
    final List<PriceBar> mentah;
    try {
      mentah = await ref
          .read(hargaRepositoryProvider)
          .bar(ticker, jumlah: jumlahBarAmbilAnalisaB);
      bar = petaBarKeBarB(mentah);
    } on Object catch (e) {
      _gagal(
        ticker,
        PenyebabGagal.periksa,
        'Gagal membaca harga (${e.runtimeType}).',
        tanpaHasil: GagalTanpaHasilB.aplikasi,
      );
    }
    _periksaBatal(token);

    // G1, G2: tanggal acuan = bar terakhir saham itu. Bar tanpa harga sudah
    // disingkirkan di petaBarKeBarB.
    final acuan = tentukanTanggalAcuan(
      tanggalBar: [for (final b in bar) b.tanggal],
      sekarang: jam.sekarang(),
      refDate: refDate,
      refTerpercaya: refTerpercaya,
    );
    if (acuan is TanggalAcuanDitolak) {
      _gagal(
        ticker,
        acuan.penyebab,
        acuan.rincian,
        tanpaHasil: acuan.alasan == AlasanTolakAcuan.basi
            ? null
            : GagalTanpaHasilB.dataKurang,
      );
    }
    final tanggal = (acuan as TanggalAcuanSiap).tanggal;

    // G3: sudah ada analisa B untuk saham dan tanggal ini; Claude tidak
    // dipanggil.
    final bool sudahAda;
    try {
      sudahAda = await repoB.adaAnalisaB(ticker, tanggal);
    } on Object catch (e) {
      _gagal(
        ticker,
        PenyebabGagal.periksa,
        'Gagal memeriksa analisa yang sudah ada (${e.runtimeType}).',
        tanpaHasil: GagalTanpaHasilB.aplikasi,
      );
    }
    _periksaBatal(token);
    if (sudahAda) return _ditolakSudahAda(ticker, tanggal);

    // G5: batas harian (hari WIB). Yang gagal tidak pernah tersimpan, jadi
    // tidak terhitung.
    final int terpakai;
    try {
      terpakai = await repoB.jumlahAnalisaBHariIni();
    } on Object catch (e) {
      _gagal(
        ticker,
        PenyebabGagal.periksa,
        'Gagal membaca jumlah analisa hari ini (${e.runtimeType}).',
        tanpaHasil: GagalTanpaHasilB.aplikasi,
      );
    }
    _periksaBatal(token);
    if (terpakai >= batasHarianAnalisaB) {
      return AnalisaBDitolak(
        ticker: ticker,
        alasan: AlasanDitolakAnalisaB.kuotaPenuh,
        tanggalAcuan: tanggal,
        terpakaiHariIni: terpakai,
        batas: batasHarianAnalisaB,
      );
    }

    // ML dan broker: pendukung. Gagal atau tidak ada -> "-" dan lanjut.
    final ml = await _ambilMl(ticker, tanggal);
    _periksaBatal(token);
    final broker = await _ambilBroker(ticker, tanggal);
    _periksaBatal(token);
    final berita = ref.read(sertakanBeritaAnalisaBProvider)
        ? await bacaBeritaAnalisaB(ref, ticker, tanggal)
        : null;
    _periksaBatal(token);

    // ---- Tahap 2: analisa ----------------------------------------------
    _tahap(TahapAnalisaB.analisa);
    final indikator = hitungIndikatorAnalisaB(bar);
    final prompt = susunPromptB(
      DataPromptB(
        kode: ticker,
        bar: bar,
        ml: ml,
        broker: broker,
        teknikal: ref.read(sertakanTeknikalAnalisaBProvider)
            ? teknikalAnalisaB(ticker, mentah, tanggal)
            : null,
        berita: berita,
        denganGap: ref.read(sertakanGapAnalisaBProvider),
      ),
    );
    final penyedia = ref.read(penyediaAsetAnalisaBProvider);
    final String teksSistem;
    final String teksSkema;
    try {
      teksSistem = await penyedia(pathAsetSistemAnalisaB);
      teksSkema = await penyedia(pathAsetSkemaAnalisaB);
    } on Object catch (e) {
      _gagal(
        ticker,
        PenyebabGagal.periksa,
        'Aset prompt gagal dibaca (${e.runtimeType}).',
        tanpaHasil: GagalTanpaHasilB.aplikasi,
      );
    }
    _periksaBatal(token);

    final hasilMentah = await ref
        .read(penjalanClaudeProvider)
        .jalankan(
          PermintaanClaude(
            prompt: prompt,
            teksSistem: teksSistem,
            teksSkema: teksSkema,
            batasWaktu: batasWaktuAnalisaB,
            token: token,
            // G13: structured_output kosong pada jalan normal diulang SEKALI.
            perluUlang: (stdout) {
              final h = bacaKeluaranClaude(kodeKeluar: 0, stdout: stdout);
              return h is KeluaranGagal && h.bolehUlang;
            },
          ),
        );
    _periksaBatal(token);
    if (hasilMentah.dibatalkan) throw const _Henti(null);
    switch (hasilMentah.akhir) {
      case AkhirJalanClaude.tidakAda:
        _gagal(
          ticker,
          PenyebabGagal.tidakada,
          hasilMentah.galat ?? 'claude.exe tidak ditemukan.',
        );
      case AkhirJalanClaude.gagalMulai:
        // USULAN: proses gagal dimulai bukan "tidak ada"; dipetakan ke periksa.
        _gagal(
          ticker,
          PenyebabGagal.periksa,
          hasilMentah.galat ?? 'Proses claude gagal dimulai.',
          tanpaHasil: GagalTanpaHasilB.aplikasi,
        );
      case AkhirJalanClaude.waktuHabis:
        _gagal(
          ticker,
          PenyebabGagal.waktu,
          'Melewati ${batasWaktuAnalisaB.inMinutes} menit.',
        );
      case AkhirJalanClaude.dibatalkan:
        throw const _Henti(null);
      case AkhirJalanClaude.selesai:
        break;
    }

    // G13: baca keluaran.
    final keluaran = bacaKeluaranClaude(
      kodeKeluar: hasilMentah.kodeKeluar ?? -1,
      stdout: hasilMentah.stdout,
      stderr: hasilMentah.stderr,
    );
    if (keluaran is KeluaranGagal) {
      _gagal(ticker, keluaran.penyebab, keluaran.rincian);
    }
    final sukses = keluaran as KeluaranSukses;

    // ---- Tahap 3: periksa ----------------------------------------------
    _tahap(TahapAnalisaB.periksa);
    // G14, termasuk cek arah MA20 (PUTUSAN Ikhsan 16 Des 2026).
    final ringkasan = indikator.acuan;
    final validasi = validasiHasilB(
      sukses.structuredOutput,
      tutupAcuan: ringkasan.tutup,
      ma20: ringkasan.ma20,
      ma20LimaBarSebelumnya: ringkasan.ma20LimaBarSebelumnya,
      ambangSidewaysMa20: ambangSidewaysMa20AnalisaB,
    );
    if (validasi is ValidasiGagal) {
      _gagal(
        ticker,
        PenyebabGagal.periksa,
        validasi.alasan.map((a) => a.teks).join(' '),
      );
    }
    final rencana = (validasi as ValidasiLolos).rencana;
    _periksaBatal(token);

    // Mode tahan: hasil lolos validasi ditahan, belum ada yang dikirim.
    if (tahan) {
      _tahan = TahanLolos(
        ticker: ticker,
        tanggal: tanggal,
        rencana: rencana,
        durasi: jam.sekarang().difference(mulai),
      );
      return const AnalisaBSiap();
    }
    return _simpanDanBacaUlang(ticker, tanggal, rencana, token, jam, mulai);
  }

  /// Tahap 4 (simpan) dan G16 (baca ulang). Dipakai analisa tunggal dan
  /// [simpanTahan]. Hanya menerima rencana yang sudah lolos validasi.
  Future<KeadaanAnalisaB> _simpanDanBacaUlang(
    String ticker,
    DateTime tanggal,
    RencanaAnalisaB rencana,
    TokenBatalClaude token,
    JamAnalisaB jam,
    DateTime mulai, {
    bool periksaKuota = false,
  }) async {
    final auth = ref.read(authRepositoryProvider);
    final repoB = ref.read(analisaBRepositoryProvider);

    // Hasil yang ditahan bisa tersimpan beberapa menit sesudah dianalisa:
    // kuota harian (G5) diperiksa ulang tepat sebelum menyimpan.
    if (periksaKuota) {
      final int terpakai;
      try {
        terpakai = await repoB.jumlahAnalisaBHariIni();
      } on Object catch (e) {
        _gagal(
          ticker,
          PenyebabGagal.periksa,
          'Gagal membaca jumlah analisa hari ini (${e.runtimeType}).',
          tanpaHasil: GagalTanpaHasilB.aplikasi,
        );
      }
      _periksaBatal(token);
      if (terpakai >= batasHarianAnalisaB) {
        return AnalisaBDitolak(
          ticker: ticker,
          alasan: AlasanDitolakAnalisaB.kuotaPenuh,
          tanggalAcuan: tanggal,
          terpakaiHariIni: terpakai,
          batas: batasHarianAnalisaB,
        );
      }
    }

    // ---- Tahap 4: simpan -----------------------------------------------
    _tahap(TahapAnalisaB.simpan);
    // G6: sesi disegarkan sekali lagi tepat sebelum insert.
    if (await auth.segarkanSesi() == null) {
      _gagal(
        ticker,
        PenyebabGagal.login,
        'Sesi login tidak valid saat akan menyimpan.',
      );
    }
    // G12: hasil yang sudah dibatalkan tidak pernah disimpan.
    _periksaBatal(token);

    final HasilSimpanAnalisaB hasilSimpan;
    try {
      // G15: menggantikan_id diisi repositori dari analisaTerakhir.
      // G12: repositori masih membaca menggantikan_id lewat jaringan, jadi
      // token diperiksa lagi di sana tepat sebelum insert.
      hasilSimpan = await repoB.simpanAnalisaB(
        _untukSimpan(ticker, tanggal, rencana),
        dibatalkan: () => token.dibatalkan,
      );
    } on SimpanAnalisaBDibatalkan {
      throw const _Henti(null);
    } on SudahAdaAnalisaB {
      // 23505: seperti G3, bukan galat umum.
      return _ditolakSudahAda(ticker, tanggal);
    } on IzinBelumTerpasangAnalisaB catch (g) {
      // 42501.
      _gagal(ticker, PenyebabGagal.periksa, g.pesan, galatSimpan: g);
    } on GalatSimpanAnalisaB catch (g) {
      _gagal(ticker, PenyebabGagal.periksa, g.pesan, galatSimpan: g);
    }

    // G16: satu sumber kebenaran. Baca ulang daftar dari Supabase dan
    // konfirmasi baris baru ada; objek lokal tidak pernah ditampilkan.
    final List<SwingAnalisa> daftar;
    try {
      daftar = await _bacaUlangDaftar(ticker);
    } on Object catch (e) {
      _gagal(
        ticker,
        PenyebabGagal.periksa,
        'Analisa sudah dikirim ke database, tetapi daftar gagal dibaca ulang '
        '(${e.runtimeType}).',
        sudahDikirim: true,
      );
    }
    final baru = _cari(daftar, ticker, tanggal, const {ruleVersionAnalisaB});
    if (baru == null) {
      _gagal(
        ticker,
        PenyebabGagal.periksa,
        'Analisa sudah dikirim ke database, tetapi barisnya belum terbaca '
        'ulang. Muat ulang daftar analisa untuk memastikan.',
        sudahDikirim: true,
      );
    }
    final idLama = hasilSimpan.menggantikanId;
    final lama = idLama == null
        ? null
        : daftar.where((a) => a.id == idLama).firstOrNull;
    return AnalisaBSelesai(
      ticker: ticker,
      baru: baru,
      lama: lama,
      durasi: jam.sekarang().difference(mulai),
    );
  }

  Future<KeadaanAnalisaB> _ditolakSudahAda(
    String ticker,
    DateTime tanggal,
  ) async {
    SwingAnalisa? ada;
    try {
      ada = _cari(
        await _bacaUlangDaftar(ticker),
        ticker,
        tanggal,
        ruleVersionCliAnalisaB,
      );
    } on Object {
      ada = null;
    }
    return AnalisaBDitolak(
      ticker: ticker,
      alasan: AlasanDitolakAnalisaB.sudahAda,
      tanggalAcuan: tanggal,
      analisaAda: ada,
    );
  }

  /// Membaca ulang daftar dari Supabase (G16) lewat provider yang dipakai
  /// tampilan, sehingga tampilan ikut segar. Status juga dimuat ulang tetapi
  /// kegagalannya tidak menggagalkan alur.
  Future<List<SwingAnalisa>> _bacaUlangDaftar(String ticker) async {
    ref.invalidate(swingDasarProvider);
    ref.invalidate(swingStatusDasarProvider);
    final daftar = await ref.read(swingDasarProvider.future);
    try {
      await ref.read(swingStatusDasarProvider.future);
    } on Object {
      // Status dibaca tampilan sendiri; tidak relevan untuk keberhasilan simpan.
    }
    return daftar;
  }

  static SwingAnalisa? _cari(
    List<SwingAnalisa> daftar,
    String ticker,
    DateTime tanggal,
    Set<String> versi,
  ) {
    for (final a in daftar) {
      if (a.ticker == ticker &&
          versi.contains(a.ruleVersion) &&
          a.tanggal.year == tanggal.year &&
          a.tanggal.month == tanggal.month &&
          a.tanggal.day == tanggal.day) {
        return a;
      }
    }
    return null;
  }

  Future<PrediksiMlB?> _ambilMl(String ticker, DateTime tanggal) async {
    try {
      return await bacaMlAnalisaB(ref, ticker, tanggal);
    } on Object {
      // ML pendukung minor (USULAN jawaban 9): "-" dan lanjut.
      return null;
    }
  }

  Future<RingkasanBrokerB?> _ambilBroker(
    String ticker,
    DateTime tanggal,
  ) async {
    try {
      return await bacaBrokerAnalisaB(ref, ticker, tanggal);
    } on Object {
      // Broker pendukung (USULAN jawaban 8): "-" dan lanjut.
      return null;
    }
  }

  static AnalisaBUntukSimpan _untukSimpan(
    String ticker,
    DateTime tanggal,
    RencanaAnalisaB r,
  ) => AnalisaBUntukSimpan(
    ticker: ticker,
    tanggalAcuan: tanggal,
    bias: r.bias == 'naik' ? BiasSwing.naik : BiasSwing.menungguKonfirmasi,
    arah: ArahSwing.dariTeks(r.arah)!,
    zonaBawah: r.zonaBawah.toDouble(),
    zonaAtas: r.zonaAtas.toDouble(),
    sl: r.sl.toDouble(),
    tp1: r.tp1.toDouble(),
    tp2: r.tp2.toDouble(),
    keyakinan: r.keyakinan,
    argumen: [
      for (final a in r.argumen)
        ArgumenSwing(
          SumberArgumen.values.firstWhere((s) => s.name == a.sumber),
          a.teks,
        ),
    ],
    syaratBatal: r.syaratBatal,
    levelBatal: r.levelBatal?.toDouble(),
  );
}

/// Penanda internal untuk menghentikan alur lebih awal. [keadaan] null berarti
/// dibatalkan (kembali ke siap).
class _Henti implements Exception {
  const _Henti(this.keadaan);

  final KeadaanAnalisaB? keadaan;
}

/// Notifier alur analisa B. Satu instance untuk seluruh app (G4).
final analisaBProvider = NotifierProvider<AnalisaBNotifier, KeadaanAnalisaB>(
  AnalisaBNotifier.new,
);
