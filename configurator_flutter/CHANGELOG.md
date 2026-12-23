## 2.0.2

* Release together with `configurator` 2.0.2. No change in this package.

## 2.0.1

* Fix `LocalizeUtil.localize` and `String.translate`, which threw
  `TranslationsException: Locale "en_us" is not a valid BCP47 language tag`
  with i18n_extension 15. The lookup no longer uses `Translations.byId`. It
  reads the current locale from `I18n.locale` and applies the fallback rules
  of i18n_extension 11 (exact locale, language, first locale of that
  language, `en_us`, then the key). The generated `en_us` keys stay the same.
  The returned text is the same as with configurator 1.0.20 and
  i18n_extension 11.
* A missing key no longer prints a "Translation-key ... is missing" line to
  the console.

## 2.0.0

* Release together with `configurator` 2.0.0 (Flutter 3.50 / Dart 3.14
  toolchain support). Verified with Flutter 3.50.4.
* Depend on `configurator: ^2.0.0` (hosted). An app that gets both packages
  by git must add a `dependency_overrides` entry for `configurator`.
* Refresh package metadata and documentation for the multi-runtime
  Configurator repository.
* Update `google_fonts` for current Flutter engine compatibility and raise the
  minimum supported toolchain to Flutter 3.29 and Dart 3.7.
* Update `i18n_extension` to a current Dart 3-compatible release.
* Stop tracking machine-generated Flutter plugin metadata.

## 1.0.20

* Existing Flutter adapter release for the Configurator runtime.

## 0.0.1

* TODO: Describe initial release.
