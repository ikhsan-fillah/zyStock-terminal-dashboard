import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/swing/kalimat_permintaan.dart';
import '../../core/swing/permintaan.dart';
import 'data_swing.dart';

/// Menyalin [teks] ke clipboard. Mengembalikan false bila gagal (mis. clipboard
/// dikunci aplikasi lain); tidak melempar.
Future<bool> salinKeClipboard(String teks) async {
  try {
    await Clipboard.setData(ClipboardData(text: teks));
    return true;
  } on PlatformException {
    return false;
  }
}

/// Menyalin kalimat antrean "perlu keputusan" untuk [kode] ke clipboard.
/// Mengembalikan false bila [kode] kosong atau penyalinan gagal. Tidak ada
/// panggilan jaringan dan tidak ada yang ditulis ke database.
Future<bool> salinAntrean(Iterable<String> kode, DateTime tanggalPenutupan) {
  final kalimat = bangunKalimatAntrean(kode, tanggalPenutupan);
  if (kalimat.isEmpty) return Future.value(false);
  return salinKeClipboard(kalimat);
}

/// Satu permintaan analisa yang sudah disalin (atau gagal disalin).
class PermintaanSwing {
  /// Membuat permintaan.
  const PermintaanSwing({
    required this.kode,
    required this.tanggalAcuan,
    required this.kalimat,
    required this.tersalin,
  });

  /// Kode saham.
  final String kode;

  /// Tanggal penutupan yang tertulis di kalimat.
  final DateTime tanggalAcuan;

  /// Kalimat yang dicoba disalin.
  final String kalimat;

  /// Apakah penyalinan ke clipboard berhasil.
  final bool tersalin;
}

/// Status permintaan per kode. HANYA di memori aplikasi: tidak ditulis ke
/// database (Q6/TERBUKA: apakah tombol sebaiknya juga mencatat permintaan).
class PermintaanSwingNotifier extends Notifier<Map<String, PermintaanSwing>> {
  @override
  Map<String, PermintaanSwing> build() => const {};

  /// Menyalin kalimat permintaan untuk [kode] dan [tanggalAcuan] ke clipboard,
  /// lalu mencatat hasilnya (berhasil atau gagal). Tidak ada panggilan jaringan.
  Future<void> salin(String kode, DateTime tanggalAcuan) async {
    final kalimat = bangunKalimatPermintaan(kode, tanggalAcuan);
    final ok = await salinKeClipboard(kalimat);
    if (!ref.mounted) return;
    state = {
      ...state,
      kode: PermintaanSwing(
        kode: kode,
        tanggalAcuan: tanggalAcuan,
        kalimat: kalimat,
        tersalin: ok,
      ),
    };
  }
}

/// Permintaan yang pernah disalin, per kode.
final permintaanSwingProvider =
    NotifierProvider<PermintaanSwingNotifier, Map<String, PermintaanSwing>>(
  PermintaanSwingNotifier.new,
);

/// Permintaan [kode] yang MASIH menunggu hasil, atau null. Disetel ulang
/// otomatis begitu terbaca analisa bertanggal sama atau lebih baru dari
/// penutupan yang diminta.
final permintaanMenungguProvider =
    Provider.family<PermintaanSwing?, String>((ref, kode) {
  final p = ref.watch(permintaanSwingProvider)[kode];
  if (p == null) return null;
  final terbaru = ref.watch(swingTerbaruProvider(kode)).value?.tanggal;
  return permintaanMasihMenunggu(
    tanggalAcuan: p.tanggalAcuan,
    tanggalAnalisaTerbaru: terbaru,
  )
      ? p
      : null;
});
