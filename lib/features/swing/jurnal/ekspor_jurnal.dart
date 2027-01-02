/// Ekspor CSV jurnal ke folder Unduhan (`dart:io`, tanpa paket baru). Bila
/// berkas tidak bisa ditulis, isinya disalin ke clipboard. Tidak ada yang
/// dikirim ke mana pun.
library;

import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';

import '../../../core/format/format_angka.dart';
import '../../../core/swing/jurnal/baris_jurnal.dart';
import '../../../core/swing/jurnal/csv_jurnal.dart';

/// Menulis [isi] ke berkas bernama [nama] dan mengembalikan jalur lengkapnya.
typedef PenulisCsv = Future<String> Function(String nama, String isi);

/// Menulis ke [folder]. Berkas yang sudah ada TIDAK ditimpa (bisa jadi sudah
/// disunting di spreadsheet); nama diberi akhiran "-2", "-3", dan seterusnya.
Future<String> tulisCsvKeFolder(
  Directory folder,
  String nama,
  String isi,
) async {
  if (!await folder.exists()) {
    throw FileSystemException('Folder tidak ditemukan', folder.path);
  }
  final titik = nama.lastIndexOf('.');
  final dasar = titik < 0 ? nama : nama.substring(0, titik);
  final akhiran = titik < 0 ? '' : nama.substring(titik);
  File berkas(int n) => File(
    '${folder.path}${Platform.pathSeparator}'
    '$dasar${n == 1 ? '' : '-$n'}$akhiran',
  );
  var n = 1;
  while (await berkas(n).exists()) {
    n++;
  }
  final tujuan = berkas(n);
  await tujuan.writeAsString(isi, flush: true);
  return tujuan.path;
}

/// Menulis ke folder Unduhan menurut sistem ([cari]; pengguna bisa
/// memindahkannya). Bila sistem tidak menjawab: `Downloads` di bawah folder
/// pengguna.
Future<String> tulisCsvKeUnduhan(
  String nama,
  String isi, {
  Future<Directory?> Function() cari = getDownloadsDirectory,
}) async {
  Directory? folder;
  try {
    folder = await cari();
  } on Object {
    folder = null;
  }
  if (folder == null) {
    final rumah =
        Platform.environment[Platform.isWindows ? 'USERPROFILE' : 'HOME'];
    if (rumah == null || rumah.isEmpty) {
      throw const FileSystemException('Folder pengguna tidak diketahui');
    }
    folder = Directory('$rumah${Platform.pathSeparator}Downloads');
  }
  return tulisCsvKeFolder(folder, nama, isi);
}

/// Penulis berkas CSV (uji menimpanya).
final penulisCsvProvider = Provider<PenulisCsv>((ref) => tulisCsvKeUnduhan);

/// Hasil ekspor, siap ditampilkan.
class HasilEkspor {
  /// Membuat hasil.
  const HasilEkspor({required this.pesan, this.galat = false});

  /// Kalimat untuk pengguna.
  final String pesan;

  /// Berkas tidak tertulis.
  final bool galat;
}

String _sebab(Object e) {
  if (e is FileSystemException) {
    final os = e.osError?.message.trim();
    return os == null || os.isEmpty ? e.message : '${e.message}: $os';
  }
  return 'galat tidak dikenal';
}

/// Mengekspor [baris] (sesuai saringan dan urutan yang sedang tampil). Berkas
/// data contoh diberi nama berbeda supaya tidak terbaca sebagai hasil nyata.
Future<HasilEkspor> eksporJurnal({
  required List<BarisJurnal> baris,
  required DateTime hari,
  required bool contoh,
  required PenulisCsv tulis,
}) async {
  final isi = bangunCsvJurnal(baris);
  var nama = namaBerkasCsvJurnal(hari);
  if (contoh) {
    nama = nama.replaceFirst('jurnal-swing-', 'jurnal-swing-contoh-');
  }
  final jumlah = '${formatInt(baris.length)} baris';
  try {
    final jalur = await tulis(nama, isi);
    return HasilEkspor(pesan: 'Tersimpan: $jalur · $jumlah');
  } on Exception catch (e) {
    final sebab = _sebab(e);
    try {
      await Clipboard.setData(ClipboardData(text: isi));
    } on Exception {
      return HasilEkspor(
        galat: true,
        pesan:
            'Gagal menulis berkas ($sebab) dan gagal menyalin ke clipboard. '
            'Tidak ada yang tersimpan.',
      );
    }
    return HasilEkspor(
      galat: true,
      pesan:
          'Gagal menulis berkas ($sebab). CSV $jumlah disalin ke clipboard; '
          'tempel ke berkas sendiri.',
    );
  }
}
