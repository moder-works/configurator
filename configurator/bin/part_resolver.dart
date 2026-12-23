import 'dart:io';

import 'package:configurator/configurator.dart';

import 'config_file.dart';

/// A deterministic part-graph validation or composition failure.
class PartResolutionException implements Exception {
  const PartResolutionException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Returns the package root of a configuration directory: the nearest
/// directory, at or above [directory], that holds a `pubspec.yaml` file.
/// Returns `null` when no such directory exists.
typedef PackageRootResolver = String? Function(String directory);

/// Validates and composes configuration parts in their declared order.
///
/// Later entries in a `parts` list override earlier entries, matching the
/// existing [YamlConfiguration.operator +] behavior. Shared parts are resolved
/// once and copied into each parent, so one root can never mutate another.
///
/// Configuration ids must be unique inside one package root (the nearest
/// directory with a `pubspec.yaml`). Two package roots can each own a
/// configuration with the same id, because each generates its own file in
/// its own package. A part reference resolves to the configuration with that
/// id in the same package root. When the same package root has no such id,
/// the reference resolves to the only configuration with that id in another
/// package root; when more than one other package root has it, the reference
/// is ambiguous and is rejected.
List<ConfigFile> resolveConfigurationParts(
  List<ConfigFile> files, {
  Iterable<String>? rootIds,
  PackageRootResolver? packageRootOf,
}) {
  final rootOf = packageRootOf ?? _cachedPackageRootResolver();
  final packageRoots = [for (final file in files) rootOf(file.directory)];
  final byRootAndId = <String?, Map<String, int>>{};
  final byId = <String, List<int>>{};

  for (var index = 0; index < files.length; index++) {
    final file = files[index];
    final id = file.config.name;
    if (id.trim().isEmpty) {
      throw PartResolutionException(
        'Configuration ${_sourcePath(file)} must declare a non-empty id.',
      );
    }
    final idsInRoot = byRootAndId.putIfAbsent(packageRoots[index], () => {});
    final existing = idsInRoot[id];
    if (existing != null) {
      throw PartResolutionException(
        'Duplicate configuration id "$id" in '
        '${_sourcePath(files[existing])} and ${_sourcePath(file)}.',
      );
    }
    idsInRoot[id] = index;
    byId.putIfAbsent(id, () => []).add(index);
  }

  // The resolved part file indexes of each file, in declared order.
  final partsOf = <List<int>>[];
  for (var index = 0; index < files.length; index++) {
    final file = files[index];
    final seen = <String>{};
    final resolved = <int>[];
    for (final partId in file.config.partFiles) {
      if (!seen.add(partId)) {
        throw PartResolutionException(
          'Configuration "${file.config.name}" declares part "$partId" '
          'more than once.',
        );
      }
      final sameRoot = byRootAndId[packageRoots[index]]![partId];
      if (sameRoot != null) {
        resolved.add(sameRoot);
        continue;
      }
      final candidates = byId[partId] ?? const <int>[];
      if (candidates.isEmpty) {
        throw PartResolutionException(
          'Configuration "${file.config.name}" references missing part '
          '"$partId".',
        );
      }
      if (candidates.length > 1) {
        throw PartResolutionException(
          'Configuration "${file.config.name}" in ${_sourcePath(file)} '
          'references part "$partId", which more than one other package '
          'root declares: '
          '${candidates.map((candidate) => _sourcePath(files[candidate])).join(', ')}.',
        );
      }
      resolved.add(candidates.single);
    }
    partsOf.add(resolved);
  }

  final state = <int, int>{};
  final stack = <int>[];

  void visit(int index) {
    if (state[index] == 2) {
      return;
    }
    if (state[index] == 1) {
      final cycleStart = stack.indexOf(index);
      final cycle = [...stack.sublist(cycleStart), index];
      throw PartResolutionException(
        'Configuration part cycle detected: '
        '${cycle.map((node) => files[node].config.name).join(' -> ')}.',
      );
    }

    state[index] = 1;
    stack.add(index);
    for (final part in partsOf[index]) {
      visit(part);
    }
    stack.removeLast();
    state[index] = 2;
  }

  for (var index = 0; index < files.length; index++) {
    visit(index);
  }

  final referenced = {for (final parts in partsOf) ...parts};
  final memo = <int, YamlConfiguration>{};

  YamlConfiguration compose(int index) {
    final cached = memo[index];
    if (cached != null) {
      return _copyConfiguration(cached);
    }

    final result = _copyConfiguration(files[index].config);
    for (final part in partsOf[index]) {
      result + compose(part);
    }
    memo[index] = _copyConfiguration(result);
    return result;
  }

  final idsToEmit = rootIds?.toSet();
  return [
    for (var index = 0; index < files.length; index++)
      if (idsToEmit == null
          ? !referenced.contains(index)
          : idsToEmit.contains(files[index].config.name))
        ConfigFile(
          files[index].name,
          files[index].directory,
          compose(index),
        ),
  ];
}

PackageRootResolver _cachedPackageRootResolver() {
  final cache = <String, String?>{};

  String? resolve(String path) {
    final directory = Directory(path).absolute;
    final key = directory.path;
    if (cache.containsKey(key)) {
      return cache[key];
    }
    final String? root;
    if (File('$key${Platform.pathSeparator}pubspec.yaml').existsSync()) {
      root = key;
    } else {
      final parent = directory.parent;
      root = parent.path == key ? null : resolve(parent.path);
    }
    cache[key] = root;
    return root;
  }

  return resolve;
}

YamlConfiguration _copyConfiguration(YamlConfiguration source) {
  return YamlConfiguration(
    name: source.name,
    partFiles: source.partFiles,
    weight: source.weight,
    flags: source.flags,
    colors: source.colors,
    images: source.images,
    misc: source.misc,
    textStyles: source.textStyles,
    sizes: source.sizes,
    routes: source.routes,
    strings: source.strings,
    padding: source.padding,
    margins: source.margins,
    i18n: source.i18n,
  );
}

String _sourcePath(ConfigFile file) {
  return '${file.directory}/${file.name}.config.yaml';
}
