import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Akun pengguna yang tersimpan di database lokal perangkat.
/// Kata sandi tidak pernah disimpan apa adanya — hanya hash SHA-256 + salt unik.
class Account {
  const Account({
    required this.id,
    required this.name,
    required this.email,
    required this.salt,
    required this.passwordHash,
    required this.createdAt,
  });

  final String id;
  final String name;
  final String email;
  final String salt;
  final String passwordHash;
  final DateTime createdAt;

  String get initials {
    final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return 'LK';
    if (parts.length == 1) return parts.first.substring(0, parts.first.length.clamp(0, 2)).toUpperCase();
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'email': email,
    'salt': salt,
    'passwordHash': passwordHash,
    'createdAt': createdAt.toIso8601String(),
  };

  factory Account.fromJson(Map<String, dynamic> json) => Account(
    id: json['id'] as String? ?? '',
    name: json['name'] as String? ?? 'Pengguna',
    email: json['email'] as String? ?? '',
    salt: json['salt'] as String? ?? '',
    passwordHash: json['passwordHash'] as String? ?? '',
    createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '') ?? DateTime.now(),
  );
}

class AuthException implements Exception {
  const AuthException(this.message);
  final String message;

  @override
  String toString() => message;
}

/// Database lokal berbasis berkas/preferensi perangkat yang bekerja di
/// Android, iOS, desktop, maupun web (localStorage).
///
/// Menyimpan:
/// - `accounts`: daftar akun + hash kata sandi
/// - `activeAccountId`: sesi login aktif (tetap ingat saat aplikasi dibuka lagi)
/// - `records`: data jurnal per akun, diisolasi sehingga akun berbeda tidak
///   saling menimpa dan data lama tidak hilang setelah keluar/masuk kembali.
class LocalDatabase {
  LocalDatabase._();
  static final LocalDatabase instance = LocalDatabase._();

  static const _storageKey = 'langkahku.database.v1';
  static const _schemaVersion = 1;

  SharedPreferences? _prefs;
  Map<String, dynamic> _db = _emptyDb();

  static Map<String, dynamic> _emptyDb() => {
    'version': _schemaVersion,
    'accounts': <Map<String, dynamic>>[],
    'activeAccountId': null,
    'records': <String, dynamic>{},
  };

  bool _initialized = false;

  /// Mengosongkan database lokal & cache memori (dipakai pada pengujian).
  Future<void> resetForTesting() async {
    _prefs = await SharedPreferences.getInstance();
    await _prefs!.remove(_storageKey);
    _db = _emptyDb();
    _initialized = true;
  }

  Future<void> init() async {
    if (_initialized) return;
    _prefs = await SharedPreferences.getInstance();
    final raw = _prefs!.getString(_storageKey);
    if (raw != null && raw.isNotEmpty) {
      try {
        final decoded = jsonDecode(raw);
        if (decoded is Map<String, dynamic> &&
            (decoded['version'] as num?)?.toInt() == _schemaVersion) {
          _db = decoded;
          _db.putIfAbsent('accounts', () => <Map<String, dynamic>>[]);
          _db.putIfAbsent('records', () => <String, dynamic>{});
        }
      } catch (_) {
        _db = _emptyDb();
      }
    }
    _initialized = true;
  }

  List<Account> get accounts => (_db['accounts'] as List)
      .whereType<Map<String, dynamic>>()
      .map(Account.fromJson)
      .toList(growable: false);

  bool get hasAccounts => accounts.isNotEmpty;

  Account? get activeAccount {
    final id = _db['activeAccountId'] as String?;
    if (id == null) return null;
    for (final account in accounts) {
      if (account.id == id) return account;
    }
    return null;
  }

  static String normalizeEmail(String raw) => raw.trim().toLowerCase();

  static String hashPassword(String password, String salt) =>
      sha256.convert(utf8.encode('$salt:$password')).toString();

