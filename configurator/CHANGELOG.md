## 2.0.2

* A literal string value in `misc` (for example `label: Yes` or
  `tooltip: ""`) again gets the same translation key as in 1.0.20. The
  generator replaces a literal with the last translation key that has the
  same text. 2.0.0 and 2.0.1 composed parts in declared order, so a
  different key could come last. The generator now finds the key in the
  1.0.20 composition order (parts in discovery order, later parts appended).
  The generated `translations` map and all other output do not change.

## 2.0.1

* Check configuration ids for duplicates only inside one package root (the
  nearest directory with a `pubspec.yaml`). A root run that also scans
  nested packages, for example `dart run configurator` in an app root that
  holds `packages/core`, no longer stops when 2 packages each own a
  configuration with the same id. Each package generates its own file.
* A part reference resolves to the configuration with that id in the same
  package root first. When the same package root has no such id, it resolves
  to the only configuration with that id in another package root, as in
  2.0.0. When more than one other package root declares that id, generation
  stops with an "ambiguous part" error.
* The same id 2 times in one package root, a missing part and a repeated
  part declaration still stop generation.
* Generated output does not change for configurations without a duplicate id.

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
