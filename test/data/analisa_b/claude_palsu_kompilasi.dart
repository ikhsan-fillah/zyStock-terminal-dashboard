import 'dart:io';

/// Mengompilasi `claude_palsu.dart` menjadi .exe di [folder] sekali per proses
/// tes. Mengembalikan path berkasnya.
Future<String> kompilasiClaudePalsu(Directory folder) async {
  await folder.create(recursive: true);
  final exe =
      '${folder.path}${Platform.pathSeparator}claude${Platform.isWindows ? '.exe' : ''}';
  final r = await Process.run('dart', [
    'compile',
    'exe',
    'test/data/analisa_b/claude_palsu.dart',
    '-o',
    exe,
  ], runInShell: Platform.isWindows);
  if (r.exitCode != 0) {
    throw StateError(
      'Gagal mengompilasi claude palsu: ${r.stdout}\n${r.stderr}',
    );
  }
  return exe;
}
