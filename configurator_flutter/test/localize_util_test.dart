import 'dart:ui';

import 'package:configurator_flutter/configurator_flutter.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:i18n_extension/i18n_extension.dart';

void main() {
  // The generated `translations` maps use lowercase, underscore locale keys
  // (for example "en_us"), as configurator 1.0.20 did with i18n_extension 11.
  Configuration configWith(Map<String, Map<String, String>> translations) {
    return Configuration(
      scopes: [ProxyScope(name: 'test', translations: translations)],
    );
  }

  final config = configWith({
    'appTitle': {'en_us': 'Savana', 'es_us': 'Savana ES', 'pt': 'Savana PT'},
    'onlyEnglish': {'en_us': 'Only English'},
    'onlyLanguage': {'es': 'Solo idioma', 'en_us': 'Language only'},
    'otherCountry': {'pt_br': 'Olá', 'en_us': 'Hello'},
  });

  tearDown(() => I18n.define(const Locale('en', 'US')));

  group('LocalizeUtil.localize', () {
    test('returns the en_us text and does not throw for en_us keys', () {
      I18n.define(const Locale('en', 'US'));

      expect(LocalizeUtil.localize(config, 'appTitle'), 'Savana');
      expect('appTitle'.translate(config), 'Savana');
    });

    test('returns the exact locale text first', () {
      I18n.define(const Locale('es', 'US'));

      expect(LocalizeUtil.localize(config, 'appTitle'), 'Savana ES');
    });

    test('falls back to the language, then to a locale of that language', () {
      I18n.define(const Locale('es', 'MX'));
      expect(LocalizeUtil.localize(config, 'onlyLanguage'), 'Solo idioma');
      expect(LocalizeUtil.localize(config, 'appTitle'), 'Savana ES');

      I18n.define(const Locale('pt', 'PT'));
      expect(LocalizeUtil.localize(config, 'otherCountry'), 'Olá');
    });

    test('falls back to en_us, then to the key', () {
      I18n.define(const Locale('fr', 'FR'));

      expect(LocalizeUtil.localize(config, 'onlyEnglish'), 'Only English');
      expect(LocalizeUtil.localize(config, 'missingKey'), 'missingKey');
    });
  });
}
