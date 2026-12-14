import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:yoga_app/l10n/app_strings.dart';
import 'package:yoga_app/l10n/locale_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('detecta español desde locale del sistema', () async {
    SharedPreferences.setMockInitialValues({});
    final service = LocaleService(
      systemLocaleProvider: () => const Locale('es', 'AR'),
    );
    await service.ready;
    expect(service.language, AppLanguage.es);
    expect(service.locale.languageCode, 'es');
    expect(service.option, AppLanguageOption.system);
  });

  test('detecta portugués desde locale del sistema', () async {
    SharedPreferences.setMockInitialValues({});
    final service = LocaleService(
      systemLocaleProvider: () => const Locale('pt', 'BR'),
    );
    await service.ready;
    expect(service.language, AppLanguage.pt);
  });

  test('fallback a inglés para idioma no soportado', () async {
    SharedPreferences.setMockInitialValues({});
    final service = LocaleService(
      systemLocaleProvider: () => const Locale('fr', 'FR'),
    );
    await service.ready;
    expect(service.language, AppLanguage.en);
  });

  test('persiste y aplica selección manual', () async {
    SharedPreferences.setMockInitialValues({});
    final service = LocaleService(
      systemLocaleProvider: () => const Locale('es', 'AR'),
    );
    await service.ready;
    await service.setOption(AppLanguageOption.en);
    expect(service.language, AppLanguage.en);

    final service2 = LocaleService(
      systemLocaleProvider: () => const Locale('es', 'AR'),
    );
    await service2.ready;
    expect(service2.option, AppLanguageOption.en);
    expect(service2.language, AppLanguage.en);
  });

  test('catálogo resuelve placeholders', () {
    final text = AppStrings.trLang(
      AppLanguage.en,
      'rest_default_value',
      params: {'n': '15'},
    );
    expect(text, 'Default global value: 15 sec');
  });
}
