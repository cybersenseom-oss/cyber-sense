import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

class TokenStorageException implements Exception {
  TokenStorageException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Narrow vault used so tests can simulate Secure Storage success and failure.
abstract class SecureVault {
  Future<String?> read(String key);

  Future<void> write(String key, String value);

  Future<void> delete(String key);
}

class FlutterSecureVault implements SecureVault {
  FlutterSecureVault([FlutterSecureStorage? storage]) : _storage = storage ?? const FlutterSecureStorage();

  final FlutterSecureStorage _storage;

  @override
  Future<void> delete(String key) => _storage.delete(key: key);

  @override
  Future<String?> read(String key) => _storage.read(key: key);

  @override
  Future<void> write(String key, String value) => _storage.write(key: key, value: value);
}

class MemorySecureVault implements SecureVault {
  final Map<String, String> values = {};

  bool failWrites = false;
  bool failReads = false;
  bool failDeletes = false;

  @override
  Future<void> delete(String key) async {
    if (failDeletes) {
      throw TokenStorageException('Secure storage is unavailable.');
    }
    values.remove(key);
  }

  @override
  Future<String?> read(String key) async {
    if (failReads) {
      throw TokenStorageException('Secure storage is unavailable.');
    }
    return values[key];
  }

  @override
  Future<void> write(String key, String value) async {
    if (failWrites) {
      throw TokenStorageException('Secure storage is unavailable.');
    }
    values[key] = value;
  }
}

abstract class TokenStore {
  Future<String?> readAccess();

  Future<String?> readRefresh();

  Future<void> save({required String access, required String refresh});

  Future<void> clear();

  Future<String?> readGuest();

  Future<void> saveGuest(String token);

  Future<void> clearGuest();
}

class MemoryTokenStore implements TokenStore {
  String? _access;
  String? _refresh;
  String? _guest;

  @override
  Future<void> clear() async {
    _access = null;
    _refresh = null;
  }

  @override
  Future<void> clearGuest() async {
    _guest = null;
  }

  @override
  Future<String?> readAccess() async => _access;

  @override
  Future<String?> readGuest() async => _guest;

  @override
  Future<String?> readRefresh() async => _refresh;

  @override
  Future<void> save({required String access, required String refresh}) async {
    _access = access;
    _refresh = refresh;
  }

  @override
  Future<void> saveGuest(String token) async {
    _guest = token;
  }
}

class SecureTokenStore implements TokenStore {
  SecureTokenStore({SecureVault? vault, SharedPreferences? preferences})
      : _vault = vault ?? FlutterSecureVault(),
        _preferences = preferences;

  final SecureVault _vault;
  SharedPreferences? _preferences;

  static const accessKey = 'cs_access';
  static const refreshKey = 'cs_refresh';
  static const guestKey = 'cs_guest_token';

  Future<SharedPreferences> get _prefs async => _preferences ??= await SharedPreferences.getInstance();

  @override
  Future<void> clear() async {
    try {
      await _vault.delete(accessKey);
      await _vault.delete(refreshKey);
    } catch (_) {
      throw TokenStorageException('Secure storage is unavailable. Sign in again after storage is available.');
    }
    await _removeLegacyPrefs([accessKey, refreshKey]);
  }

  @override
  Future<void> clearGuest() async {
    try {
      await _vault.delete(guestKey);
    } catch (_) {
      throw TokenStorageException('Secure storage is unavailable. Guest session could not be cleared safely.');
    }
    await _removeLegacyPrefs([guestKey]);
  }

  @override
  Future<String?> readAccess() => _readMigrating(accessKey);

  @override
  Future<String?> readGuest() => _readMigrating(guestKey);

  @override
  Future<String?> readRefresh() => _readMigrating(refreshKey);

  @override
  Future<void> save({required String access, required String refresh}) async {
    try {
      await _vault.write(accessKey, access);
      await _vault.write(refreshKey, refresh);
    } catch (_) {
      throw TokenStorageException('Secure storage is unavailable. Tokens were not saved. Sign in again when storage is available.');
    }
    await _removeLegacyPrefs([accessKey, refreshKey]);
  }

  @override
  Future<void> saveGuest(String token) async {
    try {
      await _vault.write(guestKey, token);
    } catch (_) {
      throw TokenStorageException('Secure storage is unavailable. Guest session was not saved.');
    }
    await _removeLegacyPrefs([guestKey]);
  }

  Future<String?> _readMigrating(String key) async {
    try {
      final secure = await _vault.read(key);
      if (secure != null && secure.isNotEmpty) {
        await _removeLegacyPrefs([key]);
        return secure;
      }
    } catch (_) {
      throw TokenStorageException('Secure storage is unavailable. Stored credentials could not be read.');
    }

    final prefs = await _prefs;
    final legacy = prefs.getString(key);
    if (legacy == null || legacy.isEmpty) {
      return null;
    }
    try {
      await _vault.write(key, legacy);
    } catch (_) {
      throw TokenStorageException('Secure storage is unavailable. Legacy credentials could not be migrated.');
    }
    await prefs.remove(key);
    return legacy;
  }

  Future<void> _removeLegacyPrefs(List<String> keys) async {
    final prefs = await _prefs;
    for (final key in keys) {
      await prefs.remove(key);
    }
  }
}

class ActiveTokenStore implements TokenStore {
  ActiveTokenStore(this.current);

  TokenStore current;

  @override
  Future<void> clear() => current.clear();

  @override
  Future<void> clearGuest() => current.clearGuest();

  @override
  Future<String?> readAccess() => current.readAccess();

  @override
  Future<String?> readGuest() => current.readGuest();

  @override
  Future<String?> readRefresh() => current.readRefresh();

  @override
  Future<void> save({required String access, required String refresh}) {
    return current.save(access: access, refresh: refresh);
  }

  @override
  Future<void> saveGuest(String token) => current.saveGuest(token);
}
