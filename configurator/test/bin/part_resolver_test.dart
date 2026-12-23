import 'dart:io';

import 'package:configurator/configurator.dart';
import 'package:test/test.dart';

import '../../bin/config_file.dart';
import '../../bin/part_resolver.dart';

void main() {
  ConfigFile config(
    String id, {
    List<String> parts = const [],
    bool? enabled,
    List<YamlI18n> strings = const [],
    List<YamlI18n> i18n = const [],
  }) {
    return ConfigFile(
      id,
      '/configs',
      YamlConfiguration(
        name: id,
        partFiles: parts,
        flags: [if (enabled != null) YamlSetting('enabled', enabled)],
        strings: strings,
        i18n: i18n,
      ),
    );
  }

  group('resolveConfigurationParts', () {
    test('uses declared order and later parts override earlier parts', () {
      final roots = resolveConfigurationParts([
        config('app', parts: ['first', 'second'], enabled: false),
        config('first', enabled: false),
        config('second', enabled: true),
      ]);

      expect(roots, hasLength(1));
      expect(roots.single.config.name, 'app');
      expect(roots.single.config.flags.single.value, isTrue);
    });

    test('composes a shared part independently into every root', () {
      final roots = resolveConfigurationParts([
        config('firstRoot', parts: ['shared']),
        config('secondRoot', parts: ['shared']),
        config('shared', enabled: true),
      ]);

      expect(roots.map((root) => root.config.name), [
        'firstRoot',
        'secondRoot',
      ]);
      expect(
          roots.every((root) => root.config.flags.single.value == true), true);
      expect(
        identical(roots.first.config.flags, roots.last.config.flags),
        isFalse,
      );
    });

    test('merges strings and i18n aliases across a deep part chain', () {
      final roots = resolveConfigurationParts([
        config(
          'root',
          parts: ['base'],
          strings: [
            YamlI18n('greeting', 'en', 'Root hello'),
            YamlI18n('rootOnly', 'en', 'Root only'),
          ],
        ),
        config(
          'base',
          parts: ['override'],
          i18n: [
            YamlI18n('greeting', 'en', 'Base hello'),
            YamlI18n('greeting', 'es', 'Hola'),
          ],
        ),
        config(
          'override',
          strings: [
            YamlI18n('greeting', 'en', 'Override hello'),
            YamlI18n('status', 'en', 'Ready'),
          ],
          i18n: [YamlI18n('status', 'en', 'Ready')],
        ),
      ]);

      expect(
        I18nParser.parse(strings: roots.single.config.resolvedTranslations),
        {
          'greeting': {'en': 'Override hello', 'es': 'Hola'},
          'rootOnly': {'en': 'Root only'},
          'status': {'en': 'Ready'},
        },
      );
    });

    test('rejects missing parts', () {
      expect(
        () => resolveConfigurationParts([
          config('app', parts: ['missing']),
        ]),
        throwsA(
          isA<PartResolutionException>().having(
            (error) => error.message,
            'message',
            contains('references missing part "missing"'),
          ),
        ),
      );
    });

    test('reports the complete cycle', () {
      expect(
        () => resolveConfigurationParts([
          config('a', parts: ['b']),
          config('b', parts: ['c']),
          config('c', parts: ['a']),
        ]),
        throwsA(
          isA<PartResolutionException>().having(
            (error) => error.message,
            'message',
            contains('a -> b -> c -> a'),
          ),
        ),
      );
    });

    test('rejects duplicate ids and repeated part declarations', () {
      expect(
        () => resolveConfigurationParts([config('same'), config('same')]),
        throwsA(
          isA<PartResolutionException>().having(
            (error) => error.message,
            'message',
            contains('Duplicate configuration id "same"'),
          ),
        ),
      );
      expect(
        () => resolveConfigurationParts([
          config('app', parts: ['shared', 'shared']),
          config('shared'),
        ]),
        throwsA(
          isA<PartResolutionException>().having(
            (error) => error.message,
            'message',
            contains('declares part "shared" more than once'),
          ),
        ),
      );
    });
  });
  group('package roots', () {
    ConfigFile configIn(
      String directory,
      String id, {
      List<String> parts = const [],
      bool? enabled,
    }) {
      return ConfigFile(
        id,
        directory,
        YamlConfiguration(
          name: id,
          partFiles: parts,
          flags: [if (enabled != null) YamlSetting('enabled', enabled)],
        ),
      );
    }

    String? rootOf(String directory) {
      for (final root in ['/repo/packages/a', '/repo/packages/b']) {
        if (directory.startsWith(root)) {
          return root;
        }
      }
      return '/repo';
    }

    bool? enabledOf(ConfigFile file) => file.config.flags.single.value as bool;

    test('allows the same id in two package roots', () {
      final roots = resolveConfigurationParts(
        [
          configIn('/repo/packages/a/lib', 'scope', enabled: true),
          configIn('/repo/packages/b/lib', 'scope', enabled: false),
        ],
        packageRootOf: rootOf,
      );

      expect(roots.map((root) => root.directory), [
        '/repo/packages/a/lib',
        '/repo/packages/b/lib',
      ]);
      expect(roots.map(enabledOf), [true, false]);
    });

    test('still rejects the same id twice in one package root', () {
      expect(
        () => resolveConfigurationParts(
          [
            configIn('/repo/packages/a/lib/one', 'scope'),
            configIn('/repo/packages/a/lib/two', 'scope'),
            configIn('/repo/packages/b/lib', 'scope'),
          ],
          packageRootOf: rootOf,
        ),
        throwsA(
          isA<PartResolutionException>().having(
            (error) => error.message,
            'message',
            contains('Duplicate configuration id "scope"'),
          ),
        ),
      );
    });

    test('resolves a part in the same package root first', () {
      final roots = resolveConfigurationParts(
        [
          configIn('/repo/packages/a/lib', 'app', parts: ['shared']),
          configIn('/repo/packages/a/lib/parts', 'shared', enabled: true),
          configIn('/repo/packages/b/lib', 'other', parts: ['shared']),
          configIn('/repo/packages/b/lib/parts', 'shared', enabled: false),
        ],
        packageRootOf: rootOf,
      );

      expect(roots.map((root) => root.config.name), ['app', 'other']);
      expect(roots.map(enabledOf), [true, false]);
    });

    test('resolves a part that exactly one other package root declares', () {
      final roots = resolveConfigurationParts(
        [
          configIn('/repo/lib', 'app', parts: ['shared']),
          configIn('/repo/packages/a/lib', 'shared', enabled: true),
        ],
        packageRootOf: rootOf,
      );

      expect(roots.single.config.name, 'app');
      expect(enabledOf(roots.single), isTrue);
    });

    test('rejects a part that more than one other package root declares', () {
      expect(
        () => resolveConfigurationParts(
          [
            configIn('/repo/lib', 'app', parts: ['shared']),
            configIn('/repo/packages/a/lib', 'shared'),
            configIn('/repo/packages/b/lib', 'shared'),
          ],
          packageRootOf: rootOf,
        ),
        throwsA(
          isA<PartResolutionException>().having(
            (error) => error.message,
            'message',
            contains('references part "shared", which more than one other '
                'package root declares'),
          ),
        ),
      );
    });

    test('still rejects a missing part', () {
      expect(
        () => resolveConfigurationParts(
          [
            configIn('/repo/packages/a/lib', 'app', parts: ['missing']),
            configIn('/repo/packages/b/lib', 'app'),
          ],
          packageRootOf: rootOf,
        ),
        throwsA(
          isA<PartResolutionException>().having(
            (error) => error.message,
            'message',
            contains('references missing part "missing"'),
          ),
        ),
      );
    });

    test('finds package roots from pubspec.yaml files on disk', () {
      final repo = Directory.systemTemp.createTempSync('configurator-roots-');
      addTearDown(() => repo.deleteSync(recursive: true));
      final sep = Platform.pathSeparator;
      for (final package in ['a', 'b']) {
        Directory('${repo.path}${sep}packages$sep$package${sep}lib')
            .createSync(recursive: true);
        File('${repo.path}${sep}packages$sep$package${sep}pubspec.yaml')
            .writeAsStringSync('name: $package\n');
      }
      File('${repo.path}${sep}pubspec.yaml').writeAsStringSync('name: repo\n');

      final roots = resolveConfigurationParts([
        configIn('${repo.path}${sep}packages${sep}a${sep}lib', 'scope'),
        configIn('${repo.path}${sep}packages${sep}b${sep}lib', 'scope'),
      ]);
      expect(roots, hasLength(2));

      expect(
        () => resolveConfigurationParts([
          configIn('${repo.path}${sep}packages${sep}a${sep}lib', 'scope'),
          configIn('${repo.path}${sep}packages${sep}a', 'scope'),
        ]),
        throwsA(isA<PartResolutionException>()),
      );
    });
  });
}
