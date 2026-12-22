## 2.0.0

Major release. It contains breaking changes in generation behaviour since
1.0.20:

* Configurations that reference a missing part or a missing definitions id,
  or that declare a part more than once, now stop generation with an error.
  1.0.20 ignored these cases.
* Translations from `strings` and `i18n` now go into the generated
  `translations` map (1.0.20 generated an empty map for some configurations).
* `configurator_flutter` now depends on `configurator` as a hosted package
  (`^2.0.0`) instead of a git ref.

Changes:

* Support the Flutter 3.50 / Dart 3.14 code-generation toolchain: widen
  `dart_style` to `>=3.0.0 <4.0.0`, so the package resolves with `analyzer`
  13-14 (for example `dart_style` 3.1.14 with `analyzer` 14.8.0). Apps no
  longer need a `dart_style` dependency override.
* Format generated Dart code at language version 3.10 or lower. Generated
  `*.config.dart` files stay byte-identical across `dart_style` 3.x releases
  (3.1.10 and later otherwise change the output style).
* The lower bound of `dart_style` moves from 2.3.6 to 3.0.0. dart_style 2.3.6
  has no `languageVersion` parameter, which the generator already needed.
* Add Python and TypeScript generation targets while preserving Dart as the
  default.
* Normalize `strings` and `i18n` into one portable translation collection.
* Make part overrides deterministic by semantic key.
* Align scope mutation, defaults, and image-list behavior across runtimes.
* Validate part graphs, load transitive parts for filtered roots, and report
  missing parts, repeated IDs, and cycles before generation.
* Resolve external definitions in memory across portable configuration shapes
  without rewriting source YAML.
* Validate CLI options and replace multi-target outputs as a recoverable batch.
* Fix cross-locale translation merging and add executable Python/TypeScript
  conformance coverage.
* Remove unused Flutter-only and generator dependencies from the core package.

## 1.0.20

* Existing Dart runtime and YAML generator release.

## 0.0.1

* TODO: Describe initial release.
