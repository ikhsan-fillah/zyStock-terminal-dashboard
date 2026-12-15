/// Implementasi nyata [PenjalanClaude]: menjalankan `claude.exe` lokal milik
/// pengguna dengan `Process.start` (B3; G7-G12, G17).
///
/// App tidak memanggil API Anthropic; ia hanya menjalankan program lokal yang
/// sudah login memakai langganan pengguna (lihat CLAUDE.md aturan c dan
/// pengecualian aturan b, 15 Des 2026).
///
/// Pilihan yang perlu diketahui:
/// - Environment anak = salinan environment induk tanpa variabel berawalan
///   `ANTHROPIC_` dan `includeParentEnvironment: false` (G7).
/// - Folder kerja `%LOCALAPPDATA%\zystock\analisa-b` dikosongkan tiap jalan lalu
///   diisi salinan prompt sistem dan skema (G9).
/// - Batal dan waktu habis memakai `taskkill /T /F /PID` di Windows, lalu
///   `Process.kill` sebagai cadangan. Alasan: di Windows `Process.kill` hanya
///   memanggil TerminateProcess pada proses itu sendiri, sehingga proses
///   cucu (alat atau server yang dibuka claude) bisa tertinggal dan terus
///   memakai kuota atau menahan pipa stdout. `/T` membunuh seluruh pohon proses.
/// - USULAN (jawaban bawaan laporan B0 nomor 11): pengulangan saat
///   `structured_output` null memakai argumen G8 yang sama persis.
library;

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import '../../core/swing/analisa_b/konstanta_analisa_b.dart';
import '../../core/swing/analisa_b/lingkungan_claude.dart';
import '../../core/swing/analisa_b/penjalan_claude.dart';
import 'cari_claude.dart';
import 'log_analisa_b.dart';

/// Pembunuh pohon proses; bisa diganti untuk tes.
typedef PembunuhProses = Future<void> Function(Process proses);

/// Menjalankan `claude` sungguhan sebagai proses anak.
class PenjalanClaudeLive implements PenjalanClaude {
  /// Membuat penjalan.
  ///
  /// [pathPengaturan] memberi path `claude.exe` dari pengaturan (boleh null).
  /// [lingkunganInduk] bawaannya `Platform.environment`. [akarData] adalah
  /// pengganti `%LOCALAPPDATA%` (bawaan: variabel itu, atau folder sementara
  /// bila tidak ada). [cariClaude] mengganti pencarian path (tes).
  PenjalanClaudeLive({
    Future<String?> Function()? pathPengaturan,
    Map<String, String>? lingkunganInduk,
    Directory? akarData,
    Future<String?> Function()? cariClaude,
    PembunuhProses? pembunuh,
    DateTime Function()? sekarang,
  }) : _lingkunganInduk = lingkunganInduk ?? Platform.environment,
       _sekarang = sekarang ?? DateTime.now,
       _pembunuh = pembunuh ?? _bunuhPohon {
    final induk = _lingkunganInduk;
    _akar = akarData ?? _akarDataBawaan(induk);
    _cari =
        cariClaude ??
        () async => cariClaudeExe(
          pathPengaturan: await pathPengaturan?.call(),
          env: induk,
        );
    _log = PenulisLogAnalisaB(
      folder: Directory(_gabung(_akar.path, folderLogAnalisaB)),
      sekarang: _sekarang,
    );
  }

  final Map<String, String> _lingkunganInduk;
  final DateTime Function() _sekarang;
  final PembunuhProses _pembunuh;
  late final Directory _akar;
  late final Future<String?> Function() _cari;
  late final PenulisLogAnalisaB _log;

  /// G4: satu proses per app. Dijaga juga di sini, bukan hanya di ViewModel.
  bool _sibuk = false;
  TokenBatalClaude? _tokenAktif;
  Completer<void>? _selesaiJalan;

  /// Folder kerja yang dipakai (di bawah akar data).
  Directory get folderKerja =>
      Directory(_gabung(_akar.path, folderKerjaAnalisaB));

  /// Folder log yang dipakai.
  Directory get folderLog => _log.folder;

  /// Benar bila environment induk berisi variabel berawalan `ANTHROPIC_`
  /// (peringatan G7). Variabel itu tetap dibuang dari proses anak.
  bool get adaVariabelTerlarangDiInduk =>
      adaVariabelTerlarangDiLingkungan(_lingkunganInduk);

