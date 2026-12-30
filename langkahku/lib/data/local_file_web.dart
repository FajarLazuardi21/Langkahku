// Pengganti stub untuk web: penyimpanan berkas lokal tidak tersedia,
// pengguna tetap dapat menyalin & menempelkan teks JSON/CSV.

Future<String> defaultExportDir() async => '';

Future<String> saveTextFile(String fileName, String content) async {
  throw UnsupportedError('Simpan berkas langsung tidak tersedia di web.');
}

Future<String?> readTextFile(String path) async => null;
