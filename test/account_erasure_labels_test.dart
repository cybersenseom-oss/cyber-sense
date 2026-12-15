import 'package:cyber_sense/core/localization/generated/app_localizations_ar.dart';
import 'package:cyber_sense/core/localization/generated/app_localizations_en.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('English copy separates soft disable from permanent erase', () {
    final s = SEn();
    expect(s.deleteUser.toLowerCase(), contains('disable'));
    expect(s.eraseUser.toLowerCase(), contains('erase'));
    expect(s.confirmDelete.toLowerCase(), contains('soft'));
    expect(s.confirmEraseUser.toLowerCase(), contains('permanently'));
    expect(s.deleteAccountConfirm.toLowerCase(), contains('anonymized'));
    expect(s.deleteUser == s.eraseUser, isFalse);
  });

  test('Arabic copy separates soft disable from permanent erase', () {
    final s = SAr();
    expect(s.deleteUser, contains('تعطيل'));
    expect(s.eraseUser, contains('محو'));
    expect(s.confirmDelete, contains('محواً'));
    expect(s.confirmEraseUser, contains('نهائياً'));
    expect(s.deleteAccount, contains('محو'));
    expect(s.deleteUser == s.eraseUser, isFalse);
  });
}
