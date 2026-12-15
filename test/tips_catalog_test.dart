import 'package:cyber_sense/core/localization/generated/app_localizations_en.dart';
import 'package:cyber_sense/features/tips/tips_catalog.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('maps API tip rows into TipItem cards', () {
    final tip = tipFromApi({
      'id': '11111111-1111-1111-1111-111111111111',
      'title': 'Verify links',
      'body': 'Preview destinations first.\n\nType known sites yourself.\nAvoid stranger short links.',
      'language': 'en',
    });
    expect(tip.id, '11111111-1111-1111-1111-111111111111');
    expect(tip.title, 'Verify links');
    expect(tip.summary, contains('Preview destinations'));
    expect(tip.actions, contains('Type known sites yourself.'));
  });

  test('tipsFromApi preserves order and ids', () {
    final tips = tipsFromApi([
      {'id': 'a', 'title': 'One', 'body': 'Body one'},
      {'id': 'b', 'title': 'Two', 'body': 'Body two'},
    ]);
    expect(tips.map((t) => t.id).toList(), ['a', 'b']);
  });

  test('sample catalog has six essential tips', () {
    final tips = sampleTips(SEn());
    expect(tips, hasLength(6));
    expect(tips.map((t) => t.id).toList(), ['email', 'links', 'private', 'download', 'updates', 'whatsapp']);
  });
}
