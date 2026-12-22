/// Mode tabel Broker summary dan baris yang ikut. Murni Dart, dipakai desktop
/// dan HP.
library;

import '../../data/models/broker_models.dart';

/// Mode tabel broker: semua broker atau hanya broker asing.
enum ModeBroker {
  /// Semua broker.
  semua('Semua broker'),

  /// Hanya broker asing.
  asing('Asing');

  const ModeBroker(this.label);

  /// Label tombol toggle.
  final String label;
}

/// Baris tabel yang tampil untuk [mode]: semua baris, atau hanya yang
/// `asing == true`. Penanda asing yang tidak diketahui (null) tidak dianggap
/// asing, jadi tidak ikut mode Asing.
List<BrokerRow> barisUntukMode(List<BrokerRow> baris, ModeBroker mode) =>
    mode == ModeBroker.semua
    ? baris
    : [
        for (final b in baris)
          if (b.asing == true) b,
      ];

/// Apakah [data] punya penanda asing sama sekali (minimal satu baris
/// `asing != null`).
bool punyaPenandaAsing(BrokerRingkasan data) =>
    [...data.beli, ...data.jual].any((b) => b.asing != null);
