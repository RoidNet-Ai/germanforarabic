/// Central app configuration (RoidNet standard).
class AppConfig {
  AppConfig._();

  static const String appNameEn = 'German for Arabic Speakers';
  static const String appNameAr = 'الألمانية للناطقين بالعربية';

  // Standard RoidNet settings/contact config (skills: roidnet-standards)
  static const String packageName = 'com.roidnet.germanforarabic';
  static String get packageSuffix => packageName.replaceFirst('com.roidnet.', '');
  static const bool isReligiousApp = false;
  static const String feedbackCollection = 'feedback';
  static String get privacyPolicyUrl =>
      'https://roidnet.com/links/app-privacy.html?utm_source=$packageSuffix';
  static String get termsOfUseUrl =>
      'https://roidnet.com/links/app-terms.html?utm_source=$packageSuffix';
  static String get iqraUrl =>
      'https://roidnet.com/links/iqra.html?utm_source=$packageSuffix';
  static String get ourAppsUrl =>
      'https://roidnet.com/links/apps.html?utm_source=$packageSuffix';
  static String get whatsappChannelUrl =>
      'https://roidnet.com/l/wa-channel/?utm_source=$packageSuffix';
  static const String roidnetUrl = 'https://roidnet.com/';
  static const String supportEmail = 'info@roidnet.com';
  static const String developerName = 'RoidNet';
  static const String whatsappNumber = '+963933025098';
  static const String contactPhone = '+963 933 025 098';

  /// Official German-learning reference pages. Independent app: these are
  /// linked as a reference only, with no affiliation and no endorsement.
  static const String goetheUrl = 'https://www.goethe.de/en/spr/kur.html';
  static const String telcUrl = 'https://www.telc.net/en/';
  static const String dwLearnUrl = 'https://learngerman.dw.com/en/overview';

  static String getWhatsappUrl(String languageCode) {
    final isArabic = languageCode == 'ar';
    final appName = isArabic ? appNameAr : appNameEn;
    final message = isArabic
        ? 'السلام عليكم، أنا قادم من تطبيق ($appName) وأرغب في الاستفسار عن خدمات تطوير التطبيقات المخصصة.'
        : 'Hello, I am coming from the ($appName) app and I want to inquire about custom app development services.';
    return 'https://wa.me/${whatsappNumber.replaceAll('+', '').replaceAll(' ', '')}?text=${Uri.encodeComponent(message)}';
  }

  static String get playStoreUrl =>
      'https://play.google.com/store/apps/details?id=$packageName';
  static String get appStoreUrl =>
      'https://apps.apple.com/app/id0000000000';
}
