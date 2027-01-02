/// Riwayat chat sebagai satu berkas JSON per chat di laptop (CH13-CH15).
library;

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import '../../core/chat/konstanta_chat.dart';
import '../../core/chat/model_chat.dart';
import '../analisa_b/proses_claude.dart';
import 'riwayat_chat.dart';

// CH14: hanya UUID yang boleh menjadi nama berkas yang ditulis atau dihapus.
final RegExp _uuid = RegExp(
  r'^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$',
  caseSensitive: false,
);

/// Nama gambar lampiran: tanpa folder dan tanpa "..".
final RegExp _namaGambar = RegExp(r'^[A-Za-z0-9_-]+\.png$');

/// Riwayat di `%LOCALAPPDATA%\zystock\chat`.
class RiwayatChatBerkas implements RiwayatChat {
  /// [akarData] pengganti `%LOCALAPPDATA%`; [lingkungan] dipakai untuk
  /// mencari folder konfigurasi claude; [hapusBerkas] diganti di tes.
  RiwayatChatBerkas({
    Directory? akarData,
    Map<String, String>? lingkungan,
    Future<void> Function(File berkas)? hapusBerkas,
  }) : _env = lingkungan ?? Platform.environment,
       _hapusBerkas = hapusBerkas ?? _hapus {
    _akar = akarData ?? akarDataClaude(_env);
  }

  final Map<String, String> _env;
  final Future<void> Function(File) _hapusBerkas;
  late final Directory _akar;

  /// Antrean tulis dan hapus, supaya tidak saling menimpa.
  Future<void> _antrean = Future<void>.value();

  static Future<void> _hapus(File f) async => f.delete();

  Future<T> _antre<T>(Future<T> Function() kerja) {
    final hasil = _antrean.then((_) => kerja());
    _antrean = hasil.then((_) {}, onError: (Object _) {});
    return hasil;
  }

  String get _folder => gabungJalur(_akar.path, folderRiwayatChat);

  File _berkas(String id) => File(gabungJalur(_folder, '$id.json'));

  File _gambar(String nama) =>
      File(gabungJalur(gabungJalur(_akar.path, folderGambarChat), nama));

  /// `CLAUDE_CONFIG_DIR` bila ada, selain itu `%USERPROFILE%\.claude`.
  String? get _konfigurasiClaude {
    String? ambil(String nama) {
      for (final e in _env.entries) {
        if (e.key.toUpperCase() == nama && e.value.isNotEmpty) return e.value;
      }
      return null;
    }

    final diatur = ambil('CLAUDE_CONFIG_DIR');
    if (diatur != null) return diatur;
    final profil = ambil('USERPROFILE');
    return profil == null ? null : gabungJalur(profil, '.claude');
  }

  /// CH14: berkas sesi bernama persis `<id>.jsonl` di tiap folder proyek.
  /// Tanpa wildcard. Id yang bukan UUID tidak pernah dicari.
  Future<List<File>> _berkasSesi(String id) async {
    final konfigurasi = _konfigurasiClaude;
    if (konfigurasi == null || !_uuid.hasMatch(id)) return const [];
    final proyek = gabungJalur(konfigurasi, 'projects');
    final jenis = await FileSystemEntity.type(proyek);
    if (jenis == FileSystemEntityType.notFound) return const [];
    final hasil = <File>[];
    await for (final d in Directory(proyek).list(followLinks: false)) {
      if (d is! Directory) continue;
      final f = File(gabungJalur(d.path, '$id.jsonl'));
      if (await f.exists()) hasil.add(f);
    }
    return hasil;
  }

  static Set<String> _sesi(Chat c) => {...c.semuaSesi, ?c.idSesi};

  static Iterable<String> _gambarMilik(Chat c) => [
    for (final p in c.pesan)
      if (p.gambar case final String g when _namaGambar.hasMatch(g)) g,
  ];

  @override
  Future<Chat?> baca(String id) async {
    if (!_uuid.hasMatch(id)) return null;
    return _bacaBerkas(_berkas(id), id);
  }

  /// CH13: berkas rusak dilewati, tidak dihapus.
  Future<Chat?> _bacaBerkas(File f, String id) async {
    try {
      final json = jsonDecode(await f.readAsString());
      if (json is! Map<String, dynamic>) return null;
      final chat = Chat.fromJson(json);
      return chat.id == id ? chat : null;
    } on FormatException {
      return null;
    } on FileSystemException {
      return null;
    }
  }

