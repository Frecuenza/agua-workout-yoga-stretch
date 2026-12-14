import 'dart:ui';

import 'package:yoga_app/l10n/locale_service.dart';

/// Deterministic Spanish locale for widget tests.
LocaleService testLocaleService() =>
    LocaleService(systemLocaleProvider: () => const Locale('es', 'ES'));
