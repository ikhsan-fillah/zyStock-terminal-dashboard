/// Pekerja antrean "ke laptop" di app desktop (PUTUSAN Ikhsan 18 Des 2026,
/// `sql/020_permintaan_laptop.sql`). HP mengantrekan analisa versi B satu
/// saham atau analisa saham naik tinggi; pekerja ini, selama app terbuka dan
/// pengguna masuk, mengambil permintaan tertua yang masih antre dan
/// menjalankannya lewat alur yang sudah ada (G1 sampai G16 berlaku sama).
///
/// - Versi B: [AnalisaBNotifier.mulai] untuk saham itu; hasil disimpan oleh
///   alur analisa B biasa (insert `swing_analisa` versi B yang sudah diizinkan).
/// - Naik tinggi: [AnalisaNaikNotifier.mulai] memuat kandidat lalu menunggu
///   pengguna di laptop memilih saham yang dianalisa dan hasil yang disimpan.
///   HP tidak memilih apa pun dan tidak menyimpan apa pun.
///
/// Pekerja tidak mengambil permintaan selagi laptop sibuk (analisa tunggal,
/// putaran naik tinggi, atau dialog konfirmasi terbuka; G4). Permintaan yang
/// tidak diambil dalam 12 jam disapu server. Selang periksa 10 detik (disetujui
/// Ikhsan 18 Des 2026). Pekerja hanya jalan bila saklar "Terima permintaan
/// dari HP" menyala ([terimaDariHpProvider], mati bawaannya).
library;

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../bersama/auth_provider.dart';
import '../../../data/analisa_b/pengaturan_claude.dart';
import '../../../data/models/permintaan_laptop.dart';
import '../../../data/repositories/permintaan_laptop_repository.dart';
import '../../../data/repositories/providers_laptop.dart';
import 'analisa_b_notifier.dart';
import 'analisa_naik_notifier.dart';
import 'keadaan_analisa_b.dart';
import 'keadaan_analisa_naik.dart';
import 'kunci_batch_analisa_b.dart';

/// Selang memeriksa antrean.
const Duration selangPeriksaLaptop = Duration(seconds: 10);

/// Berapa jauh ke belakang antrean dibaca; sama dengan kedaluwarsa antre.
const Duration jangkauanAntreLaptop = Duration(hours: 12);

/// Pekerja antrean. Satu per app; dibuat lewat [pekerjaAntreanLaptopProvider].
class PekerjaAntreanLaptop {
  /// Membuat pekerja. [mulaiPewaktu] false untuk tes (periksa dipanggil
  /// langsung).
  PekerjaAntreanLaptop(this._ref, {bool mulaiPewaktu = true}) {
    // Mode contoh tidak punya antrean: tanpa pewaktu sama sekali.
    if (mulaiPewaktu && _ref.read(permintaanLaptopRepositoryProvider) != null) {
      _pewaktu = Timer.periodic(selangPeriksaLaptop, (_) => periksa());
    }
    _ref.onDispose(() => _pewaktu?.cancel());
  }

  final Ref _ref;
  Timer? _pewaktu;
  bool _sibuk = false;
  String? _idAktif;

  /// Id permintaan yang sedang dikerjakan; null bila tidak ada.
  String? get idAktif => _idAktif;

  /// Satu putaran periksa: mengerjakan satu permintaan bila ada dan laptop
  /// tidak sibuk. Aman dipanggil berulang; tidak pernah melempar. Fase menyimpan
  /// hasil tidak bisa dibatalkan dari HP (hasil yang sudah dipilih tetap
  /// disimpan, G12).
  Future<void> periksa() async {
    try {
      await _periksa();
    } on Object {
      // Tidak boleh lolos ke zona: pekerja dipanggil dari pewaktu.
    }
  }

  /// Laptop dianggap sibuk selagi ada analisa lain, dialog konfirmasi, atau
  /// putaran naik tinggi yang belum ditutup (G4).
  bool _laptopSibuk() {
    final b = _ref.read(analisaBProvider);
    if (b is AnalisaBBerjalan || b is AnalisaBKonfirmasi) return true;
    if (_ref.read(kunciBatchAnalisaBProvider)) return true;
    final n = _ref.read(analisaNaikProvider);
    return n is! NaikSiap && n is! NaikTidakJalan;
  }