  @override
  Future<List<Chat>> daftar(String kode) async {
    final folder = Directory(_folder);
    if (!await folder.exists()) return const [];
    final hasil = <Chat>[];
    await for (final f in folder.list(followLinks: false)) {
      if (f is! File) continue;
      final nama = f.uri.pathSegments.last;
      if (!nama.endsWith('.json')) continue;
      final id = nama.substring(0, nama.length - '.json'.length);
      if (!_uuid.hasMatch(id)) continue;
      final chat = await _bacaBerkas(f, id);
      if (chat != null && chat.kode == kode) hasil.add(chat);
    }
    return hasil..sort((a, b) => b.diubah.compareTo(a.diubah));
  }

  @override
  Future<void> simpan(Chat chat) {
    if (!_uuid.hasMatch(chat.id)) {
      throw ArgumentError('Id chat bukan UUID.');
    }
    final isi = jsonEncode(chat.toJson());
    return _antre(() async {
      await Directory(_folder).create(recursive: true);
      // CH13: tulis ke berkas sementara lalu ganti nama.
      final sementara = File('${_berkas(chat.id).path}.tmp');
      await sementara.writeAsString(isi, flush: true);
      await sementara.rename(_berkas(chat.id).path);
    });
  }

  @override
  Future<void> simpanGambar(String nama, List<int> byte) {
    if (!_namaGambar.hasMatch(nama)) {
      throw ArgumentError('Nama gambar tidak sah.');
    }
    return _antre(() async {
      final f = _gambar(nama);
      await f.parent.create(recursive: true);
      await f.writeAsBytes(byte, flush: true);
    });
  }

  @override
  Future<Uint8List?> bacaGambar(String nama) async {
    if (!_namaGambar.hasMatch(nama)) return null;
    try {
      return await _gambar(nama).readAsBytes();
    } on FileSystemException {
      return null;
    }
  }

  @override
  Future<HasilHapus> hapus(String id) {
    if (!_uuid.hasMatch(id)) throw ArgumentError('Id chat bukan UUID.');
    return _antre(() => _hapusSatu(id));
  }

  Future<HasilHapus> _hapusSatu(String id) async {
    final f = _berkas(id);
    final chat = await _bacaBerkas(f, id);
    if (chat == null) return const HasilHapus();
    final tersisa = <String>[];
    for (final sesi in _sesi(chat)) {
      try {
        for (final b in await _berkasSesi(sesi)) {
          await _hapusBerkas(b);
        }
      } on FileSystemException {
        tersisa.add('sesi $sesi');
      }
    }
    for (final nama in _gambarMilik(chat)) {
      try {
        final g = _gambar(nama);
        if (await g.exists()) await _hapusBerkas(g);
      } on FileSystemException {
        tersisa.add('gambar $nama');
      }
    }
    // Riwayat dihapus terakhir: selama masih ada yang tersisa, catatannya
    // disimpan supaya bisa dicoba lagi.
    if (tersisa.isNotEmpty) {
      return HasilHapus(tersisa: [...tersisa, 'riwayat']);
    }
    try {
      // Sisa simpan yang gagal juga berisi percakapan.
      final sementara = File('${f.path}.tmp');
      if (await sementara.exists()) await _hapusBerkas(sementara);
      await _hapusBerkas(f);
    } on FileSystemException {
      return const HasilHapus(tersisa: ['riwayat']);
    }
    return const HasilHapus();
  }

  @override
  Future<HasilHapus> hapusSemua(String kode) async {
    final tersisa = <String>[];
    for (final c in await daftar(kode)) {
      tersisa.addAll((await hapus(c.id)).tersisa);
    }
    return HasilHapus(tersisa: tersisa);
  }

  @override
  Future<int?> ukuran(String kode) async {
    try {
      var jumlah = 0;
      for (final c in await daftar(kode)) {
        jumlah += await _berkas(c.id).length();
        for (final nama in _gambarMilik(c)) {
          final g = _gambar(nama);
          if (await g.exists()) jumlah += await g.length();
        }
        for (final sesi in _sesi(c)) {
          for (final b in await _berkasSesi(sesi)) {
            jumlah += await b.length();
          }
        }
      }
      return jumlah;
    } on FileSystemException {
      return null;
    }
  }
}
