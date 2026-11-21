/// Pemilihan model produksi dari daftar model. Murni Dart.
library;

/// Awalan versi model produksi (PUTUSAN): `ml-logit-ta-tb10`. Versi berganti
/// tiap retrain (`ml-logit-ta-tb10-2026-11-01`, ...), jadi pemilihan memakai
/// awalan, bukan versi persis dan bukan sekadar horizon.
const String awalanModelProduksi = 'ml-logit-ta-tb10';

/// Akhiran versi kandidat (belum aktif). Aktivasi manual lewat
/// `sql/002_aktifkan_kandidat.sql` di repo ML, bukan dari aplikasi.
const String akhiranKandidat = '-cand';

/// Ringkasan model untuk pemilihan: [version] dan apakah [aktif]
/// (`ml_model.is_active`; null dianggap tidak aktif).
typedef ModelRingkas = ({String version, bool aktif});

/// Apakah [version] berawalan [awalanModelProduksi] pada batas segmen: harus
/// persis awalan itu atau diikuti "-" (supaya `ml-logit-ta-tb100` bukan
/// produksi).
bool berawalanProduksi(String version) {
  if (!version.startsWith(awalanModelProduksi)) return false;
  return version.length == awalanModelProduksi.length ||
      version[awalanModelProduksi.length] == '-';
}

/// Apakah model ini kandidat: tidak aktif, atau versinya berakhiran `-cand`.
bool adalahKandidat(ModelRingkas m) =>
    !m.aktif || m.version.endsWith(akhiranKandidat);

/// Versi model produksi: model AKTIF, berawalan [awalanModelProduksi], dan
/// bukan kandidat. Bila ada beberapa, versi terbaru (urutan teks; versi
/// memuat tanggal ISO di ujungnya). Null bila tidak ada.
String? pilihModelProduksi(Iterable<ModelRingkas> model) {
  final cocok = [
    for (final m in model)
      if (m.aktif && berawalanProduksi(m.version) && !adalahKandidat(m))
        m.version,
  ]..sort();
  return cocok.isEmpty ? null : cocok.last;
}