  Future<void> _periksa() async {
    if (_sibuk) {
      await _pantauBatal();
      return;
    }
    final repo = _ref.read(permintaanLaptopRepositoryProvider);
    if (repo == null || _ref.read(authProvider) is! AuthMasuk) return;
    // Saklar "Terima permintaan dari HP" (PUTUSAN 18 Des 2026): mati bawaannya.
    // Mati berarti permintaan dibiarkan antre (disapu server setelah 12 jam)
    // dan Claude tidak pernah dijalankan atas permintaan HP.
    if (!_ref.read(terimaDariHpProvider)) return;
    // Laptop sibuk = permintaan dibiarkan antre sampai putaran berikut.
    if (_laptopSibuk()) return;

    _sibuk = true;
    try {
      final sejak = DateTime.now().subtract(jangkauanAntreLaptop);
      final daftar = await repo.terbaru(sejak);
      // Yang tertua dikerjakan dulu, satu per putaran.
      final antre = [
        for (final p in daftar.reversed)
          if (p.status == StatusLaptop.antre) p,
      ];
      for (final p in antre) {
        // `terbaru` memakan waktu: periksa lagi sebelum mengambil (G4).
        if (_laptopSibuk()) break;
        // Saklar bisa dimatikan selagi membaca antrean.
        if (!_ref.read(terimaDariHpProvider)) break;
        if (!await repo.ambil(p.id)) continue;
        _idAktif = p.id;
        _tandaiAktif(p.id);
        // Saklar bisa dimatikan tepat saat `ambil`: Claude tidak dijalankan.
        if (!_ref.read(terimaDariHpProvider)) {
          await _tutupAman(
            repo,
            p.id,
            StatusLaptop.gagal,
            alasan: 'laptop tidak menerima permintaan HP; kirim ulang dari HP',
          );
          // Pengguna bisa menekan analisa tepat saat `ambil`; jangan menimpanya.
        } else if (_laptopSibuk()) {
          await _tutupAman(
            repo,
            p.id,
            StatusLaptop.gagal,
            alasan: 'laptop sedang sibuk; kirim ulang dari HP',
          );
        } else {
          await _kerjakan(repo, p);
        }
        break;
      }
    } on Object {
      // Jaringan atau server bermasalah: coba lagi pada putaran berikutnya.
    } finally {
      _idAktif = null;
      _tandaiAktif(null);
      _sibuk = false;
    }
  }

  /// Memberi tahu penanda di bar status bahwa permintaan HP sedang berjalan.
  void _tandaiAktif(String? id) {
    try {
      _ref.read(permintaanHpAktifProvider.notifier).atur(id);
    } on Object {
      // Provider sudah dibuang (app ditutup): tidak ada yang perlu ditandai.
    }
  }

  Future<void> _kerjakan(
    PermintaanLaptopRepository repo,
    PermintaanLaptop p,
  ) async {
    try {
      switch (p.jenis) {
        case JenisLaptop.b:
          await _kerjakanB(repo, p);
        case JenisLaptop.naik:
          await _kerjakanNaik(repo, p);
      }
    } on Object {
      await _tutupAman(
        repo,
        p.id,
        StatusLaptop.gagal,
        alasan: 'galat tak terduga di laptop',
      );
    }
  }

