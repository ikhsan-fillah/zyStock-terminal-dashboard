import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/berita/hari_bursa.dart';
import '../../core/orbit/orbit_filter.dart';
import '../../core/orbit/orbit_math.dart';
import '../../core/orbit/orbit_model.dart';
import '../../core/orbit/orbit_tata.dart';
import '../../core/status/freshness_status.dart';
import '../../data/repositories/providers.dart';
import '../detail/broker/data_broker.dart' show kategoriBrokerProvider;
import '../watchlist/data_universe.dart';
import 'orbit_gerak.dart';

/// Tab daftar kiri: Sektor atau Saham.
enum TabOrbit {
  /// Daftar sektor.
  sektor('Sektor'),

  /// Daftar saham.
  saham('Saham');

  const TabOrbit(this.label);

  /// Teks tab.
  final String label;
}

/// Mode label di kanvas (siklus: penting, semua, mati).
enum ModeLabelOrbit {
  /// Label hanya untuk saham yang penting.
  penting('Label: penting'),

  /// Semua yang lolos filter.
  semua('Label: semua'),

  /// Tanpa label (selain yang dipilih).
  mati('Label: mati');

  const ModeLabelOrbit(this.teks);

  /// Teks tombol.
  final String teks;

  /// Mode berikutnya dalam siklus.
  ModeLabelOrbit get berikut => values[(index + 1) % values.length];
}

/// Snapshot Orbit: data server digabung penanda B dan kategori broker. B dan
/// kategori yang gagal dibaca dianggap tidak ada (panel lain tidak ikut
/// gagal); data `v_orbit_harian` yang gagal dibaca dilempar sebagai galat.
final orbitSnapshotProvider = FutureProvider<OrbitSnapshot>((ref) async {
  final dasar = await ref.watch(orbitRepositoryProvider).baca();
  var adaB = <String>{};
  var luarData = <String>[];
  try {
    final universe = await ref.watch(daftarUniverseProvider.future);
    adaB = {
      for (final u in universe)
        if (u.adaB) u.kode,
    };
    final digambar = {for (final s in dasar.saham) s.kode};
    luarData = [
      for (final u in universe)
        if (!digambar.contains(u.kode)) u.kode,
    ];
  } on Object {
    // Universe tidak terbaca: B tidak ditandai dan selisih tidak diketahui.
  }
  final kategori = await ref.watch(kategoriBrokerProvider.future);
  return OrbitSnapshot(
    matahari: dasar.matahari,
    sektor: dasar.sektor,
    luarData: luarData,
    saham: [
      for (final s in dasar.saham)
        s.dengan(adaB: adaB.contains(s.kode), kategori: kategori[s.kode]),
    ],
  );
}, retry: (_, _) => null);

/// Status keseluruhan panel Orbit. `dimatikan` tidak berlaku (tidak ada
/// saklar).
FreshnessStatus statusOrbit(OrbitSnapshot d, DateTime? acuan) {
  if (d.terisiPada(0).isEmpty) return FreshnessStatus.kosong;
  final t = d.tanggalAcuan;
  if (t != null && acuan != null && selisihHariBursa(t, acuan) > 0) {
    return FreshnessStatus.basi;
  }
  if (d.belumAdaDataPada(0) > 0) return FreshnessStatus.sebagian;
  return FreshnessStatus.segar;
}

/// Gerak kamera Orbit (satu objek untuk seluruh layar). Dibuat ulang saat
/// layar ditutup.
final orbitGerakProvider = Provider.autoDispose<OrbitGerak>((ref) {
  final g = OrbitGerak();
  ref.onDispose(g.dispose);
  return g;
});

/// Keadaan tampilan Orbit (tanpa kamera).
class OrbitViewState {
  /// Membuat keadaan.
  const OrbitViewState({
    this.terpilih = kodeIhsgOrbit,
    this.filter = FilterOrbit.semua,
    this.sektorId,
    this.query = '',
    this.tab = TabOrbit.saham,
    this.modeLabel = ModeLabelOrbit.penting,
    this.hariKe = 0,
    this.sedangPutarUlang = false,
    this.pisah = false,
    this.auto = true,
  });

