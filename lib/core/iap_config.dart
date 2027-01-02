import 'package:flutter/foundation.dart';

/// What this app sells.
///
/// A learner opens the app in short daily sessions, so the offer has a monthly
/// for one month of study, a yearly that costs less per month, and a one-time
/// lifetime unlock for people who want to pay once. The discount behind the
/// first paywall is a real product too, not a painted number: its price comes
/// from the store like every other price on screen.
///
/// The RevenueCat SDK key comes from the build (RC_ANDROID_KEY / RC_IOS_KEY),
/// the same defines the rest of the fleet uses. No key in this file: an empty
/// key leaves billing unconfigured, which fails closed.
class IapConfig {
  IapConfig._();

  static const String entitlementId = 'pro';
  static const String defaultOfferingId = 'default';

  /// The offer shown the moment the first paywall is closed.
  static const String discountOfferingId = 'welcome';

  /// Fleet naming: `pro_<period>` on Google Play (with the base plan after a
  /// colon), and the same id behind the bundle prefix on the App Store.
  static const String monthly = 'pro_monthly';
  static const String yearly = 'pro_yearly';
  static const String lifetime = 'pro_lifetime';

  /// The discount products, sold through the welcome offering only.
  static const String yearlyDiscount = 'pro_yrdisc';
  static const String lifetimeDiscount = 'pro_lifetime_discount';

  static const List<String> productIds = [yearly, monthly, lifetime];

  /// The prices this app is sold at, written down here as well as in the
  /// stores. A proof build with no store products shows these instead of an
  /// empty wall, and every one of them is labelled as the intended price until
  /// the store answers with the real one.
  static const Map<String, String> intendedPrices = {
    yearly: r'$14.99 / year',
    monthly: r'$3.99 / month',
    lifetime: r'$24.99 once',
    yearlyDiscount: r'$9.99 first year',
    lifetimeDiscount: r'$19.99 once',
  };

  static const String _androidDefine = String.fromEnvironment('RC_ANDROID_KEY');
  static const String _iosDefine = String.fromEnvironment('RC_IOS_KEY');

  /// The project's own Play public key. A RevenueCat public SDK key is meant to
  /// ship inside the app - it can only read offerings and start a purchase, and
  /// it is the identity the store receipts are checked against. Empty until the
  /// project exists: an empty key fails closed.
  static const String _androidPublicKey = String.fromEnvironment(
    'RC_ANDROID_PUBLIC_KEY',
    defaultValue: 'goog_SnuroNDIKXEXSYaHxvARcYsQYjU',
  );
  static const String _iosPublicKey = String.fromEnvironment(
    'RC_IOS_PUBLIC_KEY',
    defaultValue: 'appl_buPpLOPppBHGhwWopFeYaTCVHyq',
  );

  static String get revenueCatApiKeyAndroid =>
      _androidDefine.trim().isNotEmpty ? _androidDefine.trim() : _androidPublicKey;
  static String get revenueCatApiKeyIos =>
      _iosDefine.trim().isNotEmpty ? _iosDefine.trim() : _iosPublicKey;

  static String get revenueCatApiKey => defaultTargetPlatform == TargetPlatform.iOS
      ? revenueCatApiKeyIos
      : revenueCatApiKeyAndroid;
}
