import 'dart:convert';

import 'package:code_builder/code_builder.dart';
import 'package:configurator/configurator.dart';
import 'package:configurator/src/utils/string_ext.dart';
import 'package:configurator/src/utils/type_ext.dart';
import 'package:configurator/src/writers/writer.dart';

/// A code generator that creates a configuration scope class from various configuration settings.
///
/// This writer generates a Dart class that extends [ConfigScope] and contains all the
/// configuration values loaded from YAML files. The generated class includes:
/// * Flags (boolean values)
/// * Colors (color values in hex or RGB format)
/// * Text styles (font styles and properties)
/// * Routes (application navigation routes)
/// * Images (asset paths or URLs)
/// * Sizes (numeric dimensions)
/// * Margins and padding (spacing values)
/// * Miscellaneous values
/// * Internationalization strings
///
/// Example of generated code:
/// ```dart
/// class GeneratedMyConfig extends ConfigScope {
///   const GeneratedMyConfig();
///
///   @override
///   String get name => 'my_config';
///
///   @override
///   int get weight => 100;
///
///   @override
///   Map<String, bool> get flags => const {
///     'isDarkMode': true,
///     'isDebug': false,
///   };
///
///   // ... other getters for colors, text styles, etc.
/// }
/// ```
class ConfigWriter extends Writer {
  /// The name of the configuration scope
  final String name;

  /// The weight of this configuration scope (determines precedence)
  final int weight;

  /// The list of internationalization strings
  final List<YamlI18n> strings;

  /// The list of route configurations
  final List<YamlRoute> routes;

  /// The list of text style configurations
  final List<YamlTextStyle> textStyles;

  /// The list of boolean flag settings
  late final List<YamlSetting<String, bool>> flags;

  /// The list of color settings (in hex or RGB format)
  late final List<YamlSetting<String, String>> colors;

  /// The list of miscellaneous settings
  late final List<YamlSetting<String, dynamic>> misc;

  /// The list of size settings
  late final List<YamlSetting> sizes;

  /// The list of image settings (asset paths or URLs)
  late final List<YamlSetting<String, dynamic>> images;

  /// The list of margin settings
  late final List<YamlSetting<String, double>> margins;

  /// The list of padding settings
  late final List<YamlSetting<String, double>> padding;

  /// The parsed translations map
  late final Map<String, dynamic> translations;

  /// The `i18n` entries in the 1.0.20 composition order, used only to find
  /// the translation key for a literal string. See
  /// [YamlConfiguration.translationMatchOrder].
  final List<YamlI18n>? translationMatchStrings;

  /// The map that [findTranslationKeyForString] searches. It has the 1.0.20
  /// key order and values when [translationMatchStrings] is set.
  late final Map<String, dynamic> _matchTranslations =
      translationMatchStrings == null
          ? translations
          : I18nParser.parse(
              strings: translationMatchStrings!,
              shareResultAcrossLocales: true,
            );

  /// Creates a new [ConfigWriter] instance.
  ///
  /// Parameters:
  /// * [name] - The name of the configuration scope
  /// * [weight] - The weight of this configuration scope
  /// * [strings] - The list of internationalization strings
  /// * [textStyles] - The list of text style configurations
  /// * [routes] - The list of route configurations
  /// * [flags] - The list of boolean flag settings
  /// * [sizes] - The list of size settings
  /// * [colors] - The list of color settings
  /// * [misc] - The list of miscellaneous settings
  /// * [images] - The list of image settings
  /// * [margins] - The list of margin settings
  /// * [padding] - The list of padding settings
  ConfigWriter({
    required this.name,
    required this.weight,
    required this.strings,
    this.translationMatchStrings,
    required this.textStyles,
    required this.routes,
    required List<YamlSetting> flags,
    required List<YamlSetting> sizes,
    required List<YamlSetting> colors,
    required List<YamlSetting> misc,
    required List<YamlSetting> images,
    required List<YamlSetting> margins,
    required List<YamlSetting> padding,
  }) {
    this.flags = flags.convert<String, bool>();
    this.colors = colors.convert<String, String>();
    this.misc = misc.convert<String, dynamic>();
    this.sizes = sizes.convert<String, double>();
    this.margins = margins.convert<String, double>();
    this.padding = padding.convert<String, double>();
    this.images = images.convert<String, dynamic>();

    translations = I18nParser.parse(
      strings: strings,
    );
  }