  @override
  Future<HasilMentahClaude> jalankan(PermintaanClaude permintaan) async {
    if (_sibuk) {
      return const HasilMentahClaude(
        akhir: AkhirJalanClaude.gagalMulai,
        galat: 'Sudah ada proses claude yang berjalan.',
      );
    }
    _sibuk = true;
    final selesai = _selesaiJalan = Completer<void>();
    // G12: token jalan dibuat di awal, sebelum pencarian claude, penyiapan
    // folder kerja, dan jeda antarpercobaan, supaya hentikanSemua() yang
    // datang di jendela sebelum Process.start tetap membatalkan jalan.
    final tokenDalam = _tokenAktif = TokenBatalClaude();
    try {
      await _log.bersihkanLama(); // G17
      return await jalankanDenganUlang(
        () => _sekali(permintaan, tokenDalam),
        permintaan.perluUlang,
        token: permintaan.token,
      );
    } finally {
      _tokenAktif = null;
      _sibuk = false;
      selesai.complete();
    }
  }

  @override
  Future<void> hentikanSemua() async {
    _tokenAktif?.batal();
    final selesai = _selesaiJalan;
    if (_sibuk && selesai != null) {
      await selesai.future.timeout(
        const Duration(seconds: 15),
        onTimeout: () {},
      );
    }
  }

  Future<HasilMentahClaude> _sekali(
    PermintaanClaude p,
    TokenBatalClaude tokenDalam,
  ) async {
    final tokenLuar = p.token;
    if ((tokenLuar?.dibatalkan ?? false) || tokenDalam.dibatalkan) {
      return const HasilMentahClaude(akhir: AkhirJalanClaude.dibatalkan);
    }
    final mulai = _sekarang();
    final jam = Stopwatch()..start();

    final pathClaude = await _cari();
    if (tokenDalam.dibatalkan) return _dibatalkanSebelumMulai(jam); // G12
    if (pathClaude == null) {
      return const HasilMentahClaude(
        akhir: AkhirJalanClaude.tidakAda,
        galat: 'claude.exe tidak ditemukan.',
      );
    }

    final List<String> argumen;
    try {
      final berkasSistem = await _siapkanFolderKerja(p);
      // G8: argumen hanya dari konstanta, tidak disalin.
      argumen = argumenClaudeAnalisaB(
        skemaJson: _padatkan(p.teksSkema),
        berkasSistem: berkasSistem,
      );
    } on Object catch (e) {
      return HasilMentahClaude(
        akhir: AkhirJalanClaude.gagalMulai,
        galat: 'Folder kerja gagal disiapkan: ${_ringkas(e)}',
      );
    }

    // G12: batal yang datang selama penyiapan folder kerja.
    if ((tokenLuar?.dibatalkan ?? false) || tokenDalam.dibatalkan) {
      return _dibatalkanSebelumMulai(jam);
    }

    final Process proses;
    try {
      proses = await Process.start(
        pathClaude,
        argumen,
        workingDirectory: folderKerja.path, // G9
        environment: saringLingkunganClaude(_lingkunganInduk), // G7
        includeParentEnvironment: false, // G7
        runInShell: false,
      );
    } on Object catch (e) {
      final hasil = HasilMentahClaude(
        akhir: AkhirJalanClaude.gagalMulai,
        durasi: jam.elapsed,
        galat: 'claude gagal dimulai: ${_ringkas(e)}',
      );
      await _log.tulis(
        // G17
        mulai: mulai,
        pathClaude: pathClaude,
        argumen: const [],
        hasil: hasil,
      );
      return hasil;
    }

    // Prompt lewat stdin sebagai UTF-8 (G10). Galat tulis (proses keluar dini)
    // ditelan: kode keluar dan stderr tetap dilaporkan.
    unawaited(proses.stdin.done.then((_) {}, onError: (Object _) {}));
    unawaited(() async {
      try {
        proses.stdin.encoding = utf8; // G10
        proses.stdin.write(p.prompt);
        await proses.stdin.flush();
        await proses.stdin.close();
      } on Object {
        // Lihat komentar di atas.
      }
    }());

    final keluar = StringBuffer();
    final galatKeluar = StringBuffer();
    const dekoder = Utf8Decoder(allowMalformed: true);
    final Future<void> bacaKeluar = proses.stdout
        .transform(dekoder)
        .forEach(keluar.write)
        .then((_) {}, onError: (Object _) {});
    final Future<void> bacaGalat = proses.stderr
        .transform(dekoder)
        .forEach(galatKeluar.write)
        .then((_) {}, onError: (Object _) {});

    // Balapan: keluar sendiri, waktu habis (G11), atau batal (G12).
    final akhir = Completer<AkhirJalanClaude>();
    void selesaikan(AkhirJalanClaude a) {
      if (!akhir.isCompleted) akhir.complete(a);
    }

    int? kode;
    unawaited(
      proses.exitCode.then((k) {
        kode = k;
        selesaikan(AkhirJalanClaude.selesai);
      }),
    );
    final penjaga = Timer(
      p.batasWaktu ?? batasWaktuAnalisaB, // G11
      () => selesaikan(AkhirJalanClaude.waktuHabis),
    );
    unawaited(
      tokenLuar?.saatBatal.then((_) => selesaikan(AkhirJalanClaude.dibatalkan)),
    );
    unawaited(
      tokenDalam.saatBatal.then((_) => selesaikan(AkhirJalanClaude.dibatalkan)),
    );

    final cara = await akhir.future;
    penjaga.cancel();
    if (cara != AkhirJalanClaude.selesai) {
      await _pembunuh(proses); // G11, G12
      await proses.exitCode.timeout(
        const Duration(seconds: 5),
        onTimeout: () => -1,
      );
    }
    // Pipa bisa tertahan oleh proses cucu yang lolos; jangan menunggu selamanya.
    await Future.wait([bacaKeluar, bacaGalat])
        .timeout(const Duration(seconds: 3), onTimeout: () => <void>[]);

    jam.stop();
    final hasil = HasilMentahClaude(
      akhir: cara,
      kodeKeluar: cara == AkhirJalanClaude.selesai ? kode : null,
      stdout: keluar.toString(),
      stderr: galatKeluar.toString(),
      durasi: jam.elapsed,
    );
    await _log.tulis(
      // G17
      mulai: mulai,
      pathClaude: pathClaude,
      argumen: argumen,
      hasil: hasil,
    );
    return hasil;
  }

