import 'package:flutter/foundation.dart';
import 'package:purchases_flutter/purchases_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'iap_config.dart';

/// The Pro state, fail-closed.
///
/// The gate is always `!isPro`: it is never conditioned on RevenueCat being
/// configured, so a missing key leaves free content open and paid content
/// locked, and a cached entitlement still unlocks a paid user who is offline.
/// A failed check is a locked app, never an open one.
class Billing {
  Billing._();

  static const String _cacheKey = 'pro_entitlement';
  static const String _bonusKey = 'bonus_questions';
  static const String _bonusLessonKey = 'bonus_lessons';

  static final ValueNotifier<bool> isPro = ValueNotifier<bool>(false);
  static bool configured = false;
  static String? lastError;

  /// Extra free questions a person earned by watching a rewarded ad. Kept in
  /// the store rather than in a widget so the offer survives a restart.
  static int bonusQuestions = 0;
  static int bonusLessons = 0;

  static bool get gating => !isPro.value;

  static Future<void> start() async {
    final prefs = await SharedPreferences.getInstance();
    isPro.value = prefs.getBool(_cacheKey) ?? false;
    bonusQuestions = prefs.getInt(_bonusKey) ?? 0;
    bonusLessons = prefs.getInt(_bonusLessonKey) ?? 0;
    configured = !kIsWeb && IapConfig.revenueCatApiKey.isNotEmpty;
    if (!configured) {
      debugPrint('Billing: unconfigured (no SDK key), gate stays closed');
      return;
    }
    try {
      await Purchases.configure(PurchasesConfiguration(IapConfig.revenueCatApiKey));
      final info = await Purchases.getCustomerInfo();
      await _apply(info, prefs);
      debugPrint('Billing: ready pro=${isPro.value}');
    } catch (e) {
      lastError = '$e';
      debugPrint('Billing: init failed, cached pro=${isPro.value}');
    }
  }

  static Future<void> _apply(CustomerInfo info, SharedPreferences prefs) async {
    final active = info.entitlements.all[IapConfig.entitlementId]?.isActive ?? false;
    isPro.value = active;
    await prefs.setBool(_cacheKey, active);
  }

  /// Test hooks: let a widget test render the paywall without a store.
  @visibleForTesting
  static List<Package>? debugPackages;

  @visibleForTesting
  static List<Package>? debugDiscountPackages;

  static Future<void> addBonusQuestions(int count) async {
    if (count <= 0) return;
    bonusQuestions += count;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_bonusKey, bonusQuestions);
  }

  static Future<void> addBonusLesson() async {
    bonusLessons += 1;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_bonusLessonKey, bonusLessons);
  }

  /// The packages of one offering, in the order the config lists them. Empty
  /// when billing is unconfigured or the store has nothing yet; the screen then
  /// says so instead of inventing a price.
  static Future<List<Package>> packagesFor(String offeringId) async {
    if (offeringId == IapConfig.discountOfferingId && debugDiscountPackages != null) {
      return debugDiscountPackages!;
    }
    if (offeringId == IapConfig.defaultOfferingId && debugPackages != null) {
      return debugPackages!;
    }
    if (!configured) return const [];
    try {
      final offerings = await Purchases.getOfferings();
      final offering = offerings.getOffering(offeringId) ??
          (offeringId == IapConfig.defaultOfferingId ? offerings.current : null);
      if (offering == null) return const [];
      final available = offering.availablePackages;
      if (available.isEmpty) return const [];
      final ordered = <Package>[];
      for (final id in [
        ...IapConfig.productIds,
        IapConfig.yearlyDiscount,
        IapConfig.lifetimeDiscount,
      ]) {
        for (final p in available) {
          final storeId = p.storeProduct.identifier;
          if (storeId == id ||
              storeId.startsWith('$id:') ||
              storeId.endsWith('.$id')) {
            if (!ordered.any((o) => o.storeProduct.identifier == storeId)) {
              ordered.add(p);
            }
          }
        }
      }
      return ordered.isEmpty ? available : ordered;
    } catch (e) {
      lastError = '$e';
      return const [];
    }
  }

  static Future<List<Package>> packages() => packagesFor(IapConfig.defaultOfferingId);

  static Future<bool> purchase(Package package) async {
    if (!configured) return false;
    try {
      final result = await Purchases.purchase(PurchaseParams.package(package));
      final prefs = await SharedPreferences.getInstance();
      await _apply(result.customerInfo, prefs);
      return isPro.value;
    } catch (e) {
      lastError = '$e';
      return false;
    }
  }

  static Future<bool> restore() async {
    if (!configured) return isPro.value;
    try {
      final info = await Purchases.restorePurchases();
      final prefs = await SharedPreferences.getInstance();
      await _apply(info, prefs);
      return isPro.value;
    } catch (e) {
      lastError = '$e';
      return false;
    }
  }
}
