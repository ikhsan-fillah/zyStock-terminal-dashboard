import 'dart:io';

/// Mengompilasi `claude_palsu.dart` menjadi .exe di [folder] sekali per proses
/// tes. Mengembalikan path berkasnya. [sumber] menunjuk program palsu lain
/// (mis. untuk chat).
Future<String> kompilasiClaudePalsu(
  Directory folder, {
  String sumber = 'test/data/analisa_b/claude_palsu.dart',
}) async {
  await folder.create(recursive: true);
  final exe =
      '${folder.path}${Platform.pathSeparator}claude${Platform.isWindows ? '.exe' : ''}';
  final r = await Process.run('dart', [
    'compile',
    'exe',
    sumber,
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
