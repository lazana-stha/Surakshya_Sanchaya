import 'package:flutter/widgets.dart';

import 'report_repository.dart';

/// Holds the app language and remembers the user's choice in Hive.
///
/// Nepali is the default. Switching the language notifies listeners so the
/// whole [MaterialApp] rebuilds with the new translations.
class LocaleController extends ChangeNotifier {
  LocaleController._();

  static final LocaleController instance = LocaleController._();

  static const List<Locale> supportedLocales = [Locale('ne'), Locale('en')];

  static const String _storageKey = 'language';

  Locale _locale = const Locale('ne');
  Locale get locale => _locale;
  String get languageCode => _locale.languageCode;

  /// Reads the saved language from local storage. Call once at startup, after
  /// the Hive boxes are open.
  void init() {
    final saved = ReportRepository.settings.get(
      _storageKey,
      defaultValue: 'ne',
    ) as String;
    _locale = Locale(saved == 'en' ? 'en' : 'ne');
  }

  Future<void> setLanguage(String code) async {
    final normalised = code == 'en' ? 'en' : 'ne';
    if (normalised == _locale.languageCode) return;

    _locale = Locale(normalised);
    await ReportRepository.settings.put(_storageKey, normalised);
    notifyListeners();
  }
}
