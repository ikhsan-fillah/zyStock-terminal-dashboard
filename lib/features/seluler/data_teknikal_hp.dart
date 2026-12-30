/// Hasil Teknikal saham di HP dan pilihan "Lebih dalam".
///
/// Domain, memo, dan teksnya sama dengan desktop. Bedanya hanya sumber bar: HP
/// memakai bar tab Detail yang sudah ada di cache (paling sedikit 250), bukan
/// permintaan 1.300 bar tersendiri. Jendela terpanjang yang dibaca domain 150
/// bar, jadi hasilnya sama.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../bersama/data_status.dart' show waktuSekarangProvider;
import '../../core/status/sumber_status.dart';
import '../teknikal_saham/data_teknikal_saham.dart';
import '../teknikal_saham/domain/model_hasil.dart';
import 'data_detail.dart';

/// Hasil sembilan kategori untuk satu kode.
final hasilTeknikalHpProvider =
    FutureProvider.family<HasilTeknikalSaham, String>((ref, kode) async {
      final detail = await ref.watch(dataDetailProvider(kode).future);
      final hariBursa = hariBursaSeharusnya(ref.watch(waktuSekarangProvider));
      return ref
          .read(memoTeknikalSahamProvider)
          .ambil(kode, detail.data.bar, hariBursa);
    }, retry: (_, _) => null);

/// Isi "Lebih dalam" (K11: pilih satu).
enum BagianDetail {
  /// Panel broker.
  broker('Broker'),

  /// Sembilan kategori teknikal. HJ2: labelnya dipendekkan supaya tiga
  /// pilihan muat.
  teknikal('Teknikal'),

  /// HJ2. Kondisi jenuh bawah.
  jenuh('Jenuh bawah');

  const BagianDetail(this.label);

  /// Label segmen.
  final String label;
}

/// Pilihan "Lebih dalam"; bertahan saat ganti saham.
class BagianDetailNotifier extends Notifier<BagianDetail> {
  @override
  BagianDetail build() => BagianDetail.broker;

  /// Memilih bagian.
  void pilih(BagianDetail b) => state = b;
}

/// Pilihan "Lebih dalam".
final bagianDetailProvider =
    NotifierProvider<BagianDetailNotifier, BagianDetail>(
      BagianDetailNotifier.new,
    );
