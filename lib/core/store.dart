import 'dart:ui';

import 'package:shared_preferences/shared_preferences.dart';

import 'config.dart';
import 'strings.dart';

/// On-device settings. Nothing leaves the phone.
class Store {
  Store(this._p);
  final SharedPreferences _p;
  static Future<Store> open() async =>
      Store(await SharedPreferences.getInstance());

  /// A saved choice wins; otherwise the phone's own language decides, so an
  /// Arabic phone opens in Arabic on first launch.
  String get locale {
    final saved = _p.getString('locale');
    if (saved != null && kLocales.contains(saved)) return saved;
    final code = PlatformDispatcher.instance.locale.languageCode;
    return kLocales.contains(code) ? code : AppValues.defaultLocale;
  }
  Future<void> setLocale(String v) => _p.setString('locale', v);

  /// Editable numeric setting. [def] is only a typical starting value.
  double d(String key, double def) => _p.getDouble(key) ?? def;
  Future<void> setD(String key, double v) => _p.setDouble(key, v);
}
