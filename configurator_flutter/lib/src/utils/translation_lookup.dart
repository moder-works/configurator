/// Translation lookup with the rules of i18n_extension 11 (i18n_extension_core
/// 2.0.7), which configurator 1.0.20 used.
///
/// Configurator generates `translations` maps with lowercase, underscore
/// locale keys such as `en_us`. i18n_extension 14 and later reject those keys
/// in `Translations.byId`, because they are not BCP47 language tags. This
/// lookup keeps the old keys and returns the same text as before.
///
/// This file has no Flutter or i18n_extension import, so its result can be
/// compared with the original library in a plain Dart test.
library;

/// The default locale of configurator translations.
const String defaultTranslationLocale = 'en_us';

/// Returns a locale string in the old i18n_extension form: the given
/// `Locale.toString()` value (for example `en_US`), in lowercase, without
/// leading or trailing underscores or spaces (for example `en_us`).
String legacyLocaleString(String localeToString) {
  return localeToString.toLowerCase().replaceAll(RegExp(r'^[_ ]+|[_ ]+$'), '');
}

/// Returns the text for [key] in [locale], with the fallback rules of
/// i18n_extension 11:
///
/// 1. The text for [locale] (for example `es_mx`).
/// 2. If [locale] has a country, the text for its language (`es`).
/// 3. The first text, in map order, whose locale has the same language
///    (`es_us`).
/// 4. The text for [defaultLocale] (`en_us`).
/// 5. The key itself.
///
/// [translations] maps each key to its text per locale. [locale] and the
/// locale keys must already be in the old form (lowercase, `_`).
String lookupTranslation(
  Map<String, Map<String, String>> translations,
  String key,
  String locale, {
  String defaultLocale = defaultTranslationLocale,
}) {
  final textByLocale = translations[key];
  if (textByLocale == null) {
    return key;
  }

  final effectiveLocale = locale.toLowerCase();

  final exact = textByLocale[effectiveLocale];
  if (exact != null) {
    return exact;
  }

  final language = _language(effectiveLocale);
  if (effectiveLocale.contains('_')) {
    final general = textByLocale[language];
    if (general != null) {
      return general;
    }
  }

  for (final entry in textByLocale.entries) {
    if (_language(entry.key) == language) {
      return entry.value;
    }
  }

  return textByLocale[defaultLocale] ?? key;
}

String _language(String locale) => locale.split('_')[0];
