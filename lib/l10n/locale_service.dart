import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app_strings.dart';

/// Persisted language choice. `system` follows the device locale.
enum AppLanguageOption { system, es, en, pt }

extension AppLanguageOptionX on AppLanguageOption {
  String get storageValue => name;

  static AppLanguageOption fromStorage(String? value) {
    for (final o in AppLanguageOption.values) {
      if (o.name == value) return o;
    }
    return AppLanguageOption.system;
  }

  /// Label shown in settings. Uses the current [lang] for the "system" label.
  String label(AppLanguage lang) => switch (this) {
    AppLanguageOption.system => AppStrings.trLang(lang, 'language_system'),
    AppLanguageOption.es => 'Español',
    AppLanguageOption.en => 'English',
    AppLanguageOption.pt => 'Português',
  };

  AppLanguage? get fixedLanguage => switch (this) {
    AppLanguageOption.system => null,
    AppLanguageOption.es => AppLanguage.es,
    AppLanguageOption.en => AppLanguage.en,
    AppLanguageOption.pt => AppLanguage.pt,
  };
}

/// Holds the active language/locale for the app.
///
/// - Default: system locale (es/en/pt). Any other system language falls back
///   to English.
/// - The user can override it from Settings; the choice is persisted.
class LocaleService with ChangeNotifier {
  static const String prefKey = 'idioma_app';

  AppLanguageOption _option = AppLanguageOption.system;
  AppLanguage _language = AppLanguage.en;
  Locale _locale = const Locale('en');

  AppLanguageOption get option => _option;
  AppLanguage get language => _language;
  Locale get locale => _locale;

  /// Exposed so the app can await loading before first frame.
  late final Future<void> ready;

  /// Optional [systemLocaleProvider] makes tests deterministic.
  final Locale Function() _systemLocaleProvider;

  LocaleService({Locale Function()? systemLocaleProvider})
    : _systemLocaleProvider = systemLocaleProvider ?? _platformLocale {
    // Apply system locale synchronously so first frame uses correct language.
    _apply(_systemLocaleProvider());
    ready = _load();
  }

  static Locale _platformLocale() {
    // WidgetsBinding may not be initialized in pure Dart tests.
    try {
      return WidgetsBinding.instance.platformDispatcher.locale;
    } catch (_) {
      return const Locale('en');
    }
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final stored = AppLanguageOptionX.fromStorage(prefs.getString(prefKey));
    if (stored == _option) {
      // Still re-apply in case system changed; no-op visually for same result.
      _apply(_systemLocaleProvider());
      return;
    }
    _option = stored;
    _apply(_systemLocaleProvider());
    notifyListeners();
  }

  void _apply(Locale systemLocale) {
    final fixed = _option.fixedLanguage;
    _language = fixed ?? resolveSystemLanguage(systemLocale);
    _locale = Locale(_language.code);
  }

  /// Maps a device locale to a supported app language.
  /// Unsupported languages fall back to English (per product requirement).
  static AppLanguage resolveSystemLanguage(Locale locale) {
    final code = locale.languageCode.toLowerCase();
    return switch (code) {
      'es' => AppLanguage.es,
      'pt' => AppLanguage.pt,
      'en' => AppLanguage.en,
      _ => AppLanguage.en,
    };
  }

  /// Returns the locale to pass to TTS (BCP-47-ish tag used by flutter_tts).
  String get ttsLocale => switch (_language) {
    AppLanguage.es => 'es-ES',
    AppLanguage.en => 'en-US',
    AppLanguage.pt => 'pt-BR',
  };

  Future<void> setOption(AppLanguageOption option) async {
    if (_option == option) return;
    _option = option;
    _apply(_platformLocale());
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(prefKey, option.storageValue);
  }

  /// Re-evaluate system locale (useful if app resumes and option is system).
  void refreshSystemLocale() {
    if (_option != AppLanguageOption.system) return;
    _apply(_platformLocale());
    notifyListeners();
  }
}
