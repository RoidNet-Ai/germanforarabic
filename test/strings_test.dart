import 'package:germanforarabic/core/config/app_config.dart';
import 'package:germanforarabic/core/strings.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('every key exists in every locale and none is empty', () {
    final en = S.debugKeys('en');
    for (final l in kLocales) {
      expect(S.debugKeys(l), en, reason: l);
      for (final k in en) {
        expect(S(l).t(k).trim().isNotEmpty, isTrue, reason: '$l $k');
      }
    }
  });
  test('app name matches AppConfig in each locale', () {
    expect(S('en').t('app_name'), AppConfig.appNameEn);
    expect(S('ar').t('app_name'), AppConfig.appNameAr);
  });
}