  HasilMentahClaude _dibatalkanSebelumMulai(Stopwatch jam) => HasilMentahClaude(
    akhir: AkhirJalanClaude.dibatalkan,
    durasi: jam.elapsed,
  );

  /// Mengosongkan folder kerja lalu menulis salinan aset (G9). Mengembalikan
  /// path berkas prompt sistem.
  Future<String> _siapkanFolderKerja(PermintaanClaude p) async {
    final kerja = folderKerja;
    // Pengaman: hanya folder bernama sesuai konstanta yang boleh dihapus.
    final akhiran = folderKerjaAnalisaB.replaceAll('\\', '/');
    if (!kerja.path.replaceAll('\\', '/').endsWith(akhiran)) {
      throw StateError('Folder kerja tidak sesuai konstanta.');
    }
    for (var i = 0; ; i++) {
      try {
        if (await kerja.exists()) await kerja.delete(recursive: true);
        break;
      } on FileSystemException {
        // Antivirus atau indeks Windows kadang menahan berkas sebentar.
        if (i >= 3) rethrow;
        await Future<void>.delayed(const Duration(milliseconds: 150));
      }
    }
    await kerja.create(recursive: true);
    final sistem = File(_gabung(kerja.path, namaBerkasSistemAnalisaB));
    final skema = File(_gabung(kerja.path, namaBerkasSkemaAnalisaB));
    await sistem.writeAsString(p.teksSistem, encoding: utf8);
    await skema.writeAsString(p.teksSkema, encoding: utf8);
    return sistem.path;
  }
}

/// Membunuh pohon proses. Windows: `taskkill /T /F /PID`; lalu `kill` sebagai
/// cadangan bila taskkill gagal atau tidak ada.
Future<void> _bunuhPohon(Process proses) async {
  if (Platform.isWindows) {
    try {
      await Process.run('taskkill', [
        '/T',
        '/F',
        '/PID',
        '${proses.pid}',
      ]).timeout(const Duration(seconds: 10));
    } on Object {
      // Cadangan di bawah.
    }
  }
  proses.kill(ProcessSignal.sigkill);
}

/// Skema dipadatkan ke satu baris supaya aman sebagai argumen baris perintah.
/// Bila bukan JSON valid, dikirim apa adanya (claude yang akan menolaknya).
String _padatkan(String skema) {
  try {
    return jsonEncode(jsonDecode(skema));
  } on FormatException {
    return skema;
  }
}

Directory _akarDataBawaan(Map<String, String> env) {
  for (final e in env.entries) {
    if (e.key.toUpperCase() == 'LOCALAPPDATA' && e.value.isNotEmpty) {
      return Directory(e.value);
    }
  }
  return Directory.systemTemp;
}

String _gabung(String dasar, String relatif) {
  final sep = Platform.pathSeparator;
  final b = dasar.endsWith('\\') || dasar.endsWith('/')
      ? dasar.substring(0, dasar.length - 1)
      : dasar;
  return '$b$sep${relatif.replaceAll(RegExp(r'[\\/]'), sep)}';
}

String _ringkas(Object e) {
  final s = e is FileSystemException
      ? '${e.message} ${e.osError?.message ?? ''}'
      : '$e';
  return s.trim().length > 200 ? s.trim().substring(0, 200) : s.trim();
}
