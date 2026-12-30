import 'dart:io';

/// Penyimpanan berkas lokal untuk perangkat mobile/desktop.
/// Tidak memerlukan izin tambahan saat menulis ke direktori unduhan publik
/// atau direktori kerja aplikasi.

Future<String> defaultExportDir() async {
  final candidates = [
    '/storage/emulated/0/Download',
    '${Platform.environment['HOME'] ?? ''}/Downloads',
    Directory.current.path,
  ];
  for (final path in candidates) {
    if (path.isEmpty) continue;
    final dir = Directory(path);
    if (await dir.exists()) return dir.path;
  }
  return Directory.current.path;
}

Future<String> saveTextFile(String fileName, String content) async {
  final dir = await defaultExportDir();
  final file = File('$dir/$fileName');
  await file.writeAsString(content);
  return file.path;
}

Future<String?> readTextFile(String path) async {
  final file = File(path.trim());
  if (!await file.exists()) return null;
  return file.readAsString();
}
