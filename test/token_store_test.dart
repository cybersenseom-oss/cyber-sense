import 'package:cyber_sense/core/storage/token_store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('secure store saves and reads without writing preferences', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final vault = MemorySecureVault();
    final store = SecureTokenStore(vault: vault, preferences: prefs);

    await store.save(access: 'access-1', refresh: 'refresh-1');
    await store.saveGuest('guest-1');

    expect(await store.readAccess(), 'access-1');
    expect(await store.readRefresh(), 'refresh-1');
    expect(await store.readGuest(), 'guest-1');
    expect(prefs.getString(SecureTokenStore.accessKey), isNull);
    expect(prefs.getString(SecureTokenStore.refreshKey), isNull);
    expect(prefs.getString(SecureTokenStore.guestKey), isNull);
  });

  test('secure store fails closed and never writes preferences', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final vault = MemorySecureVault()..failWrites = true;
    final store = SecureTokenStore(vault: vault, preferences: prefs);

    await expectLater(
      store.save(access: 'access-2', refresh: 'refresh-2'),
      throwsA(isA<TokenStorageException>()),
    );
    await expectLater(
      store.saveGuest('guest-2'),
      throwsA(isA<TokenStorageException>()),
    );
    expect(prefs.getString(SecureTokenStore.accessKey), isNull);
    expect(prefs.getString(SecureTokenStore.refreshKey), isNull);
    expect(prefs.getString(SecureTokenStore.guestKey), isNull);
    expect(vault.values, isEmpty);
  });

  test('legacy preferences tokens migrate into secure storage then leave prefs', () async {
    SharedPreferences.setMockInitialValues({
      SecureTokenStore.accessKey: 'legacy-access',
      SecureTokenStore.refreshKey: 'legacy-refresh',
      SecureTokenStore.guestKey: 'legacy-guest',
    });
    final prefs = await SharedPreferences.getInstance();
    final vault = MemorySecureVault();
    final store = SecureTokenStore(vault: vault, preferences: prefs);

    expect(await store.readAccess(), 'legacy-access');
    expect(await store.readRefresh(), 'legacy-refresh');
    expect(await store.readGuest(), 'legacy-guest');
    expect(vault.values[SecureTokenStore.accessKey], 'legacy-access');
    expect(vault.values[SecureTokenStore.refreshKey], 'legacy-refresh');
    expect(vault.values[SecureTokenStore.guestKey], 'legacy-guest');
    expect(prefs.getString(SecureTokenStore.accessKey), isNull);
    expect(prefs.getString(SecureTokenStore.refreshKey), isNull);
    expect(prefs.getString(SecureTokenStore.guestKey), isNull);
  });

  test('failed migration does not delete the legacy preference copy', () async {
    SharedPreferences.setMockInitialValues({
      SecureTokenStore.accessKey: 'legacy-access',
    });
    final prefs = await SharedPreferences.getInstance();
    final vault = MemorySecureVault()..failWrites = true;
    final store = SecureTokenStore(vault: vault, preferences: prefs);

    await expectLater(store.readAccess(), throwsA(isA<TokenStorageException>()));
    expect(prefs.getString(SecureTokenStore.accessKey), 'legacy-access');
  });
}
