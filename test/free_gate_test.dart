import 'package:flutter_test/flutter_test.dart';
import 'package:germanforarabic/core/billing.dart';
import 'package:germanforarabic/core/free_gate.dart';

void main() {
  setUp(() {
    Billing.isPro.value = false;
  });

  test('free tier is 35 percent of a section', () {
    expect(freeLimit(100), 35);
    expect(freeLimit(24), 9);
    expect(freeLimit(10), 4);
    expect(freeLimit(2), 1);
  });

  test('free tier is capped at 100 per section', () {
    expect(freeLimit(400), 100);
    expect(freeLimit(1000), 100);
  });

  test('bonus questions add to the free limit', () {
    expect(freeLimit(24, bonus: 10), 19);
    expect(freeLimit(400, bonus: 10), 110);
  });

  test('pro opens the whole section', () {
    Billing.isPro.value = true;
    expect(freeLimit(400), 400);
    expect(freeLimit(24), 24);
  });

  test('sectionGated is true only when something is locked', () {
    expect(sectionGated(24), isTrue);
    expect(sectionGated(2), isTrue);
    Billing.isPro.value = true;
    expect(sectionGated(24), isFalse);
  });
}