  Future<void> _kerjakanB(
    PermintaanLaptopRepository repo,
    PermintaanLaptop p,
  ) async {
    final kode = p.ticker!;
    final notifier = _ref.read(analisaBProvider.notifier);
    // Sisa tampilan analisa lalu (selesai, gagal, atau ditolak) dibersihkan.
    final lama = _ref.read(analisaBProvider);
    if (lama is AnalisaBSelesai ||
        lama is AnalisaBGagal ||
        lama is AnalisaBDitolak) {
      notifier.tutup();
    }
    // PUTUSAN Ikhsan 18 Des 2026: versi B dari HP berjalan tanpa dialog
    // konfirmasi di laptop. Persetujuannya ada di dua tempat: saklar "Terima
    // permintaan dari HP" yang dinyalakan pengguna di laptop ini, dan
    // permintaan dari HP itu sendiri. Penanda di bar status terlihat selama
    // Claude berjalan atas permintaan HP.
    // AL7: tiap pergantian tahap dilaporkan sekali. Laporan dirantai supaya
    // sampai di server menurut urutannya dan selesai sebelum permintaan ditutup.
    var laporan = Future<void>.value();
    TahapLaptop? terakhir;
    final langganan = _ref.listen<KeadaanAnalisaB>(analisaBProvider, (_, s) {
      if (s is! AnalisaBBerjalan) return;
      final (tahap, teks) = switch (s.tahap) {
        TahapAnalisaB.ambilData => (TahapLaptop.ambilData, 'Mengambil data'),
        TahapAnalisaB.analisa => (TahapLaptop.analisa, 'Claude menganalisa'),
        TahapAnalisaB.periksa => (TahapLaptop.periksa, 'Memeriksa hasil'),
        TahapAnalisaB.simpan => (TahapLaptop.simpan, 'Menyimpan hasil'),
      };
      if (tahap == terakhir) return;
      terakhir = tahap;
      laporan = laporan.then(
        (_) => _laporAman(repo, p.id, tahap: tahap, kemajuan: '$teks $kode'),
      );
    });
    try {
      await notifier.mulai(kode);
      await laporan;
    } finally {
      langganan.close();
    }
    final akhir = _ref.read(analisaBProvider);
    switch (akhir) {
      case AnalisaBSelesai():
        await _tutupAman(repo, p.id, StatusLaptop.selesai);
      case AnalisaBGagal():
        await _tutupAman(
          repo,
          p.id,
          StatusLaptop.gagal,
          alasan: 'analisa gagal; rinciannya ada di tab Analisa di laptop',
        );
      case AnalisaBDitolak():
        await _tutupAman(
          repo,
          p.id,
          StatusLaptop.gagal,
          alasan:
              'ditolak (sudah ada, kuota penuh, atau tidak lolos '
              'pemeriksaan); rinciannya ada di tab Analisa di laptop',
        );
      case AnalisaBSiap() || AnalisaBKonfirmasi() || AnalisaBBerjalan():
        await _tutupAman(
          repo,
          p.id,
          StatusLaptop.batal,
          alasan: 'dibatalkan di laptop',
        );
    }
  }

