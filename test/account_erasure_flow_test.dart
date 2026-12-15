import 'package:cyber_sense/core/network/api_exception.dart';
import 'package:cyber_sense/data/mock/mock_store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    MockStore.latency = Duration.zero;
  });

  Future<({MockStore store, MockAccountRepository accounts, MockAuthRepository auth, String adminToken})> _admin() async {
    final prefs = await SharedPreferences.getInstance();
    final store = MockStore(prefs);
    await store.load();
    final auth = MockAuthRepository(store);
    final challenge = await auth.login(email: 'admin@cybersense.app', password: 'Admin#2026', deviceName: 'test');
    final result = await auth.verifyOtp(challengeId: challenge.id, code: store.peekOtpCode(challenge.id)!, deviceName: 'test');
    return (store: store, accounts: MockAccountRepository(store), auth: auth, adminToken: result.accessToken!);
  }

  test('soft delete keeps identity while erase anonymizes and blocks peer-admin erase', () async {
    final ctx = await _admin();
    final users = await ctx.accounts.users(ctx.adminToken);
    final target = users.firstWhere((u) => u.email == 'user@cybersense.app');
    final peerAdmin = users.firstWhere((u) => u.email == 'admin@cybersense.app' || u.isAdmin);
    expect(peerAdmin.isAdmin, isTrue);

    // Soft-delete: login blocked marker, identity retained.
    final soft = await ctx.accounts.updateUser(ctx.adminToken, target.id, delete: true);
    expect(soft.email, 'user@cybersense.app');
    expect(soft.fullName, 'Lina Haddad');
    final afterSoft = ctx.store.users.firstWhere((u) => u.id == target.id);
    expect(afterSoft.deletedAt, isNotNull);
    expect(afterSoft.isActive, isFalse);
    expect(afterSoft.email, 'user@cybersense.app');

    // Re-seed a fresh active user for erase path.
    SharedPreferences.setMockInitialValues({});
    final fresh = await _admin();
    final eraseTarget = (await fresh.accounts.users(fresh.adminToken)).firstWhere((u) => u.email == 'user@cybersense.app');
    await fresh.accounts.eraseUser(fresh.adminToken, eraseTarget.id);
    final erased = fresh.store.users.firstWhere((u) => u.id == eraseTarget.id);
    expect(erased.deletedAt, isNotNull);
    expect(erased.isActive, isFalse);
    expect(erased.fullName, 'Deleted User');
    expect(erased.email, 'erased.${eraseTarget.id}@erased.invalid');

    // Cannot erase another admin (Huda) or self.
    final huda = fresh.store.users.firstWhere((u) => u.email == 'huda@cybersense.app');
    final self = fresh.store.users.firstWhere((u) => u.email == 'admin@cybersense.app');
    await expectLater(fresh.accounts.eraseUser(fresh.adminToken, huda.id), throwsA(isA<ApiException>()));
    await expectLater(fresh.accounts.eraseUser(fresh.adminToken, self.id), throwsA(isA<ApiException>()));
  });

  test('self erase anonymizes the signed-in account', () async {
    final prefs = await SharedPreferences.getInstance();
    final store = MockStore(prefs);
    await store.load();
    final auth = MockAuthRepository(store);
    final challenge = await auth.login(email: 'user@cybersense.app', password: 'User#2026', deviceName: 'test');
    final result = await auth.verifyOtp(challengeId: challenge.id, code: store.peekOtpCode(challenge.id)!, deviceName: 'test');
    final userId = result.user!.id;
    await auth.deleteAccount(result.accessToken!);
    final erased = store.users.firstWhere((u) => u.id == userId);
    expect(erased.deletedAt, isNotNull);
    expect(erased.fullName, 'Deleted User');
    expect(erased.email, 'erased.$userId@erased.invalid');
  });

  test('deactivate and ban keep identity fields', () async {
    final ctx = await _admin();
    final target = (await ctx.accounts.users(ctx.adminToken)).firstWhere((u) => u.email == 'user@cybersense.app');
    final deactivated = await ctx.accounts.updateUser(ctx.adminToken, target.id, isActive: false);
    expect(deactivated.isActive, isFalse);
    expect(deactivated.email, 'user@cybersense.app');
    final banned = await ctx.accounts.updateUser(ctx.adminToken, target.id, isBanned: true);
    expect(banned.isBanned, isTrue);
    expect(banned.email, 'user@cybersense.app');
    final row = ctx.store.users.firstWhere((u) => u.id == target.id);
    expect(row.deletedAt, isNull);
    expect(row.fullName, 'Lina Haddad');
  });
}