  @override

  /// Generates the configuration scope class.
  ///
  /// This method creates a Dart class that extends [ConfigScope] and includes
  /// all the configuration values as getters. The class is generated using the
  /// code_builder package.
  ///
  /// Returns:
  /// * A [Spec] object representing the generated class
  Spec write() {
    return Class((builder) {
      builder
        ..name = 'Generated$name'
        ..extend = refer('ConfigScope')
        ..constructors.add(
          Constructor(
            (b) {
              b.constant = true;
            },
          ),
        )
        ..fields.addAll([
          _nameField(),
          _valueGetter(
            name: 'weight',
            returnType: 'int',
            assignment: Code('$weight'),
          ),
          _valueGetter(
            name: 'flags',
            returnType: 'Map<String, bool>',
            assignment: Code(() {
              Map<String, bool> map = {};

              for (var f in flags) {
                var key = '"${f.name}"';

                if (map.containsKey(key) && map[key] != f.value) {
                  throw Exception('Duplicate Flag Key Detected: $key');
                }
                map[key] = f.value;
              }

              return 'const ${map.toString()}';
            }()),
          ),
          _valueGetter(
            name: 'images',
            returnType: 'Map<String, dynamic>',
            assignment: Code(() {
              Map<String, dynamic> map = {};

              for (var f in images) {
                var key = '"${f.name.canonicalize}"';

                if (map.containsKey(key) && map[key] != f.value) {
                  throw Exception('Duplicate Image Key Detected: $key');
                }

                map[key] = () {
                  if (f.value is String) {
                    return '\'${f.value}\'';
                  } else if (f.value is List) {
                    return f.value.map((v) => '\'$v\'').toList();
                  }
                }();
              }

              return 'const ${map.toString()}';
            }()),
          ),
          _valueGetter(
            name: 'colors',
            returnType: 'Map<String, String>',
            assignment: Code(() {
              Map<String, String> map = {};

              for (var f in colors) {
                var key = '"${f.name.canonicalize}"';

                if (map.containsKey(key) && map[key] != f.value) {
                  throw Exception('Duplicate Color Key Detected: $key');
                }

                map[key] = '\'${f.value}\'';
              }

              return 'const ${map.toString()}';
            }()),
          ),
          _valueGetter(
            name: 'sizes',
            returnType: 'Map<String, double>',
            assignment: Code(() {
              Map<String, double> map = {};

              for (var f in sizes) {
                var key = '"${(f.name as String).canonicalize}"';

                if (map.keys.contains(key)) {
                  throw Exception('Duplicate Size Key Detected: $key');
                }

                map[key] = f.value;
              }

              return 'const ${map.toString()}';
            }()),
          ),
          _valueGetter(
            name: 'padding',
            returnType: 'Map<String, double>',
            assignment: Code(() {
              Map<String, double> map = {};

              for (var f in padding) {
                var key = '"${f.name.canonicalize}"';

                if (map.keys.contains(key)) {
                  throw Exception('Duplicate Padding Key Detected: $key');
                }

                map[key] = f.value;
              }

              return 'const ${map.toString()}';
            }()),
          ),
          _valueGetter(
            name: 'margins',
            returnType: 'Map<String, double>',
            assignment: Code(() {
              Map<String, double> map = {};

              for (var f in margins) {
                var key = '"${f.name.canonicalize}"';

                if (map.keys.contains(key)) {
                  throw Exception('Duplicate Margin Key Detected: $key');
                }

                map[key] = f.value;
              }

              return 'const ${map.toString()}';
            }()),
          ),
          _valueGetter(
            name: 'misc',
            returnType: 'Map<String, dynamic>',
            assignment: Code(() {
              Map<String, dynamic> map = {};

              for (var f in misc) {
                var key = '"${(f.name).canonicalize}"';

                if (map.keys.contains(key)) {
                  throw Exception('Duplicate Misc Key Detected: $key');
                }

                map[key] = () {
                  if (f.value is String) {
                    return '\'${f.value}\'';
                  } else if (f.value is List) {
                    return '[${(f.value as List).map((v) {
                      dynamic tryFindTranslation(dynamic input) {
                        if (input is List) {
                          return input
                              .map((e) => tryFindTranslation(e))
                              .toList();
                        } else if (input is Map) {
                          return input.map((key, value) {
                            return MapEntry(key, tryFindTranslation(value));
                          });
                        } else if (input is String) {
                          return findTranslationKeyForString(input);
                        } else {
                          return input;
                        }
                      }

                      v = tryFindTranslation(v);

                      return jsonEncode(v).replaceAll('\\\\', '\\');
                    }).join(',')}]';
                  }

                  return f.value;
                }();
              }

              return 'const ${map.toString()}';
            }()),
          ),
          _valueGetter(
            name: 'textStyles',
            returnType: 'Map<String, dynamic>',
            assignment: Code(() {
              Map<String, dynamic> map = {};

              Map mapSanitize(Map map) {
                return map.map((key, value) {
                  return MapEntry('"$key"', () {
                    if (value is String) {
                      return '"$value"';
                    } else if (value is Map) {
                      return mapSanitize(value);
                    } else {
                      return value;
                    }
                  }());
                });
              }

              for (var f in textStyles) {
                var key = '"${f.key.canonicalize}"';

                if (map.keys.contains(key)) {
                  throw Exception('Duplicate TextStyle Key Detected: $key');
                }

                map[key] = () {
                  return mapSanitize(f.toJson());
                }();
              }

              return 'const ${map.toString()}';
            }()),
          ),
          _valueGetter(
            name: 'routes',
            returnType: 'Map<int, String>',
            assignment: Code(() {
              Map<int, String> map = {};

              for (var f in routes) {
                if (map.keys.contains(f.id)) {
                  throw Exception(
                      'Duplicate Route ID Detected: (${f.id} : ${f.path})');
                }
                map[f.id] = '\'${f.path}\'';
              }

              return 'const ${map.toString()}';
            }()),
          ),
          _valueGetter(
            name: 'translations',
            returnType: 'Map<String, Map<String, String>>',
            assignment: Code(() {
              var data = jsonEncode(translations).replaceAll(r'\\', r'\');

              var v = data.replaceAll(r'+$', r'+\$');

              return 'const $v';
            }()),
          ),
        ]);
    });
  }

  Field _nameField() {
    return Field((builder) {
      builder
        ..name = 'name'
        ..modifier = FieldModifier.final$
        ..annotations.add(refer('override'))
        ..type = refer('String')
        ..assignment = Code('"__Generated$name"');
    });
  }

  Field _valueGetter({
    required String name,
    required String returnType,
    required Code assignment,
  }) {
    return Field((builder) {
      builder
        ..name = name
        ..annotations.add(refer('override'))
        ..modifier = FieldModifier.final$
        ..type = refer(returnType)
        ..assignment = assignment;
    });
  }

  String? findTranslationKeyForString(String input) {
    try {
      String? result;

      bool checkTranslationsForString(Map i) {
        for (var entry in i.entries) {
          if (entry.value is String && entry.value == input) {
            return true;
          } else if (entry.value is Map) {
            return checkTranslationsForString(entry.value);
          }
        }

        return false;
      }

      // The last key whose text matches wins. The 1.0.20 order decides which
      // key that is when more than one key has the same text.
      for (var entry in _matchTranslations.entries) {
        var translationKey = entry.key;

        if (entry.value is Map) {
          bool deepCheck = checkTranslationsForString(entry.value);

          if (deepCheck) {
            result = translationKey;
          }
        } else if (entry.value is String && entry.value == input) {
          result = translationKey;
        }
      }

      return result ?? input;
    } catch (e) {
      print(e);
    }

    return null;
  }
}
