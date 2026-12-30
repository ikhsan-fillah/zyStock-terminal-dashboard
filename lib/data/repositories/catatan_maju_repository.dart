import '../models/catatan_maju.dart';

/// CM26. Baris per halaman.
const int barisPerHalamanCatatan = 30;

/// Jumlah catatan menurut saringan.
typedef HitungCatatan = ({int total, int selesai, int dihentikan});

/// Tabel tab BUY SELL (CM1). Hanya membaca. Tabel yang belum ada bukan galat:
/// daftar kosong, dan khusus [titik] null (CM32).
abstract interface class CatatanMajuRepository {
  Future<List<CalonHarian>> calon();

  Future<List<TitikSiang>?> titik();

  /// Malam terbaru, atau null bila belum pernah dihitung.
  Future<MalamCatatan?> malam();

  /// Satu halaman, terbaru dulu, mulai dari baris ke-[dari].
  Future<List<CatatanMaju>> catatan(SaringanCatatan s, {int dari = 0});

  Future<HitungCatatan> hitung(SaringanCatatan s);

  /// CM12. Catatan Saham terkuat terbaru.
  Future<List<CatatanMaju>> terkuat();

  Future<List<RingkasCatatan>> ringkas();

  Future<List<KetepatanCatatan>> ketepatan();
}
