import 'package:flutter/widgets.dart';

import '../../core/status/freshness_status.dart';
import 'zy_tag.dart';

/// Tag kesegaran dari [FreshnessStatus]: ikon bentuk (● ◐ ○) plus label teks.
class ZyStatusTag extends StatelessWidget {
  /// Membuat tag status. [label] menimpa label bawaan status.
  const ZyStatusTag(this.status, {this.label, super.key});

  /// Status yang ditampilkan.
  final FreshnessStatus status;

  /// Teks pengganti, mis. "BASI · 1 hari".
  final String? label;

  /// Varian tag untuk [status]. Tiap status wajib punya pemetaan (aturan e).
  static ZyTagVarian varianUntuk(FreshnessStatus status) => switch (status) {
        FreshnessStatus.segar => ZyTagVarian.segar,
        FreshnessStatus.sebagian => ZyTagVarian.sebagian,
        FreshnessStatus.basi => ZyTagVarian.basi,
        FreshnessStatus.kosong => ZyTagVarian.kosong,
        FreshnessStatus.dimatikan => ZyTagVarian.dimatikan,
      };

  @override
  Widget build(BuildContext context) => ZyTag(
        varianUntuk(status),
        label: label ?? status.label,
        ikon: status.ikon,
      );
}