  Future<void> _kerjakanNaik(
    PermintaanLaptopRepository repo,
    PermintaanLaptop p,
  ) async {
    final b = _ref.read(analisaBProvider);
    if (b is AnalisaBSelesai || b is AnalisaBGagal || b is AnalisaBDitolak) {
      _ref.read(analisaBProvider.notifier).tutup();
    }
    final usai = Completer<void>();
    NaikHasil? hasil;
    var menunggu = false;
    final langganan = _ref.listen<KeadaanAnalisaNaik>(analisaNaikProvider, (
      _,
      s,
    ) {
      switch (s) {
        case NaikPilih():
          if (!menunggu) {
            menunggu = true;
            unawaited(
              _tutupAman(repo, p.id, StatusLaptop.menungguPilihan).then(
                (_) => _laporAman(
                  repo,
                  p.id,
                  kemajuan:
                      '${s.item.length} kandidat menunggu pilihan di laptop',
                ),
              ),
            );
          }
        case NaikBerjalan():
          unawaited(
            _laporAman(
              repo,
              p.id,
              tahap: TahapLaptop.analisa,
              kemajuan: 'Claude menganalisa saham yang dipilih',
            ),
          );
        case NaikHasil():
          hasil = s;
          if (s.fase == FaseNaik.memilih) {
            unawaited(
              _laporAman(
                repo,
                p.id,
                tahap: TahapLaptop.periksa,
                kemajuan: 'Menunggu pilihan hasil yang disimpan di laptop',
              ),
            );
          } else if (s.fase == FaseNaik.selesai && !usai.isCompleted) {
            usai.complete();
          }
        case NaikSiap() || NaikTidakJalan():
          if (!usai.isCompleted) usai.complete();
        case NaikMemuat():
          break;
      }
    });
    try {
      await _laporAman(
        repo,
        p.id,
        tahap: TahapLaptop.ambilData,
        kemajuan: 'Menyaring kandidat saham naik tinggi',
      );
      await _ref.read(analisaNaikProvider.notifier).mulai();
      // Keadaan akhir `mulai` (NaikPilih atau tidak jalan) belum tentu
      // memicu pendengar bila sudah terjadi sebelum berlangganan.
      final sekarang = _ref.read(analisaNaikProvider);
      if (sekarang is NaikTidakJalan && !usai.isCompleted) usai.complete();
      await usai.future;
    } finally {
      langganan.close();
    }
    final akhir = _ref.read(analisaNaikProvider);
    final h = hasil;
    if (h != null) {
      final lolos = h.item
          .where((i) => i.status == StatusItemNaik.lolos)
          .length;
      final tersimpan = h.item.where((i) => i.simpan is AnalisaBSelesai).length;
      await _tutupAman(
        repo,
        p.id,
        StatusLaptop.selesai,
        jumlahLolos: lolos,
        jumlahTersimpan: tersimpan,
      );
    } else if (akhir is NaikTidakJalan) {
      await _tutupAman(
        repo,
        p.id,
        StatusLaptop.gagal,
        alasan: switch (akhir.alasan) {
          AlasanNaikTidakJalan.tidakAdaKandidat => 'tidak ada kandidat',
          AlasanNaikTidakJalan.kuotaPenuh =>
            'batas analisa tersimpan hari ini penuh',
          AlasanNaikTidakJalan.dataGagal => 'data kandidat tidak terbaca',
          AlasanNaikTidakJalan.adaAnalisaLain =>
            'laptop sedang menjalankan analisa lain',
        },
      );
    } else {
      await _tutupAman(
        repo,
        p.id,
        StatusLaptop.batal,
        alasan: 'ditutup di laptop tanpa menganalisa',
      );
    }
  }

  /// Pengguna membatalkan dari HP selagi menunggu pilihan: tutup dialog di
  /// laptop. HP hanya boleh membatalkan yang masih antre atau menunggu pilihan.
  Future<void> _pantauBatal() async {
    final id = _idAktif;
    final repo = _ref.read(permintaanLaptopRepositoryProvider);
    if (id == null || repo == null) return;
    try {
      final daftar = await repo.terbaru(
        DateTime.now().subtract(jangkauanAntreLaptop),
      );
      final p = daftar.where((x) => x.id == id).firstOrNull;
      // Dibatalkan dari HP, atau disapu server (kedaluwarsa, terputus), atau
      // keluar dari jendela baca: dialog di laptop ditutup dan kunci dilepas.
      final berakhir =
          p == null ||
          p.status == StatusLaptop.batal ||
          p.status == StatusLaptop.kedaluwarsa ||
          p.status == StatusLaptop.gagal;
      if (!berakhir) return;
      final n = _ref.read(analisaNaikProvider.notifier);
      n.batal();
      n.tutup();
    } on Object {
      // Dicoba lagi pada putaran berikutnya.
    }
  }

  Future<void> _laporAman(
    PermintaanLaptopRepository repo,
    String id, {
    TahapLaptop? tahap,
    String? kemajuan,
  }) async {
    try {
      await repo.lapor(id, tahap: tahap, kemajuan: kemajuan);
    } on Object {
      // Kemajuan hanya info untuk HP; gagal melapor tidak menghentikan kerja.
    }
  }

  Future<void> _tutupAman(
    PermintaanLaptopRepository repo,
    String id,
    StatusLaptop status, {
    String? alasan,
    int? jumlahLolos,
    int? jumlahTersimpan,
  }) async {
    try {
      await repo.tutup(
        id,
        status,
        alasan: alasan,
        jumlahLolos: jumlahLolos,
        jumlahTersimpan: jumlahTersimpan,
      );
    } on Object {
      // Penyapu server menutup yang menggantung.
    }
  }
}

/// Pekerja antrean desktop. Dibaca di `app.dart` supaya hidup selama app.
final pekerjaAntreanLaptopProvider = Provider<PekerjaAntreanLaptop>(
  PekerjaAntreanLaptop.new,
);