  /// `IHSG` atau kode saham terpilih.
  final String terpilih;

  /// Filter chip.
  final FilterOrbit filter;

  /// Sektor terpilih; null = semua.
  final String? sektorId;

  /// Teks cari (sudah dinormalkan).
  final String query;

  /// Tab daftar.
  final TabOrbit tab;

  /// Mode label.
  final ModeLabelOrbit modeLabel;

  /// Hari ke-k yang ditampilkan (0 = hari ini, 10 = sepuluh hari lalu).
  final int hariKe;

  /// Putar ulang waktu berjalan.
  final bool sedangPutarUlang;

  /// Tombol Pisahkan menyala.
  final bool pisah;

  /// Putar otomatis menyala.
  final bool auto;

  /// Salinan dengan nilai diganti. [sektor] memakai pembungkus supaya null
  /// bisa diset.
  OrbitViewState salin({
    String? terpilih,
    FilterOrbit? filter,
    ({String? id})? sektor,
    String? query,
    TabOrbit? tab,
    ModeLabelOrbit? modeLabel,
    int? hariKe,
    bool? sedangPutarUlang,
    bool? pisah,
    bool? auto,
  }) => OrbitViewState(
    terpilih: terpilih ?? this.terpilih,
    filter: filter ?? this.filter,
    sektorId: sektor == null ? sektorId : sektor.id,
    query: query ?? this.query,
    tab: tab ?? this.tab,
    modeLabel: modeLabel ?? this.modeLabel,
    hariKe: hariKe ?? this.hariKe,
    sedangPutarUlang: sedangPutarUlang ?? this.sedangPutarUlang,
    pisah: pisah ?? this.pisah,
    auto: auto ?? this.auto,
  );

  /// Apakah sedang menampilkan hari lampau (tag REPLAY).
  bool get replay => hariKe > 0;
}

/// Satu-satunya jalur tulis keadaan Orbit. Gestur diterjemahkan menjadi
/// perintah di sini; kamera diperintah lewat [OrbitGerak].
class OrbitNotifier extends Notifier<OrbitViewState> {
  Timer? _timer;

  @override
  OrbitViewState build() {
    ref.onDispose(() => _timer?.cancel());
    return const OrbitViewState();
  }

  OrbitGerak get _gerak => ref.read(orbitGerakProvider);

  OrbitSnapshot? get _data => ref.read(orbitSnapshotProvider).value;

  /// Memilih [kode] (`IHSG` atau saham). Dengan [terbang] kamera terbang ke
  /// sana (zoom 1,6); IHSG mengembalikan fokus 0 dan zoom 1.
  void pilih(String kode, {bool terbang = true}) {
    state = state.salin(terpilih: kode, auto: terbang ? false : null);
    if (!terbang) return;
    if (kode == kodeIhsgOrbit) {
      _gerak.terbangKe(Vec3.nol, 1);
      return;
    }
    final d = _data;
    if (d == null) return;
    final s = d.saham.where((x) => x.kode == kode).firstOrNull;
    if (s == null) return;
    final pos = TataOrbit.dari(d)
        .posisiSaham(d, s, state.hariKe, state.pisah ? 1 : 0);
    if (pos != null) _gerak.terbangKe(pos, 1.6);
  }

  /// Mengganti filter chip.
  void setFilter(FilterOrbit f) => state = state.salin(filter: f);

  /// Mengganti tab daftar.
  void setTab(TabOrbit t) => state = state.salin(tab: t);

  /// Mengubah teks cari. Kode persis (sampai 6 huruf kapital) memilih dan
  /// terbang otomatis; sebagian hanya meredupkan yang tidak cocok.
  void cari(String teks) {
    final q = normalKodeCari(teks);
    state = state.salin(query: q);
    final d = _data;
    if (d == null) return;
    final s = sahamPersis(d, q);
    if (s != null && (s.pada(state.hariKe)?.bisaDigambar ?? false)) {
      pilih(s.kode);
    }
  }

