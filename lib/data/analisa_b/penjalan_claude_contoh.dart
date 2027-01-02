/// Tiruan [PenjalanClaude] untuk tes dan mode sample (B3).
///
/// Tanpa [penangan], tiruan TIDAK mengarang hasil analisa: ia melapor
/// "tidakAda" (claude tidak dijalankan). Tes memberi [penangan] atau memakai
/// [PenjalanClaudeContoh.urut] untuk hasil yang sudah ditentukan.
library;

import '../../core/swing/analisa_b/penjalan_claude.dart';

/// Penangan satu percobaan; [percobaan] bernilai 1 atau 2.
typedef PenanganClaudeContoh = Future<HasilMentahClaude> Function(
  PermintaanClaude p,
  int percobaan,
);

/// Penjalan palsu.
class PenjalanClaudeContoh implements PenjalanClaude {
  /// Membuat penjalan palsu dengan [penangan] opsional.
  PenjalanClaudeContoh({this.penangan});

  /// Mengembalikan hasil berurutan dari [daftar]; satu per percobaan.
  factory PenjalanClaudeContoh.urut(List<HasilMentahClaude> daftar) {
    final sisa = List<HasilMentahClaude>.of(daftar);
    return PenjalanClaudeContoh(
      penangan: (p, n) async {
        if (sisa.isEmpty) {
          throw StateError('Hasil palsu habis pada percobaan $n.');
        }
        return sisa.removeAt(0);
      },
    );
  }

  /// Penangan yang menentukan hasil; null = selalu "tidakAda".
  final PenanganClaudeContoh? penangan;

  /// Permintaan yang diterima (satu per panggilan [jalankan]).
  final List<PermintaanClaude> permintaanDiterima = [];

  /// Jumlah percobaan yang benar-benar dijalankan (termasuk pengulangan).
  int jumlahPercobaan = 0;

  /// Jumlah panggilan [hentikanSemua].
  int jumlahHentikan = 0;

  @override
  Future<HasilMentahClaude> jalankan(PermintaanClaude permintaan) async {
    permintaanDiterima.add(permintaan);
    return jalankanDenganUlang(
      () async {
        jumlahPercobaan++;
        if (permintaan.token?.dibatalkan ?? false) {
          return const HasilMentahClaude(akhir: AkhirJalanClaude.dibatalkan);
        }
        final p = penangan;
        if (p == null) {
          return const HasilMentahClaude(
            akhir: AkhirJalanClaude.tidakAda,
            galat: 'Mode contoh: claude tidak dijalankan.',
          );
        }
        return p(permintaan, jumlahPercobaan);
      },
      permintaan.perluUlang,
      token: permintaan.token,
    );
  }

  @override
  Future<void> hentikanSemua() async {
    jumlahHentikan++;
  }
}