  static String _newSalt() {
    final bytes = List<int>.generate(16, (_) => Random.secure().nextInt(256));
    return base64Url.encode(bytes);
  }

  static String _newId() =>
      '${DateTime.now().microsecondsSinceEpoch}-${_newSalt().replaceAll('=', '')}';

  Future<void> _commit() async {
    if (_prefs == null) await init();
    await _prefs!.setString(_storageKey, jsonEncode(_db));
  }

  /// Membuat akun baru sekaligus menjadikannya sesi aktif.
  Future<Account> register({
    required String name,
    required String email,
    required String password,
  }) async {
    await init();
    final cleanName = name.trim().replaceAll(RegExp(r'\s+'), ' ');
    final cleanEmail = normalizeEmail(email);
    if (cleanName.length < 2) {
      throw const AuthException('Nama minimal 2 karakter.');
    }
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(cleanEmail)) {
      throw const AuthException('Masukkan alamat email yang valid.');
    }
    if (password.length < 6) {
      throw const AuthException('Kata sandi minimal 6 karakter.');
    }
    if (accounts.any((a) => a.email == cleanEmail)) {
      throw const AuthException('Email ini sudah terdaftar. Silakan masuk.');
    }

    final salt = _newSalt();
    final account = Account(
      id: _newId(),
      name: cleanName,
      email: cleanEmail,
      salt: salt,
      passwordHash: hashPassword(password, salt),
      createdAt: DateTime.now(),
    );
    final list = List<Map<String, dynamic>>.from(_db['accounts'] as List);
    list.add(account.toJson());
    _db['accounts'] = list;
    _db['activeAccountId'] = account.id;
    (_db['records'] as Map<String, dynamic>).putIfAbsent(account.id, () => {});
    await _commit();
    return account;
  }

  /// Memverifikasi kredensial dan membuka sesi akun tersebut.
  Future<Account> login({
    required String email,
    required String password,
  }) async {
    await init();
    final cleanEmail = normalizeEmail(email);
    if (cleanEmail.isEmpty || password.isEmpty) {
      throw const AuthException('Isi email dan kata sandi terlebih dahulu.');
    }
    for (final json in (_db['accounts'] as List).whereType<Map<String, dynamic>>()) {
      final account = Account.fromJson(json);
      if (account.email != cleanEmail) continue;
      final candidate = hashPassword(password, account.salt);
      if (candidate != account.passwordHash) {
        throw const AuthException('Kata sandi tidak sesuai.');
      }
      _db['activeAccountId'] = account.id;
      await _commit();
      return account;
    }
    throw const AuthException('Akun tidak ditemukan. Silakan daftar dahulu.');
  }

  /// Mengakhiri sesi tanpa menghapus data jurnal akun.
  Future<void> logout() async {
    await init();
    _db['activeAccountId'] = null;
    await _commit();
  }

  /// Menghapus akun beserta seluruh jurnalnya.
  Future<void> deleteAccount(String accountId) async {
    await init();
    final list = (_db['accounts'] as List)
        .whereType<Map<String, dynamic>>()
        .where((a) => a['id'] != accountId)
        .toList();
    _db['accounts'] = list;
    (_db['records'] as Map<String, dynamic>).remove(accountId);
    if (_db['activeAccountId'] == accountId) _db['activeAccountId'] = null;
    await _commit();
  }

  /// Membaca snapshot jurnal milik satu akun.
  Map<String, dynamic>? readRecords(String accountId) {
    final value = (_db['records'] as Map<String, dynamic>)[accountId];
    return value is Map<String, dynamic> ? Map<String, dynamic>.from(value) : null;
  }

  /// Menyimpan snapshot jurnal milik satu akun ke perangkat.
  Future<void> writeRecords(String accountId, Map<String, dynamic> data) async {
    await init();
    (_db['records'] as Map<String, dynamic>)[accountId] = data;
    await _commit();
  }
}