  /// Memilih sektor [id]; memilih yang sama lagi membatalkan dan mereset
  /// kamera.
  void pilihSektor(String id) {
    if (state.sektorId == id) {
      state = state.salin(sektor: (id: null));
      _gerak.terbangKe(Vec3.nol, 1);
      return;
    }
    state = state.salin(sektor: (id: id), tab: TabOrbit.saham, auto: false);
    final d = _data;
    if (d == null) return;
    final fokus = TataOrbit.dari(d).fokusSektor(id, state.pisah ? 1 : 0);
    if (fokus != null) _gerak.terbangKe(fokus, 1.3);
  }

  /// Mengganti hari yang ditampilkan; menghentikan putar ulang.
  void setHari(int k) {
    _hentikanPutarUlang();
    state = state.salin(
      hariKe: k.clamp(0, jumlahHariOrbit - 1),
      sedangPutarUlang: false,
    );
  }

  /// Mulai atau jeda putar ulang. Mulai dari hari ke-10 menuju hari ini, satu
  /// hari tiap 600 ms, lalu berhenti.
  void togglePutarUlang() {
    if (state.sedangPutarUlang) {
      _hentikanPutarUlang();
      state = state.salin(sedangPutarUlang: false);
      return;
    }
    state = state.salin(hariKe: jumlahHariOrbit - 1, sedangPutarUlang: true);
    _timer = Timer.periodic(const Duration(milliseconds: 600), (t) {
      final k = state.hariKe - 1;
      if (k <= 0) {
        t.cancel();
        _timer = null;
        state = state.salin(hariKe: 0, sedangPutarUlang: false);
      } else {
        state = state.salin(hariKe: k);
      }
    });
  }

  void _hentikanPutarUlang() {
    _timer?.cancel();
    _timer = null;
  }

  /// Menyalakan atau mematikan putar otomatis.
  void toggleAuto() {
    final baru = !state.auto && !_gerak.kurangiGerak;
    _gerak.auto = baru;
    state = state.salin(auto: baru);
  }

  /// Memutar yaw sebesar [radian] dan mematikan putar otomatis.
  void putar(double radian) {
    _gerak.putar(radian);
    state = state.salin(auto: false);
  }

  /// Memiringkan kamera.
  void miring(double radian) => _gerak.miring(radian);

  /// Zoom dikali [faktor].
  void zoomKali(double faktor) => _gerak.zoomKali(faktor);

  /// Menyalakan atau mematikan Pisahkan.
  void togglePisah() {
    final baru = !state.pisah;
    _gerak.setPisah(baru);
    state = state.salin(pisah: baru);
  }

  /// Siklus mode label.
  void siklusLabel() => state = state.salin(modeLabel: state.modeLabel.berikut);

  /// Menyatakan gerak dikurangi (reduce-motion): putar otomatis mati.
  void kurangiGerak(bool nilai) {
    _gerak.kurangiGerak = nilai;
    if (nilai && state.auto) {
      _gerak.auto = false;
      state = state.salin(auto: false);
    }
  }

  /// Atur ulang (PUTUSAN 4.9): kamera awal, pilih IHSG, hapus sektor dan
  /// cari, waktu hari ini, berhenti putar ulang, pisah mati, filter Semua,
  /// putar otomatis menyala (kecuali gerak dikurangi).
  void aturUlang() {
    _hentikanPutarUlang();
    _gerak.aturUlang();
    final auto = !_gerak.kurangiGerak;
    _gerak.auto = auto;
    state = OrbitViewState(auto: auto);
  }
}

/// Keadaan tampilan Orbit.
final orbitProvider = NotifierProvider<OrbitNotifier, OrbitViewState>(
  OrbitNotifier.new,
);
