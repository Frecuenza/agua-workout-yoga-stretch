import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';

import 'locale_service.dart';

/// Supported app languages.
/// Add a new language here and then add its translations in [AppStrings._t].
enum AppLanguage { es, en, pt }

extension AppLanguageX on AppLanguage {
  String get code => switch (this) {
    AppLanguage.es => 'es',
    AppLanguage.en => 'en',
    AppLanguage.pt => 'pt',
  };

  /// Native name shown in the language selector.
  String get nativeName => switch (this) {
    AppLanguage.es => 'Español',
    AppLanguage.en => 'English',
    AppLanguage.pt => 'Português',
  };

  Locale get locale => Locale(code);
}

/// Central translation catalog.
///
/// HOW TO ADD A NEW STRING:
/// 1) Pick a stable key (snake_case), e.g. 'settings_title'.
/// 2) Add an entry in [_t] with translations for es/en/pt.
/// 3) Use `context.tr('settings_title')` in widgets.
///
/// HOW TO ADD A NEW LANGUAGE:
/// 1) Add a value to [AppLanguage].
/// 2) Add the translation for that language in every entry in [_t].
///
/// Placeholders use `{name}` syntax and are replaced via [params].
class AppStrings {
  AppStrings._();

  static const String _missing = '⟪missing⟫';

  /// Returns the translated string for [key] in the current app language.
  /// If [context] has no [LocaleService], falls back to Spanish.
  static String of(
    BuildContext context,
    String key, {
    Map<String, String> params = const {},
  }) {
    final lang = _langOf(context);
    return trLang(lang, key, params: params);
  }

  static AppLanguage _langOf(BuildContext context) {
    try {
      return context.read<LocaleService>().language;
    } catch (_) {
      return AppLanguage.es;
    }
  }

  /// Translation lookup without BuildContext (useful for services/tests).
  static String trLang(
    AppLanguage lang,
    String key, {
    Map<String, String> params = const {},
  }) {
    final entry = _t[key];
    if (entry == null) return _missing + key;
    var text =
        entry[lang] ??
        entry[AppLanguage.en] ??
        entry[AppLanguage.es] ??
        _missing + key;
    for (final e in params.entries) {
      text = text.replaceAll('{${e.key}}', e.value);
    }
    return text;
  }

  /// All supported locales for MaterialApp.
  static const supportedLocales = [Locale('es'), Locale('en'), Locale('pt')];

