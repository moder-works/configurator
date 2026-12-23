import 'package:configurator/configurator.dart';
import 'package:configurator/src/models/processed_config.dart';
import 'package:test/test.dart';

import '../../bin/config_file.dart';
import '../../bin/part_resolver.dart';

void main() {
  ConfigFile config(
    String id, {
    List<String> parts = const [],
    List<YamlI18n> i18n = const [],
    List<YamlSetting> misc = const [],
  }) {
    return ConfigFile(
      id,
      '/configs',
      YamlConfiguration(name: id, partFiles: parts, i18n: i18n, misc: misc),
    );
  }

  // Discovery order: root, second, first. Declared order: first, second.
  // 2.0.1 composed parts in declared order, so "secondYes" came last and won.
  // 1.0.20 composed parts in discovery order, so "firstYes" came last and won.
  List<ConfigFile> files() => [
        config(
          'root',
          parts: ['first', 'second'],
          misc: [
            YamlSetting('questions', [
              {'label': 'Yes', 'tooltip': ''},
            ]),
          ],
        ),
        config(
          'second',
          i18n: [
            YamlI18n('secondYes', 'en_us', 'Yes'),
            YamlI18n('secondEmpty', 'en_us', ''),
          ],
        ),
        config(
          'first',
          i18n: [
            YamlI18n('firstYes', 'en_us', 'Yes'),
            YamlI18n('firstEmpty', 'en_us', ''),
          ],
        ),
      ];

  test('keeps the 1.0.20 composition order for literal matching', () {
    final root = resolveConfigurationParts(files()).single.config;

    expect(
      root.translationMatchOrder!.map((entry) => entry.name),
      ['secondYes', 'secondEmpty', 'firstYes', 'firstEmpty'],
    );
  });

  test('replaces a literal with the key that 1.0.20 chose', () async {
    final root = resolveConfigurationParts(files()).single.config;

    final generated = await ProcessedConfig('Test', root).write(true) as String;

    expect(generated, contains('{"label":"firstYes","tooltip":"firstEmpty"}'));
  });

  test('without the 1.0.20 order, the last declared part wins', () async {
    final root = resolveConfigurationParts(files()).single.config
      ..translationMatchOrder = null;

    final generated = await ProcessedConfig('Test', root).write(true) as String;

    expect(
        generated, contains('{"label":"secondYes","tooltip":"secondEmpty"}'));
  });
}