  // ---------------------------------------------------------------------------
  // TRANSLATION CATALOG
  // Keep keys grouped by feature/screen. Use {placeholders} for dynamic values.
  // ---------------------------------------------------------------------------
  static const Map<String, Map<AppLanguage, String>> _t = {
    // General
    'app_title': {
      AppLanguage.es: 'Agua',
      AppLanguage.en: 'Agua',
      AppLanguage.pt: 'Agua',
    },
    'cancel': {
      AppLanguage.es: 'Cancelar',
      AppLanguage.en: 'Cancel',
      AppLanguage.pt: 'Cancelar',
    },
    'save': {
      AppLanguage.es: 'Guardar',
      AppLanguage.en: 'Save',
      AppLanguage.pt: 'Salvar',
    },
    'delete': {
      AppLanguage.es: 'Eliminar',
      AppLanguage.en: 'Delete',
      AppLanguage.pt: 'Excluir',
    },
    'close': {
      AppLanguage.es: 'Cerrar',
      AppLanguage.en: 'Close',
      AppLanguage.pt: 'Fechar',
    },
    'copy': {
      AppLanguage.es: 'Copiar',
      AppLanguage.en: 'Copy',
      AppLanguage.pt: 'Copiar',
    },
    'edit': {
      AppLanguage.es: 'Editar',
      AppLanguage.en: 'Edit',
      AppLanguage.pt: 'Editar',
    },
    'add': {
      AppLanguage.es: 'Agregar',
      AppLanguage.en: 'Add',
      AppLanguage.pt: 'Adicionar',
    },
    'apply': {
      AppLanguage.es: 'Aplicar',
      AppLanguage.en: 'Apply',
      AppLanguage.pt: 'Aplicar',
    },
    'clear': {
      AppLanguage.es: 'Limpiar',
      AppLanguage.en: 'Clear',
      AppLanguage.pt: 'Limpar',
    },
    'ready': {
      AppLanguage.es: 'Listo',
      AppLanguage.en: 'Done',
      AppLanguage.pt: 'Pronto',
    },
    'start': {
      AppLanguage.es: 'Iniciar',
      AppLanguage.en: 'Start',
      AppLanguage.pt: 'Iniciar',
    },
    'exit': {
      AppLanguage.es: 'Salir',
      AppLanguage.en: 'Exit',
      AppLanguage.pt: 'Sair',
    },
    'repeat': {
      AppLanguage.es: 'Repetir',
      AppLanguage.en: 'Repeat',
      AppLanguage.pt: 'Repetir',
    },
    'pause': {
      AppLanguage.es: 'Pausar',
      AppLanguage.en: 'Pause',
      AppLanguage.pt: 'Pausar',
    },
    'resume': {
      AppLanguage.es: 'Reanudar',
      AppLanguage.en: 'Resume',
      AppLanguage.pt: 'Retomar',
    },
    'modify': {
      AppLanguage.es: 'Modificar',
      AppLanguage.en: 'Edit',
      AppLanguage.pt: 'Modificar',
    },
    'continue_action': {
      AppLanguage.es: 'Continuar',
      AppLanguage.en: 'Continue',
      AppLanguage.pt: 'Continuar',
    },
    'seconds': {
      AppLanguage.es: 'Segundos',
      AppLanguage.en: 'Seconds',
      AppLanguage.pt: 'Segundos',
    },
    'seconds_short': {
      AppLanguage.es: 'seg',
      AppLanguage.en: 'sec',
      AppLanguage.pt: 'seg',
    },
    'repetitions': {
      AppLanguage.es: 'Repeticiones',
      AppLanguage.en: 'Repetitions',
      AppLanguage.pt: 'Repetições',
    },
    'reps_short': {
      AppLanguage.es: 'rep',
      AppLanguage.en: 'reps',
      AppLanguage.pt: 'rep',
    },
    'required': {
      AppLanguage.es: 'Requerido',
      AppLanguage.en: 'Required',
      AppLanguage.pt: 'Obrigatório',
    },
    'invalid_number': {
      AppLanguage.es: 'Número inválido',
      AppLanguage.en: 'Invalid number',
      AppLanguage.pt: 'Número inválido',
    },
    'name': {
      AppLanguage.es: 'Nombre',
      AppLanguage.en: 'Name',
      AppLanguage.pt: 'Nome',
    },

    // Navigation
    'nav_plan': {
      AppLanguage.es: 'Plan',
      AppLanguage.en: 'Plan',
      AppLanguage.pt: 'Plano',
    },
    'nav_workouts': {
      AppLanguage.es: 'Workouts',
      AppLanguage.en: 'Workouts',
      AppLanguage.pt: 'Workouts',
    },
    'nav_routines': {
      AppLanguage.es: 'Rutinas',
      AppLanguage.en: 'Routines',
      AppLanguage.pt: 'Rotinas',
    },
    'nav_stats': {
      AppLanguage.es: 'Stats',
      AppLanguage.en: 'Stats',
      AppLanguage.pt: 'Stats',
    },
    'nav_settings': {
      AppLanguage.es: 'Config.',
      AppLanguage.en: 'Settings',
      AppLanguage.pt: 'Config.',
    },

    // Settings
    'settings_title': {
      AppLanguage.es: 'Configuración',
      AppLanguage.en: 'Settings',
      AppLanguage.pt: 'Configurações',
    },
    'dark_mode': {
      AppLanguage.es: 'Modo noche',
      AppLanguage.en: 'Dark mode',
      AppLanguage.pt: 'Modo escuro',
    },
    'dark_mode_sub': {
      AppLanguage.es: 'Activa el tema oscuro de la app',
      AppLanguage.en: 'Enable the app dark theme',
      AppLanguage.pt: 'Ativa o tema escuro do app',
    },
    'rest_between_routines': {
      AppLanguage.es: 'Descanso entre rutinas',
      AppLanguage.en: 'Rest between routines',
      AppLanguage.pt: 'Descanso entre rotinas',
    },
    'rest_default_value': {
      AppLanguage.es: 'Valor global por defecto: {n} seg',
      AppLanguage.en: 'Default global value: {n} sec',
      AppLanguage.pt: 'Valor padrão global: {n} seg',
    },
    'repetition_interval': {
      AppLanguage.es: 'Intervalo de repeticiones',
      AppLanguage.en: 'Repetition interval',
      AppLanguage.pt: 'Intervalo de repetições',
    },
    'repetition_interval_value': {
      AppLanguage.es: 'Cada {n} seg: instrucciones y rutinas por repeticiones',
      AppLanguage.en:
          'Every {n} sec: instructions and repetition-based routines',
      AppLanguage.pt: 'A cada {n} seg: instruções e rotinas por repetições',
    },
    'countdown_seconds': {
      AppLanguage.es: 'Segundos de conteo',
      AppLanguage.en: 'Countdown seconds',
      AppLanguage.pt: 'Segundos de contagem',
    },
    'countdown_seconds_value': {
      AppLanguage.es: 'Aviso a {n} seg del final (instrucciones, rutinas, preparación y descansos)',
      AppLanguage.en: 'Warning at {n} sec before the end (instructions, routines, preparation and rests)',
      AppLanguage.pt: 'Aviso a {n} seg do final (instruções, rotinas, preparação e descansos)',
    },
    'voice_reading': {
      AppLanguage.es: 'Lectura en voz alta',
      AppLanguage.en: 'Voice reading',
      AppLanguage.pt: 'Leitura em voz alta',
    },
    'read_instructions': {
      AppLanguage.es: 'Leer instrucciones',
      AppLanguage.en: 'Read instructions',
      AppLanguage.pt: 'Ler instruções',
    },
    'read_instructions_sub': {
      AppLanguage.es: 'Lee el texto de cada paso al iniciarlo',
      AppLanguage.en: 'Reads each step text when it starts',
      AppLanguage.pt: 'Lê o texto de cada passo ao iniciá-lo',
    },
    'instruction_detail': {
      AppLanguage.es: 'Detalle de las instrucciones',
      AppLanguage.en: 'Instruction details',
      AppLanguage.pt: 'Detalhe das instruções',
    },
    'voice_speed': {
      AppLanguage.es: 'Velocidad de la voz',
      AppLanguage.en: 'Voice speed',
      AppLanguage.pt: 'Velocidade da voz',
    },
    'voice_speed_value': {
      AppLanguage.es: '{n}× (1.0 es normal)',
      AppLanguage.en: '{n}× (1.0 is normal)',
      AppLanguage.pt: '{n}× (1.0 é normal)',
    },
    'import_routines_csv': {
      AppLanguage.es: 'Importar rutinas (CSV)',
      AppLanguage.en: 'Import routines (CSV)',
      AppLanguage.pt: 'Importar rotinas (CSV)',
    },
    'import_routines_csv_sub': {
      AppLanguage.es: 'Carga masiva y vínculo con workouts',
      AppLanguage.en: 'Bulk load and link to workouts',
      AppLanguage.pt: 'Carga em massa e vínculo com workouts',
    },
    'check_update': {
      AppLanguage.es: 'Buscar actualización',
      AppLanguage.en: 'Check for updates',
      AppLanguage.pt: 'Buscar atualização',
    },
    'check_update_sub': {
      AppLanguage.es: 'Comprueba si hay una versión nueva',
      AppLanguage.en: 'Check if a new version is available',
      AppLanguage.pt: 'Verifica se há uma nova versão',
    },
    'about': {
      AppLanguage.es: 'Acerca de',
      AppLanguage.en: 'About',
      AppLanguage.pt: 'Sobre',
    },
    'about_sub': {
      AppLanguage.es: 'Versión, web, privacidad y licencias',
      AppLanguage.en: 'Version, website, privacy and licenses',
      AppLanguage.pt: 'Versão, site, privacidade e licenças',
    },
    'language': {
      AppLanguage.es: 'Idioma',
      AppLanguage.en: 'Language',
      AppLanguage.pt: 'Idioma',
    },
    'language_sub': {
      AppLanguage.es: 'Elige el idioma de la app',
      AppLanguage.en: 'Choose the app language',
      AppLanguage.pt: 'Escolha o idioma do app',
    },
    'language_system': {
      AppLanguage.es: 'Automático (según el sistema)',
      AppLanguage.en: 'Automatic (system default)',
      AppLanguage.pt: 'Automático (conforme o sistema)',
    },
    'language_dialog_title': {
      AppLanguage.es: 'Idioma',
      AppLanguage.en: 'Language',
      AppLanguage.pt: 'Idioma',
    },
    'rest_dialog_title': {
      AppLanguage.es: 'Descanso entre rutinas',
      AppLanguage.en: 'Rest between routines',
      AppLanguage.pt: 'Descanso entre rotinas',
    },
    'rest_dialog_first_hint': {
      AppLanguage.es: 'Elegí cuántos segundos de descanso habrá entre rutinas. Se guardará para este workout y no se volverá a preguntar.',
      AppLanguage.en: 'Choose how many seconds of rest there will be between routines. It will be saved for this workout and will not be asked again.',
      AppLanguage.pt: 'Escolha quantos segundos de descanso haverá entre rotinas. Será salvo para este workout e não será perguntado novamente.',
    },
    'rest_dialog_hint': {
      AppLanguage.es: 'Este valor se aplica solo a este workout.',
      AppLanguage.en: 'This value applies only to this workout.',
      AppLanguage.pt: 'Este valor se aplica apenas a este workout.',
    },
    'skip_rest': {
      AppLanguage.es: 'Saltar descanso',
      AppLanguage.en: 'Skip rest',
      AppLanguage.pt: 'Pular descanso',
    },
    'rest_seconds_label': {
      AppLanguage.es: 'Segundos',
      AppLanguage.en: 'Seconds',
      AppLanguage.pt: 'Segundos',
    },
    'interval_dialog_title': {
      AppLanguage.es: 'Intervalo de repeticiones',
      AppLanguage.en: 'Repetition interval',
      AppLanguage.pt: 'Intervalo de repetições',
    },
    'interval_seconds_label': {
      AppLanguage.es: 'Segundos entre repeticiones',
      AppLanguage.en: 'Seconds between repetitions',
      AppLanguage.pt: 'Segundos entre repetições',
    },
    'countdown_dialog_title': {
      AppLanguage.es: 'Segundos de conteo',
      AppLanguage.en: 'Countdown seconds',
      AppLanguage.pt: 'Segundos de contagem',
    },
    'countdown_label': {
      AppLanguage.es: 'Avisar cuando queden',
      AppLanguage.en: 'Warn when remaining',
      AppLanguage.pt: 'Avisar quando faltarem',
    },
    'voice_dialog_title': {
      AppLanguage.es: 'Lectura en voz alta',
      AppLanguage.en: 'Voice reading',
      AppLanguage.pt: 'Leitura em voz alta',
    },
    'voice_dialog_sub': {
      AppLanguage.es: 'Qué se lee en preparación y descansos:',
      AppLanguage.en: 'What is read during preparation and rests:',
      AppLanguage.pt: 'O que é lido na preparação e nos descansos:',
    },
    'voice_mode_none': {
      AppLanguage.es: 'Ninguno',
      AppLanguage.en: 'None',
      AppLanguage.pt: 'Nenhum',
    },
    'voice_mode_title': {
      AppLanguage.es: 'Solo título',
      AppLanguage.en: 'Title only',
      AppLanguage.pt: 'Apenas título',
    },
    'voice_mode_description': {
      AppLanguage.es: 'Solo descripción',
      AppLanguage.en: 'Description only',
      AppLanguage.pt: 'Apenas descrição',
    },
    'voice_mode_both': {
      AppLanguage.es: 'Título y descripción',
      AppLanguage.en: 'Title and description',
      AppLanguage.pt: 'Título e descrição',
    },
    'instruction_detail_title': {
      AppLanguage.es: 'Detalle de las instrucciones',
      AppLanguage.en: 'Instruction details',
      AppLanguage.pt: 'Detalhe das instruções',
    },
    'instruction_detail_sub': {
      AppLanguage.es: 'Cuando «Leer instrucciones» está activo:',
      AppLanguage.en: 'When "Read instructions" is enabled:',
      AppLanguage.pt: 'Quando "Ler instruções" está ativo:',
    },
    'say_repetitions': {
      AppLanguage.es: 'Decir repeticiones',
      AppLanguage.en: 'Say repetitions',
      AppLanguage.pt: 'Dizer repetições',
    },
    'say_repetitions_sub': {
      AppLanguage.es: 'Ej.: «Inhala, 5 repeticiones»',
      AppLanguage.en: 'E.g.: "Inhale, 5 repetitions"',
      AppLanguage.pt: 'Ex.: "Inspire, 5 repetições"',
    },
    'say_seconds': {
      AppLanguage.es: 'Decir segundos',
      AppLanguage.en: 'Say seconds',
      AppLanguage.pt: 'Dizer segundos',
    },
    'say_seconds_sub': {
      AppLanguage.es: 'Ej.: «Inhala, 30 segundos»',
      AppLanguage.en: 'E.g.: "Inhale, 30 seconds"',
      AppLanguage.pt: 'Ex.: "Inspire, 30 segundos"',
    },
    'instruction_detail_hint': {
      AppLanguage.es: 'Si ambos están apagados, solo se lee el texto del paso.',
      AppLanguage.en: 'If both are off, only the step text is read.',
      AppLanguage.pt:
          'Se ambos estiverem desligados, apenas o texto do passo é lido.',
    },
    'say_repetitions_and_seconds': {
      AppLanguage.es: 'Repeticiones y segundos',
      AppLanguage.en: 'Repetitions and seconds',
      AppLanguage.pt: 'Repetições e segundos',
    },
    'say_repetitions_only': {
      AppLanguage.es: 'Solo repeticiones',
      AppLanguage.en: 'Repetitions only',
      AppLanguage.pt: 'Apenas repetições',
    },
    'say_seconds_only': {
      AppLanguage.es: 'Solo segundos',
      AppLanguage.en: 'Seconds only',
      AppLanguage.pt: 'Apenas segundos',
    },
    'say_text_only': {
      AppLanguage.es: 'Solo el texto del paso',
      AppLanguage.en: 'Step text only',
      AppLanguage.pt: 'Apenas o texto do passo',
    },
    'voice_speed_dialog_title': {
      AppLanguage.es: 'Velocidad de la voz',
      AppLanguage.en: 'Voice speed',
      AppLanguage.pt: 'Velocidade da voz',
    },
    'voice_speed_hint': {
      AppLanguage.es: '1.0× es la velocidad normal. Menos es más lento.',
      AppLanguage.en: '1.0× is normal speed. Lower is slower.',
      AppLanguage.pt: '1.0× é a velocidade normal. Menor é mais lento.',
    },
    'checking_update': {
      AppLanguage.es: 'Buscando actualización...',
      AppLanguage.en: 'Checking for updates...',
      AppLanguage.pt: 'Buscando atualização...',
    },
    'no_updates': {
      AppLanguage.es: 'No hay actualizaciones disponibles.',
      AppLanguage.en: 'No updates available.',
      AppLanguage.pt: 'Não há atualizações disponíveis.',
    },
    'update_available': {
      AppLanguage.es: 'Actualización disponible: {version}',
      AppLanguage.en: 'Update available: {version}',
      AppLanguage.pt: 'Atualização disponível: {version}',
    },
    'update_later': {
      AppLanguage.es: 'Después',
      AppLanguage.en: 'Later',
      AppLanguage.pt: 'Depois',
    },
    'download': {
      AppLanguage.es: 'Descargar',
      AppLanguage.en: 'Download',
      AppLanguage.pt: 'Baixar',
    },
    'invalid_download_url': {
      AppLanguage.es: 'URL de descarga no válida.',
      AppLanguage.en: 'Invalid download URL.',
      AppLanguage.pt: 'URL de download inválida.',
    },
    'could_not_open_url': {
      AppLanguage.es: 'No se pudo abrir: {url}',
      AppLanguage.en: 'Could not open: {url}',
      AppLanguage.pt: 'Não foi possível abrir: {url}',
    },
    'update_current_version': {
      AppLanguage.es: 'Versión actual: {version} ({code})',
      AppLanguage.en: 'Current version: {version} ({code})',
      AppLanguage.pt: 'Versão atual: {version} ({code})',
    },
    'update_new_version': {
      AppLanguage.es: 'Nueva versión: {version} ({code})',
      AppLanguage.en: 'New version: {version} ({code})',
      AppLanguage.pt: 'Nova versão: {version} ({code})',
    },
    'no_notes': {
      AppLanguage.es: 'Sin notas.',
      AppLanguage.en: 'No notes.',
      AppLanguage.pt: 'Sem notas.',
    },

    // About
    'about_title': {
      AppLanguage.es: 'Acerca de',
      AppLanguage.en: 'About',
      AppLanguage.pt: 'Sobre',
    },
    'version_label': {
      AppLanguage.es: 'Versión {version} ({code})',
      AppLanguage.en: 'Version {version} ({code})',
      AppLanguage.pt: 'Versão {version} ({code})',
    },
    'website': {
      AppLanguage.es: 'Sitio web',
      AppLanguage.en: 'Website',
      AppLanguage.pt: 'Site',
    },
    'privacy_policy': {
      AppLanguage.es: 'Política de privacidad',
      AppLanguage.en: 'Privacy policy',
      AppLanguage.pt: 'Política de privacidade',
    },
    'third_party_licenses': {
      AppLanguage.es: 'Licencias de terceros',
      AppLanguage.en: 'Third-party licenses',
      AppLanguage.pt: 'Licenças de terceiros',
    },
    'third_party_licenses_sub': {
      AppLanguage.es: 'Librerías open source incluidas',
      AppLanguage.en: 'Included open source libraries',
      AppLanguage.pt: 'Bibliotecas open source incluídas',
    },
    'open_link': {
      AppLanguage.es: 'Abrir enlace',
      AppLanguage.en: 'Open link',
      AppLanguage.pt: 'Abrir link',
    },

    // Import
    'import_title': {
      AppLanguage.es: 'Importar rutinas (CSV)',
      AppLanguage.en: 'Import routines (CSV)',
      AppLanguage.pt: 'Importar rotinas (CSV)',
    },
    'file_format': {
      AppLanguage.es: 'Formato del archivo',
      AppLanguage.en: 'File format',
      AppLanguage.pt: 'Formato do arquivo',
    },
    'file_format_desc': {
      AppLanguage.es: 'Se importan rutinas. Los workouts se vinculan por nombre (si no existen, se crean). Encabezado opcional:',
      AppLanguage.en: 'Routines are imported. Workouts are linked by name (created if missing). Optional header:',
      AppLanguage.pt: 'As rotinas são importadas. Os workouts são vinculados por nome (se não existirem, são criados). Cabeçalho opcional:',
    },
    'example': {
      AppLanguage.es: 'Ejemplo (los campos con comas van entre comillas):',
      AppLanguage.en: 'Example (fields with commas go in quotes):',
      AppLanguage.pt: 'Exemplo (campos com vírgulas vão entre aspas):',
    },
    'import_instructions_note': {
      AppLanguage.es: 'Instrucciones: texto:seg:10 o texto:rep:5, separadas con | en un solo campo. Si hay instrucciones, se ignoran duración y repeticiones de la rutina.\nVarios workouts en una misma rutina: separalos con | o ;. La duración siempre va en segundos. El nombre de la rutina se usa para detectar duplicados.',
      AppLanguage.en: 'Instructions: text:sec:10 or text:rep:5, separated with | in a single field. If instructions exist, routine duration and repetitions are ignored.\nMultiple workouts in one routine: separate with | or ;. Duration is always in seconds. The routine name is used to detect duplicates.',
      AppLanguage.pt: 'Instruções: texto:seg:10 ou texto:rep:5, separadas com | em um único campo. Se houver instruções, duração e repetições da rotina são ignoradas.\nVários workouts em uma mesma rotina: separe com | ou ;. A duração é sempre em segundos. O nome da rotina é usado para detectar duplicados.',
    },
    'existing_routines': {
      AppLanguage.es: 'Rutinas que ya existen',
      AppLanguage.en: 'Existing routines',
      AppLanguage.pt: 'Rotinas que já existem',
    },
    'skip': {
      AppLanguage.es: 'Omitir',
      AppLanguage.en: 'Skip',
      AppLanguage.pt: 'Pular',
    },
    'update': {
      AppLanguage.es: 'Actualizar',
      AppLanguage.en: 'Update',
      AppLanguage.pt: 'Atualizar',
    },
    'skip_existing_desc': {
      AppLanguage.es: 'Se conserva la rutina existente. Igual se vincula a los workouts indicados.',
      AppLanguage.en: 'The existing routine is kept. It is still linked to the indicated workouts.',
      AppLanguage.pt: 'A rotina existente é mantida. Ainda assim é vinculada aos workouts indicados.',
    },
    'update_existing_desc': {
      AppLanguage.es:
          'Se sobrescriben los datos de la rutina con el mismo nombre.',
      AppLanguage.en: 'The routine data with the same name is overwritten.',
      AppLanguage.pt: 'Os dados da rotina com o mesmo nome são sobrescritos.',
    },
    'delete_existing': {
      AppLanguage.es: 'Borrar rutinas existentes',
      AppLanguage.en: 'Delete existing routines',
      AppLanguage.pt: 'Excluir rotinas existentes',
    },
    'delete_existing_sub': {
      AppLanguage.es: 'Elimina todas las rutinas actuales antes de importar. Los workouts se conservan, pero quedan sin rutinas.',
      AppLanguage.en: 'Deletes all current routines before importing. Workouts are kept, but left without routines.',
      AppLanguage.pt: 'Exclui todas as rotinas atuais antes de importar. Os workouts são mantidos, mas ficam sem rotinas.',
    },
    'delete_existing_confirm_title': {
      AppLanguage.es: 'Borrar rutinas existentes',
      AppLanguage.en: 'Delete existing routines',
      AppLanguage.pt: 'Excluir rotinas existentes',
    },
    'delete_existing_confirm_body': {
      AppLanguage.es: 'Se eliminarán TODAS las rutinas actuales y se desvincularán de los workouts antes de importar. Los workouts se conservan. Esta acción no se puede deshacer.',
      AppLanguage.en: 'ALL current routines will be deleted and unlinked from workouts before importing. Workouts are kept. This action cannot be undone.',
      AppLanguage.pt: 'TODAS as rotinas atuais serão excluídas e desvinculadas dos workouts antes de importar. Os workouts são mantidos. Esta ação não pode ser desfeita.',
    },
    'delete_and_import': {
      AppLanguage.es: 'Borrar e importar',
      AppLanguage.en: 'Delete and import',
      AppLanguage.pt: 'Excluir e importar',
    },
    'importing': {
      AppLanguage.es: 'Importando...',
      AppLanguage.en: 'Importing...',
      AppLanguage.pt: 'Importando...',
    },
    'select_csv_file': {
      AppLanguage.es: 'Seleccionar archivo CSV',
      AppLanguage.en: 'Select CSV file',
      AppLanguage.pt: 'Selecionar arquivo CSV',
    },
    'export_csv_title': {
      AppLanguage.es: 'Exportar rutinas (CSV)',
      AppLanguage.en: 'Export routines (CSV)',
      AppLanguage.pt: 'Exportar rotinas (CSV)',
    },
    'export_csv_desc': {
      AppLanguage.es:
          'Genera un CSV con todas tus rutinas y sus workouts, en el mismo formato que usa la importación. Podés compartirlo o guardarlo donde quieras.',
      AppLanguage.en:
          'Generate a CSV with all your routines and their workouts, in the same format used for import. You can share it or save it anywhere.',
      AppLanguage.pt:
          'Gere um CSV com todas as suas rotinas e seus workouts, no mesmo formato usado na importação. Você pode compartilhar ou salvar onde quiser.',
    },
    'export_csv_button': {
      AppLanguage.es: 'Exportar CSV',
      AppLanguage.en: 'Export CSV',
      AppLanguage.pt: 'Exportar CSV',
    },
    'exporting_csv': {
      AppLanguage.es: 'Exportando...',
      AppLanguage.en: 'Exporting...',
      AppLanguage.pt: 'Exportando...',
    },
    'export_csv_empty': {
      AppLanguage.es: 'No hay rutinas para exportar.',
      AppLanguage.en: 'There are no routines to export.',
      AppLanguage.pt: 'Não há rotinas para exportar.',
    },
    'export_csv_error': {
      AppLanguage.es: 'Error al exportar: {error}',
      AppLanguage.en: 'Export error: {error}',
      AppLanguage.pt: 'Erro ao exportar: {error}',
    },
    'export_csv_subject': {
      AppLanguage.es: 'Rutinas de Agua (CSV)',
      AppLanguage.en: 'Agua routines (CSV)',
      AppLanguage.pt: 'Rotinas do Agua (CSV)',
    },
    'import_error': {
      AppLanguage.es: 'Error al importar: {error}',
      AppLanguage.en: 'Import error: {error}',
      AppLanguage.pt: 'Erro ao importar: {error}',
    },
    'import_finished': {
      AppLanguage.es: 'Importación finalizada',
      AppLanguage.en: 'Import finished',
      AppLanguage.pt: 'Importação concluída',
    },
    'routines_deleted': {
      AppLanguage.es: 'Rutinas eliminadas: {n}',
      AppLanguage.en: 'Routines deleted: {n}',
      AppLanguage.pt: 'Rotinas excluídas: {n}',
    },
    'routines_created': {
      AppLanguage.es: 'Rutinas creadas: {n}',
      AppLanguage.en: 'Routines created: {n}',
      AppLanguage.pt: 'Rotinas criadas: {n}',
    },
    'routines_updated': {
      AppLanguage.es: 'Rutinas actualizadas: {n}',
      AppLanguage.en: 'Routines updated: {n}',
      AppLanguage.pt: 'Rotinas atualizadas: {n}',
    },
    'routines_skipped': {
      AppLanguage.es: 'Rutinas omitidas: {n}',
      AppLanguage.en: 'Routines skipped: {n}',
      AppLanguage.pt: 'Rotinas puladas: {n}',
    },
    'workouts_created': {
      AppLanguage.es: 'Workouts creados: {n}',
      AppLanguage.en: 'Workouts created: {n}',
      AppLanguage.pt: 'Workouts criados: {n}',
    },
    'workout_links': {
      AppLanguage.es: 'Vínculos con workouts: {n}',
      AppLanguage.en: 'Workout links: {n}',
      AppLanguage.pt: 'Vínculos com workouts: {n}',
    },
    'errors_count': {
      AppLanguage.es: 'Errores ({n}):',
      AppLanguage.en: 'Errors ({n}):',
      AppLanguage.pt: 'Erros ({n}):',
    },

    // Stats
    'stats_title': {
      AppLanguage.es: 'Stats',
      AppLanguage.en: 'Stats',
      AppLanguage.pt: 'Stats',
    },
    'no_stats_yet': {
      AppLanguage.es: 'Todavía no hay estadísticas',
      AppLanguage.en: 'No stats yet',
      AppLanguage.pt: 'Ainda não há estatísticas',
    },
    'no_stats_hint': {
      AppLanguage.es: 'Completá un workout y acá vas a ver tu progreso.',
      AppLanguage.en: 'Complete a workout and you will see your progress here.',
      AppLanguage.pt: 'Complete um workout e você verá seu progresso aqui.',
    },
    'workouts_label': {
      AppLanguage.es: 'Workouts',
      AppLanguage.en: 'Workouts',
      AppLanguage.pt: 'Workouts',
    },
    'minutes_label': {
      AppLanguage.es: 'Minutos',
      AppLanguage.en: 'Minutes',
      AppLanguage.pt: 'Minutos',
    },
    'streak_days': {
      AppLanguage.es: 'Racha (días)',
      AppLanguage.en: 'Streak (days)',
      AppLanguage.pt: 'Sequência (dias)',
    },
    'best_streak': {
      AppLanguage.es: 'Mejor: {n}',
      AppLanguage.en: 'Best: {n}',
      AppLanguage.pt: 'Melhor: {n}',
    },
    'last_7_days': {
      AppLanguage.es: 'Últimos 7 días',
      AppLanguage.en: 'Last 7 days',
      AppLanguage.pt: 'Últimos 7 dias',
    },
    'consistency': {
      AppLanguage.es: 'Constancia',
      AppLanguage.en: 'Consistency',
      AppLanguage.pt: 'Constância',
    },
    'workouts_done': {
      AppLanguage.es: 'Workouts realizados',
      AppLanguage.en: 'Completed workouts',
      AppLanguage.pt: 'Workouts realizados',
    },
    'routine_count_short': {
      AppLanguage.es: '{n} rut',
      AppLanguage.en: '{n} rts',
      AppLanguage.pt: '{n} rot',
    },
    'minutes_short': {
      AppLanguage.es: '{n} min',
      AppLanguage.en: '{n} min',
      AppLanguage.pt: '{n} min',
    },
    'weekday_mon': {
      AppLanguage.es: 'L',
      AppLanguage.en: 'M',
      AppLanguage.pt: 'S',
    },
    'weekday_tue': {
      AppLanguage.es: 'M',
      AppLanguage.en: 'T',
      AppLanguage.pt: 'T',
    },
    'weekday_wed': {
      AppLanguage.es: 'X',
      AppLanguage.en: 'W',
      AppLanguage.pt: 'Q',
    },
    'weekday_thu': {
      AppLanguage.es: 'J',
      AppLanguage.en: 'T',
      AppLanguage.pt: 'Q',
    },
    'weekday_fri': {
      AppLanguage.es: 'V',
      AppLanguage.en: 'F',
      AppLanguage.pt: 'S',
    },
    'weekday_sat': {
      AppLanguage.es: 'S',
      AppLanguage.en: 'S',
      AppLanguage.pt: 'S',
    },
    'weekday_sun': {
      AppLanguage.es: 'D',
      AppLanguage.en: 'S',
      AppLanguage.pt: 'D',
    },

    // Plan / Todos
    'plan_title': {
      AppLanguage.es: 'Plan',
      AppLanguage.en: 'Plan',
      AppLanguage.pt: 'Plano',
    },
    'no_plans': {
      AppLanguage.es: 'Sin planes',
      AppLanguage.en: 'No plans',
      AppLanguage.pt: 'Sem planos',
    },
    'no_plans_hint': {
      AppLanguage.es:
          'Deslizá un workout hacia la derecha para agregarlo a un plan.',
      AppLanguage.en: 'Swipe a workout to the right to add it to a plan.',
      AppLanguage.pt:
          'Deslize um workout para a direita para adicioná-lo a um plano.',
    },
    'start_workout': {
      AppLanguage.es: 'Iniciar',
      AppLanguage.en: 'Start',
      AppLanguage.pt: 'Iniciar',
    },
    'add_to_plan': {
      AppLanguage.es: 'Agregar al plan',
      AppLanguage.en: 'Add to plan',
      AppLanguage.pt: 'Adicionar ao plano',
    },
    'plan_name': {
      AppLanguage.es: 'Nombre del plan',
      AppLanguage.en: 'Plan name',
      AppLanguage.pt: 'Nome do plano',
    },
    'plan_name_hint': {
      AppLanguage.es: 'Ej: Lunes',
      AppLanguage.en: 'E.g.: Monday',
      AppLanguage.pt: 'Ex.: Segunda-feira',
    },

    // Workouts
    'workouts_title': {
      AppLanguage.es: 'Workouts',
      AppLanguage.en: 'Workouts',
      AppLanguage.pt: 'Workouts',
    },
    'no_workouts': {
      AppLanguage.es: 'No hay workouts. ¡Crea uno!',
      AppLanguage.en: 'No workouts. Create one!',
      AppLanguage.pt: 'Não há workouts. Crie um!',
    },
    'delete_workout': {
      AppLanguage.es: 'Eliminar workout',
      AppLanguage.en: 'Delete workout',
      AppLanguage.pt: 'Excluir workout',
    },
    'delete_workout_confirm': {
      AppLanguage.es: '¿Eliminar "{name}"? Se quitará de la lista; las rutinas que contenía no se borrarán.',
      AppLanguage.en: 'Delete "{name}"? It will be removed from the list; the routines it contained will not be deleted.',
      AppLanguage.pt: 'Excluir "{name}"? Será removido da lista; as rotinas que ele continha não serão apagadas.',
    },
    'plan_chip': {
      AppLanguage.es: 'Plan',
      AppLanguage.en: 'Plan',
      AppLanguage.pt: 'Plano',
    },
    'start_workout_tooltip': {
      AppLanguage.es: 'Iniciar workout',
      AppLanguage.en: 'Start workout',
      AppLanguage.pt: 'Iniciar workout',
    },
    'new_workout': {
      AppLanguage.es: 'Nuevo Workout',
      AppLanguage.en: 'New Workout',
      AppLanguage.pt: 'Novo Workout',
    },
    'edit_workout': {
      AppLanguage.es: 'Editar Workout',
      AppLanguage.en: 'Edit Workout',
      AppLanguage.pt: 'Editar Workout',
    },
    'workout_name': {
      AppLanguage.es: 'Nombre del workout',
      AppLanguage.en: 'Workout name',
      AppLanguage.pt: 'Nome do workout',
    },
    'reference': {
      AppLanguage.es: 'Referencia',
      AppLanguage.en: 'Reference',
      AppLanguage.pt: 'Referência',
    },
    'preview': {
      AppLanguage.es: 'Previsualizar',
      AppLanguage.en: 'Preview',
      AppLanguage.pt: 'Pré-visualizar',
    },
    'workout_notes_hint': {
      AppLanguage.es: 'Notas, ajustes o referencias para este workout...',
      AppLanguage.en: 'Notes, adjustments or references for this workout...',
      AppLanguage.pt: 'Notas, ajustes ou referências para este workout...',
    },
    'no_reference_hint': {
      AppLanguage.es: 'Sin referencia. Toca para agregar notas.',
      AppLanguage.en: 'No reference. Tap to add notes.',
      AppLanguage.pt: 'Sem referência. Toque para adicionar notas.',
    },
    'execution_order': {
      AppLanguage.es: 'Orden de ejecución',
      AppLanguage.en: 'Execution order',
      AppLanguage.pt: 'Ordem de execução',
    },
    'execution_order_hint': {
      AppLanguage.es:
          'Arrastrá ⋮≡ para cambiar el orden y tocá una rutina para editarla.',
      AppLanguage.en: 'Drag ⋮≡ to change order and tap a routine to edit it.',
      AppLanguage.pt:
          'Arraste ⋮≡ para mudar a ordem e toque em uma rotina para editá-la.',
    },
    'no_routines_marked': {
      AppLanguage.es: 'Marcá rutinas más abajo para que aparezcan aquí.',
      AppLanguage.en: 'Select routines below so they appear here.',
      AppLanguage.pt: 'Marque rotinas abaixo para que apareçam aqui.',
    },
    'remove_from_workout': {
      AppLanguage.es: 'Quitar del workout',
      AppLanguage.en: 'Remove from workout',
      AppLanguage.pt: 'Remover do workout',
    },
    'routines_count_selected': {
      AppLanguage.es: 'Rutinas ({n} seleccionadas)',
      AppLanguage.en: 'Routines ({n} selected)',
      AppLanguage.pt: 'Rotinas ({n} selecionadas)',
    },
    'add_routines': {
      AppLanguage.es: 'Agregar rutinas',
      AppLanguage.en: 'Add routines',
      AppLanguage.pt: 'Adicionar rotinas',
    },
    'search_routine': {
      AppLanguage.es: 'Buscar rutina',
      AppLanguage.en: 'Search routine',
      AppLanguage.pt: 'Buscar rotina',
    },
    'only_unassigned': {
      AppLanguage.es: 'Solo sin asignar',
      AppLanguage.en: 'Only unassigned',
      AppLanguage.pt: 'Apenas sem atribuição',
    },
    'only_unassigned_sub': {
      AppLanguage.es: 'Al desactivarlo se muestran todas, menos las ya agregadas a este workout.',
      AppLanguage.en: 'When disabled, all are shown except those already added to this workout.',
      AppLanguage.pt: 'Ao desativar, todas são mostradas, exceto as já adicionadas a este workout.',
    },
    'no_routines_to_show': {
      AppLanguage.es: 'No hay rutinas para mostrar.',
      AppLanguage.en: 'No routines to show.',
      AppLanguage.pt: 'Não há rotinas para mostrar.',
    },
    'in_other_workouts': {
      AppLanguage.es: 'En otros workouts',
      AppLanguage.en: 'In other workouts',
      AppLanguage.pt: 'Em outros workouts',
    },
    'load_more_remaining': {
      AppLanguage.es: 'Cargar más ({n} restantes)',
      AppLanguage.en: 'Load more ({n} remaining)',
      AppLanguage.pt: 'Carregar mais ({n} restantes)',
    },
    'add_count': {
      AppLanguage.es: 'Agregar ({n})',
      AppLanguage.en: 'Add ({n})',
      AppLanguage.pt: 'Adicionar ({n})',
    },
    'no_routines_create_hint': {
      AppLanguage.es:
          'No hay rutinas disponibles. Creá una desde la pestaña Rutinas.',
      AppLanguage.en:
          'No routines available. Create one from the Routines tab.',
      AppLanguage.pt: 'Não há rotinas disponíveis. Crie uma na aba Rotinas.',
    },
    'save_workout': {
      AppLanguage.es: 'Guardar Workout',
      AppLanguage.en: 'Save Workout',
      AppLanguage.pt: 'Salvar Workout',
    },

    // Routines
    'routines_title': {
      AppLanguage.es: 'Rutinas',
      AppLanguage.en: 'Routines',
      AppLanguage.pt: 'Rotinas',
    },
    'no_routines_yet': {
      AppLanguage.es: 'No hay rutinas aún. ¡Crea una!',
      AppLanguage.en: 'No routines yet. Create one!',
      AppLanguage.pt: 'Ainda não há rotinas. Crie uma!',
    },
    'search_routine_or_workout': {
      AppLanguage.es: 'Buscar rutina o workout...',
      AppLanguage.en: 'Search routine or workout...',
      AppLanguage.pt: 'Buscar rotina ou workout...',
    },
    'filter_by_workouts': {
      AppLanguage.es: 'Filtrar por workouts',
      AppLanguage.en: 'Filter by workouts',
      AppLanguage.pt: 'Filtrar por workouts',
    },
    'cancel_selection': {
      AppLanguage.es: 'Cancelar selección',
      AppLanguage.en: 'Cancel selection',
      AppLanguage.pt: 'Cancelar seleção',
    },
    'select_routines': {
      AppLanguage.es: 'Seleccionar rutinas',
      AppLanguage.en: 'Select routines',
      AppLanguage.pt: 'Selecionar rotinas',
    },
    'select_all': {
      AppLanguage.es: 'Seleccionar todas',
      AppLanguage.en: 'Select all',
      AppLanguage.pt: 'Selecionar todas',
    },
    'clear_selection': {
      AppLanguage.es: 'Limpiar selección',
      AppLanguage.en: 'Clear selection',
      AppLanguage.pt: 'Limpar seleção',
    },
    'no_routines_found': {
      AppLanguage.es: 'No se encontraron rutinas.',
      AppLanguage.en: 'No routines found.',
      AppLanguage.pt: 'Nenhuma rotina encontrada.',
    },
    'delete_routines_count': {
      AppLanguage.es: 'Eliminar {n} {label}',
      AppLanguage.en: 'Delete {n} {label}',
      AppLanguage.pt: 'Excluir {n} {label}',
    },
    'routine_word': {
      AppLanguage.es: 'rutina',
      AppLanguage.en: 'routine',
      AppLanguage.pt: 'rotina',
    },
    'routines_word': {
      AppLanguage.es: 'rutinas',
      AppLanguage.en: 'routines',
      AppLanguage.pt: 'rotinas',
    },
    'delete_selected_routines_confirm': {
      AppLanguage.es: '¿Eliminar las rutinas seleccionadas? También se quitarán de todos los workouts. Esta acción no se puede deshacer.',
      AppLanguage.en: 'Delete the selected routines? They will also be removed from all workouts. This action cannot be undone.',
      AppLanguage.pt: 'Excluir as rotinas selecionadas? Elas também serão removidas de todos os workouts. Esta ação não pode ser desfeita.',
    },
    'assign_to_workout': {
      AppLanguage.es: 'Asignar a workout',
      AppLanguage.en: 'Assign to workout',
      AppLanguage.pt: 'Atribuir ao workout',
    },
    'add_to_workouts': {
      AppLanguage.es: 'Agregar "{name}" a workouts',
      AppLanguage.en: 'Add "{name}" to workouts',
      AppLanguage.pt: 'Adicionar "{name}" a workouts',
    },
    'no_workouts_create_first': {
      AppLanguage.es: 'No hay workouts. Crea uno primero.',
      AppLanguage.en: 'No workouts. Create one first.',
      AppLanguage.pt: 'Não há workouts. Crie um primeiro.',
    },
    'delete_routine': {
      AppLanguage.es: 'Eliminar rutina',
      AppLanguage.en: 'Delete routine',
      AppLanguage.pt: 'Excluir rotina',
    },
    'delete_routine_confirm': {
      AppLanguage.es:
          '¿Eliminar "{name}"? También se quitará de todos los workouts.',
      AppLanguage.en:
          'Delete "{name}"? It will also be removed from all workouts.',
      AppLanguage.pt:
          'Excluir "{name}"? Também será removida de todos os workouts.',
    },
    'no_workouts_dot_create': {
      AppLanguage.es: 'No hay workouts. Crea uno primero.',
      AppLanguage.en: 'No workouts. Create one first.',
      AppLanguage.pt: 'Não há workouts. Crie um primeiro.',
    },
    'routines_count': {
      AppLanguage.es: '{n} rutinas',
      AppLanguage.en: '{n} routines',
      AppLanguage.pt: '{n} rotinas',
    },

    // Routine form
    'new_routine': {
      AppLanguage.es: 'Nueva Rutina',
      AppLanguage.en: 'New Routine',
      AppLanguage.pt: 'Nova Rotina',
    },
    'edit_routine': {
      AppLanguage.es: 'Editar Rutina',
      AppLanguage.en: 'Edit Routine',
      AppLanguage.pt: 'Editar Rotina',
    },
    'photo_url': {
      AppLanguage.es: 'URL de la foto',
      AppLanguage.en: 'Photo URL',
      AppLanguage.pt: 'URL da foto',
    },
    'routine_name': {
      AppLanguage.es: 'Nombre de la rutina',
      AppLanguage.en: 'Routine name',
      AppLanguage.pt: 'Nome da rotina',
    },
    'duration': {
      AppLanguage.es: 'Duración',
      AppLanguage.en: 'Duration',
      AppLanguage.pt: 'Duração',
    },
    'enter_duration_or_reps': {
      AppLanguage.es: 'Ingresa duración o repeticiones',
      AppLanguage.en: 'Enter duration or repetitions',
      AppLanguage.pt: 'Informe duração ou repetições',
    },
    'use_one_duration_or_reps': {
      AppLanguage.es: 'Usa duración o repeticiones, no ambas',
      AppLanguage.en: 'Use duration or repetitions, not both',
      AppLanguage.pt: 'Use duração ou repetições, não ambas',
    },
    'instructions': {
      AppLanguage.es: 'Instrucciones',
      AppLanguage.en: 'Instructions',
      AppLanguage.pt: 'Instruções',
    },
    'no_instructions_hint': {
      AppLanguage.es: 'Sin instrucciones. Al agregarlas, se omiten la duración y repeticiones de arriba: la rutina usará la suma de cada paso.',
      AppLanguage.en: 'No instructions. When added, the duration and repetitions above are ignored: the routine will use the sum of each step.',
      AppLanguage.pt: 'Sem instruções. Ao adicioná-las, a duração e as repetições acima são ignoradas: a rotina usará a soma de cada passo.',
    },
    'total_instructions': {
      AppLanguage.es: 'Total: {sec} seg · {reps} rep',
      AppLanguage.en: 'Total: {sec} sec · {reps} reps',
      AppLanguage.pt: 'Total: {sec} seg · {reps} rep',
    },
    'description': {
      AppLanguage.es: 'Descripción',
      AppLanguage.en: 'Description',
      AppLanguage.pt: 'Descrição',
    },
    'no_description_hint': {
      AppLanguage.es: 'Sin descripción. Toca para agregar Markdown.',
      AppLanguage.en: 'No description. Tap to add Markdown.',
      AppLanguage.pt: 'Sem descrição. Toque para adicionar Markdown.',
    },
    'write_markdown': {
      AppLanguage.es: 'Escribe en Markdown...',
      AppLanguage.en: 'Write in Markdown...',
      AppLanguage.pt: 'Escreva em Markdown...',
    },
    'image_load_error': {
      AppLanguage.es: 'Error cargando imagen',
      AppLanguage.en: 'Error loading image',
      AppLanguage.pt: 'Erro ao carregar imagem',
    },
    'no_image': {
      AppLanguage.es: 'Sin imagen',
      AppLanguage.en: 'No image',
      AppLanguage.pt: 'Sem imagem',
    },
    'paste_photo_url': {
      AppLanguage.es: ' Pegar URL de foto',
      AppLanguage.en: ' Paste photo URL',
      AppLanguage.pt: ' Colar URL da foto',
    },
    'instruction_n': {
      AppLanguage.es: 'Instrucción {n}',
      AppLanguage.en: 'Instruction {n}',
      AppLanguage.pt: 'Instrução {n}',
    },
    'time': {
      AppLanguage.es: 'Tiempo',
      AppLanguage.en: 'Time',
      AppLanguage.pt: 'Tempo',
    },
    'reps': {
      AppLanguage.es: 'Reps',
      AppLanguage.en: 'Reps',
      AppLanguage.pt: 'Reps',
    },
    'move_up': {
      AppLanguage.es: 'Subir',
      AppLanguage.en: 'Move up',
      AppLanguage.pt: 'Subir',
    },
    'move_down': {
      AppLanguage.es: 'Bajar',
      AppLanguage.en: 'Move down',
      AppLanguage.pt: 'Descer',
    },
    'save_routine': {
      AppLanguage.es: 'Guardar Rutina',
      AppLanguage.en: 'Save Routine',
      AppLanguage.pt: 'Salvar Rotina',
    },
    'workouts_selected_count': {
      AppLanguage.es: 'Workouts ({n} seleccionados)',
      AppLanguage.en: 'Workouts ({n} selected)',
      AppLanguage.pt: 'Workouts ({n} selecionados)',
    },
    'no_workouts_tab_hint': {
      AppLanguage.es: 'No hay workouts. Crea uno desde la pestaña Workouts.',
      AppLanguage.en: 'No workouts. Create one from the Workouts tab.',
      AppLanguage.pt: 'Não há workouts. Crie um na aba Workouts.',
    },

    // Player
    'this_workout_no_routines': {
      AppLanguage.es: 'Este workout no tiene rutinas.',
      AppLanguage.en: 'This workout has no routines.',
      AppLanguage.pt: 'Este workout não tem rotinas.',
    },
    'workout_done': {
      AppLanguage.es: '¡Workout completado!',
      AppLanguage.en: 'Workout completed!',
      AppLanguage.pt: 'Workout concluído!',
    },
    'workout_summary': {
      AppLanguage.es: '{name} · {routines} rutinas · {duration}',
      AppLanguage.en: '{name} · {routines} routines · {duration}',
      AppLanguage.pt: '{name} · {routines} rotinas · {duration}',
    },
    'reference_next_session': {
      AppLanguage.es: 'Referencia para la próxima sesión',
      AppLanguage.en: 'Reference for next session',
      AppLanguage.pt: 'Referência para a próxima sessão',
    },
    'next_session_hint': {
      AppLanguage.es: 'Notas, ajustes o referencias para la próxima sesión...',
      AppLanguage.en: 'Notes, adjustments or references for next session...',
      AppLanguage.pt: 'Notas, ajustes ou referências para a próxima sessão...',
    },
    'no_reference_next_hint': {
      AppLanguage.es: 'Sin referencia. Tocá “Editar” para agregar notas.',
      AppLanguage.en: 'No reference. Tap "Edit" to add notes.',
      AppLanguage.pt: 'Sem referência. Toque em "Editar" para adicionar notas.',
    },
    'save_error': {
      AppLanguage.es: 'No se pudo guardar: {error}',
      AppLanguage.en: 'Could not save: {error}',
      AppLanguage.pt: 'Não foi possível salvar: {error}',
    },
    'back_to_previous_routine': {
      AppLanguage.es: 'Volver a la rutina anterior',
      AppLanguage.en: 'Back to previous routine',
      AppLanguage.pt: 'Voltar à rotina anterior',
    },
    'go_to_previous_routine': {
      AppLanguage.es: 'Ir a la rutina anterior',
      AppLanguage.en: 'Go to previous routine',
      AppLanguage.pt: 'Ir para a rotina anterior',
    },
    'exit_workout_title': {
      AppLanguage.es: 'Salir del workout',
      AppLanguage.en: 'Exit workout',
      AppLanguage.pt: 'Sair do workout',
    },
    'exit_workout_confirm': {
      AppLanguage.es: '¿Salir ahora? Si habías avanzado, podrás continuar desde ahí la próxima vez.',
      AppLanguage.en: 'Exit now? If you made progress, you can continue from there next time.',
      AppLanguage.pt: 'Sair agora? Se você avançou, poderá continuar de onde parou na próxima vez.',
    },
    'workout_unfinished': {
      AppLanguage.es: 'Workout sin terminar',
      AppLanguage.en: 'Unfinished workout',
      AppLanguage.pt: 'Workout não terminado',
    },
    'resume_workout_prompt': {
      AppLanguage.es: 'Tienes un entrenamiento anterior de "{name}" ({detail}). ¿Querés reiniciarlo o continuar donde se quedó?',
      AppLanguage.en: 'You have a previous "{name}" session ({detail}). Do you want to restart it or continue where you left off?',
      AppLanguage.pt: 'Você tem um treino anterior de "{name}" ({detail}). Quer reiniciá-lo ou continuar de onde parou?',
    },
    'restart_workout': {
      AppLanguage.es: 'Reiniciar el workout',
      AppLanguage.en: 'Restart workout',
      AppLanguage.pt: 'Reiniciar o workout',
    },
    'continue_where_left_off': {
      AppLanguage.es: 'Continuar donde se quedó anteriormente',
      AppLanguage.en: 'Continue where you left off',
      AppLanguage.pt: 'Continuar de onde parou',
    },
    'preparation': {
      AppLanguage.es: 'Preparación',
      AppLanguage.en: 'Preparation',
      AppLanguage.pt: 'Preparação',
    },
    'rest': {
      AppLanguage.es: 'Descanso',
      AppLanguage.en: 'Rest',
      AppLanguage.pt: 'Descanso',
    },
    'of_total': {
      AppLanguage.es: '{current} de {total}',
      AppLanguage.en: '{current} of {total}',
      AppLanguage.pt: '{current} de {total}',
    },
    'coming_up': {
      AppLanguage.es: 'Se viene: {name}',
      AppLanguage.en: 'Up next: {name}',
      AppLanguage.pt: 'A seguir: {name}',
    },
    'routine_of': {
      AppLanguage.es: 'Rutina {current} de {total}',
      AppLanguage.en: 'Routine {current} of {total}',
      AppLanguage.pt: 'Rotina {current} de {total}',
    },
    'hide_panel': {
      AppLanguage.es: 'Ocultar panel',
      AppLanguage.en: 'Hide panel',
      AppLanguage.pt: 'Ocultar painel',
    },
    'show_panel': {
      AppLanguage.es: 'Mostrar panel',
      AppLanguage.en: 'Show panel',
      AppLanguage.pt: 'Mostrar painel',
    },
    'media_route': {
      AppLanguage.es: 'Salida de audio',
      AppLanguage.en: 'Audio output',
      AppLanguage.pt: 'Saída de áudio',
    },
    'media_route_this_phone': {
      AppLanguage.es: 'Este teléfono',
      AppLanguage.en: 'This phone',
      AppLanguage.pt: 'Este telefone',
    },
    'media_route_speaker': {
      AppLanguage.es: 'Altavoz',
      AppLanguage.en: 'Speaker',
      AppLanguage.pt: 'Alto-falante',
    },
    'media_route_earpiece': {
      AppLanguage.es: 'Auricular del teléfono',
      AppLanguage.en: 'Phone earpiece',
      AppLanguage.pt: 'Auricular do telefone',
    },
    'media_route_wired_headset': {
      AppLanguage.es: 'Auriculares con cable',
      AppLanguage.en: 'Wired headphones',
      AppLanguage.pt: 'Fones com fio',
    },
    'media_route_usb': {
      AppLanguage.es: 'Audio por USB',
      AppLanguage.en: 'USB audio',
      AppLanguage.pt: 'Áudio USB',
    },
    'media_route_bluetooth': {
      AppLanguage.es: 'Bluetooth',
      AppLanguage.en: 'Bluetooth',
      AppLanguage.pt: 'Bluetooth',
    },
    'reconnecting': {
      AppLanguage.es: 'Reconectando…',
      AppLanguage.en: 'Reconnecting…',
      AppLanguage.pt: 'Reconectando…',
    },
    'searching': {
      AppLanguage.es: 'Buscando…',
      AppLanguage.en: 'Searching…',
      AppLanguage.pt: 'Buscando…',
    },
    'connect_device': {
      AppLanguage.es: 'Conectar dispositivo',
      AppLanguage.en: 'Connect device',
      AppLanguage.pt: 'Conectar dispositivo',
    },
    'media_output': {
      AppLanguage.es: 'Salida de audio',
      AppLanguage.en: 'Audio output',
      AppLanguage.pt: 'Saída de áudio',
    },
    'seconds_chip': {
      AppLanguage.es: '{n} seg',
      AppLanguage.en: '{n} sec',
      AppLanguage.pt: '{n} seg',
    },
    'reps_chip': {
      AppLanguage.es: '{n} rep',
      AppLanguage.en: '{n} reps',
      AppLanguage.pt: '{n} rep',
    },
    'reps_x': {
      AppLanguage.es: '{n}× repeticiones',
      AppLanguage.en: '{n}× repetitions',
      AppLanguage.pt: '{n}× repetições',
    },
    'no_media': {
      AppLanguage.es: 'Sin media',
      AppLanguage.en: 'No media',
      AppLanguage.pt: 'Sem mídia',
    },
    'no_instructions': {
      AppLanguage.es: 'Sin instrucciones',
      AppLanguage.en: 'No instructions',
      AppLanguage.pt: 'Sem instruções',
    },
    'previous': {
      AppLanguage.es: 'Anterior',
      AppLanguage.en: 'Previous',
      AppLanguage.pt: 'Anterior',
    },
    'next': {
      AppLanguage.es: 'Siguiente',
      AppLanguage.en: 'Next',
      AppLanguage.pt: 'Próximo',
    },
    'finish': {
      AppLanguage.es: 'Finalizar',
      AppLanguage.en: 'Finish',
      AppLanguage.pt: 'Finalizar',
    },
    'rest_label': {
      AppLanguage.es: 'Descanso',
      AppLanguage.en: 'Rest',
      AppLanguage.pt: 'Descanso',
    },
    'edit_seconds': {
      AppLanguage.es: 'Editar segundos',
      AppLanguage.en: 'Edit seconds',
      AppLanguage.pt: 'Editar segundos',
    },
    'listening': {
      AppLanguage.es: 'Escuchando…',
      AppLanguage.en: 'Listening…',
      AppLanguage.pt: 'Ouvindo…',
    },
    'loading_error': {
      AppLanguage.es: 'No se pudo cargar el workout: {error}',
      AppLanguage.en: 'Could not load workout: {error}',
      AppLanguage.pt: 'Não foi possível carregar o workout: {error}',
    },
    'preparing': {
      AppLanguage.es: 'Preparando…',
      AppLanguage.en: 'Preparing…',
      AppLanguage.pt: 'Preparando…',
    },

    // Spoken / TTS
    'tts_start': {
      AppLanguage.es: 'Inicio. {name}',
      AppLanguage.en: 'Start. {name}',
      AppLanguage.pt: 'Início. {name}',
    },
    'tts_next': {
      AppLanguage.es: 'Siguiente. {name}',
      AppLanguage.en: 'Next. {name}',
      AppLanguage.pt: 'Próximo. {name}',
    },
    'tts_rest': {
      AppLanguage.es: 'Descanso. {seconds} segundos. Siguiente. {name}',
      AppLanguage.en: 'Rest. {seconds} seconds. Next. {name}',
      AppLanguage.pt: 'Descanso. {seconds} segundos. Próximo. {name}',
    },
    'tts_seconds': {
      AppLanguage.es: '{text}, {n} segundos',
      AppLanguage.en: '{text}, {n} seconds',
      AppLanguage.pt: '{text}, {n} segundos',
    },
    'tts_repetitions': {
      AppLanguage.es: '{text}, {n} repeticiones',
      AppLanguage.en: '{text}, {n} repetitions',
      AppLanguage.pt: '{text}, {n} repetições',
    },

    // CSV import errors
    'csv_empty_file': {
      AppLanguage.es: 'El archivo está vacío.',
      AppLanguage.en: 'The file is empty.',
      AppLanguage.pt: 'O arquivo está vazio.',
    },
    'csv_row_missing_name': {
      AppLanguage.es: 'Fila {row}: falta el nombre.',
      AppLanguage.en: 'Row {row}: name is missing.',
      AppLanguage.pt: 'Linha {row}: falta o nome.',
    },
    'csv_step_empty': {
      AppLanguage.es: 'Fila {row}, paso {step}: está vacío.',
      AppLanguage.en: 'Row {row}, step {step}: is empty.',
      AppLanguage.pt: 'Linha {row}, passo {step}: está vazio.',
    },
    'csv_step_format': {
      AppLanguage.es:
          'Fila {row}, paso {step}: usar texto:tipo:cantidad (seg o rep).',
      AppLanguage.en:
          'Row {row}, step {step}: use text:type:amount (sec or rep).',
      AppLanguage.pt:
          'Linha {row}, passo {step}: use texto:tipo:quantidade (seg ou rep).',
    },
    'csv_step_missing_text': {
      AppLanguage.es: 'Fila {row}, paso {step}: falta el texto.',
      AppLanguage.en: 'Row {row}, step {step}: text is missing.',
      AppLanguage.pt: 'Linha {row}, passo {step}: falta o texto.',
    },
    'csv_step_invalid_amount': {
      AppLanguage.es: 'Fila {row}, paso {step}: cantidad inválida.',
      AppLanguage.en: 'Row {row}, step {step}: invalid amount.',
      AppLanguage.pt: 'Linha {row}, passo {step}: quantidade inválida.',
    },
    'csv_step_type': {
      AppLanguage.es: 'Fila {row}, paso {step}: el tipo debe ser seg o rep.',
      AppLanguage.en: 'Row {row}, step {step}: type must be sec or rep.',
      AppLanguage.pt: 'Linha {row}, passo {step}: o tipo deve ser seg ou rep.',
    },
    'csv_row_need_duration_or_reps': {
      AppLanguage.es: 'Fila {row}: ingresá duración o repeticiones.',
      AppLanguage.en: 'Row {row}: enter duration or repetitions.',
      AppLanguage.pt: 'Linha {row}: informe duração ou repetições.',
    },

    // Remaining UI strings (added during the language pass)
    'voice_speed_subtitle': {
      AppLanguage.es: '{n}× (1.0 es normal)',
      AppLanguage.en: '{n}× (1.0 is normal)',
      AppLanguage.pt: '{n}× (1.0 é normal)',
    },
    'detail_only_text': {
      AppLanguage.es: 'Solo el texto de cada paso',
      AppLanguage.en: 'Only the text of each step',
      AppLanguage.pt: 'Apenas o texto de cada passo',
    },
    'detail_say': {
      AppLanguage.es: 'Decir {items}',
      AppLanguage.en: 'Say {items}',
      AppLanguage.pt: 'Dizer {items}',
    },
    'detail_word_reps': {
      AppLanguage.es: 'repeticiones',
      AppLanguage.en: 'repetitions',
      AppLanguage.pt: 'repetições',
    },
    'detail_word_seconds': {
      AppLanguage.es: 'segundos',
      AppLanguage.en: 'seconds',
      AppLanguage.pt: 'segundos',
    },
    'rest_modify_title': {
      AppLanguage.es: 'Modificar descanso',
      AppLanguage.en: 'Edit rest',
      AppLanguage.pt: 'Editar descanso',
    },
    'rest_initial_hint': {
      AppLanguage.es: 'Elegí cuántos segundos de descanso habrá entre rutinas. Se guardará para este workout y no se volverá a preguntar.',
      AppLanguage.en: 'Choose how many seconds of rest there will be between routines. It will be saved for this workout and will not be asked again.',
      AppLanguage.pt: 'Escolha quantos segundos de descanso haverá entre as rotinas. Será salvo para este workout e não será perguntado novamente.',
    },
    'rest_next_hint': {
      AppLanguage.es: 'El nuevo valor se guardará para este workout.',
      AppLanguage.en: 'The new value will be saved for this workout.',
      AppLanguage.pt: 'O novo valor será salvo para este workout.',
    },
    'finished': {
      AppLanguage.es: 'Terminado',
      AppLanguage.en: 'Finished',
      AppLanguage.pt: 'Concluído',
    },
    'add_to_workout_tooltip': {
      AppLanguage.es: 'Agregar a workout',
      AppLanguage.en: 'Add to workout',
      AppLanguage.pt: 'Adicionar ao workout',
    },
    'delete_routines': {
      AppLanguage.es: 'Eliminar rutinas',
      AppLanguage.en: 'Delete routines',
      AppLanguage.pt: 'Excluir rotinas',
    },
    'workout_no_routines_hint': {
      AppLanguage.es: 'No hay rutinas. Crea algunas primero.',
      AppLanguage.en: 'There are no routines. Create some first.',
      AppLanguage.pt: 'Não há rotinas. Crie algumas primeiro.',
    },
    'workout_routines_hint': {
      AppLanguage.es: 'Por defecto se muestran las rutinas que no están en ningún workout. Buscá o cambiá el filtro para ver el resto.',
      AppLanguage.en: 'By default, routines not assigned to any workout are shown. Search or change the filter to see the rest.',
      AppLanguage.pt: 'Por padrão, são mostradas as rotinas que não estão em nenhum workout. Busque ou altere o filtro para ver as demais.',
    },
    'instruction_step_of': {
      AppLanguage.es: 'Paso {current} de {total}',
      AppLanguage.en: 'Step {current} of {total}',
      AppLanguage.pt: 'Passo {current} de {total}',
    },
    'repetition_count': {
      AppLanguage.es: 'Repetición {current} de {total}',
      AppLanguage.en: 'Repetition {current} of {total}',
      AppLanguage.pt: 'Repetição {current} de {total}',
    },
    'every_seconds': {
      AppLanguage.es: 'cada {n} seg',
      AppLanguage.en: 'every {n} sec',
      AppLanguage.pt: 'a cada {n} seg',
    },
    'rest_value': {
      AppLanguage.es: 'Descanso: {n} seg',
      AppLanguage.en: 'Rest: {n} sec',
      AppLanguage.pt: 'Descanso: {n} seg',
    },
    'auto_pause': {
      AppLanguage.es: 'Auto/Pausa',
      AppLanguage.en: 'Auto/Pause',
      AppLanguage.pt: 'Auto/Pausa',
    },
    'only_with_duration': {
      AppLanguage.es: 'Solo con duración',
      AppLanguage.en: 'Duration only',
      AppLanguage.pt: 'Apenas com duração',
    },
    'first_exercise': {
      AppLanguage.es: 'PRIMER EJERCICIO',
      AppLanguage.en: 'FIRST EXERCISE',
      AppLanguage.pt: 'PRIMEIRO EXERCÍCIO',
    },
    'begin': {
      AppLanguage.es: 'Empezar',
      AppLanguage.en: 'Start',
      AppLanguage.pt: 'Começar',
    },
    'tts_second_singular': {
      AppLanguage.es: '{text}, {n} segundo',
      AppLanguage.en: '{text}, {n} second',
      AppLanguage.pt: '{text}, {n} segundo',
    },
    'tts_repetition_singular': {
      AppLanguage.es: '{text}, {n} repetición',
      AppLanguage.en: '{text}, {n} repetition',
      AppLanguage.pt: '{text}, {n} repetição',
    },
    'csv_row_named_need_duration_or_reps': {
      AppLanguage.es: 'Fila {row} ({name}): ingresá duración o repeticiones.',
      AppLanguage.en: 'Row {row} ({name}): enter duration or repetitions.',
      AppLanguage.pt: 'Linha {row} ({name}): informe duração ou repetições.',
    },
  };
}

/// Convenience extension for widgets.
extension AppStringsContext on BuildContext {
  String tr(String key, {Map<String, String> params = const {}}) =>
      AppStrings.of(this, key, params: params);
}
