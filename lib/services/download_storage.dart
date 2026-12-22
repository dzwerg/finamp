import 'dart:async';
import 'dart:io';

import 'package:background_downloader/background_downloader.dart';
import 'package:finamp/models/finamp_models.dart';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as path;
import 'package:path_provider/path_provider.dart';

enum StorageIssue { missing, denied, full, io }

/// Dart file operations supply errno. The platform downloader only supplies
/// a description, and its filesystem exception also covers unmounted volumes.
StorageIssue? storageIssue(Object? error) {
  final errno = error is FileSystemException ? error.osError?.errorCode : null;
  if (errno != null && errno > 0) {
    return switch (errno) {
      28 => StorageIssue.full,
      1 || 13 || 30 => StorageIssue.denied,
      2 || 6 || 19 || 20 => StorageIssue.missing,
      _ => StorageIssue.io,
    };
  }
  final text = error is TaskException ? error.description : error?.toString() ?? '';
  if (RegExp(
    r'\bENOSPC\b|No space left on device|Insufficient space to store the file',
    caseSensitive: false,
  ).hasMatch(text)) {
    return StorageIssue.full;
  }
  if (RegExp(
    r'\b(EACCES|EPERM|EROFS)\b|permission denied|read.only file system|access denied',
    caseSensitive: false,
  ).hasMatch(text)) {
    return StorageIssue.denied;
  }
  if (RegExp(
    r'\b(ENOENT|ENODEV|ENXIO)\b|no such file or directory|not mounted|unmounted',
    caseSensitive: false,
  ).hasMatch(text)) {
    return StorageIssue.missing;
  }
  return error is FileSystemException || error is TaskFileSystemException ? StorageIssue.io : null;
}

int transferLimit(FinampSettings settings) =>
    settings.lowConcurrencyDownloads ? settings.lowDownloadLimit.clamp(1, 2) : settings.maxConcurrentDownloads;

typedef LocationLookup = DownloadLocation? Function(String? id);
typedef StorageProbe = Future<StorageIssue?> Function(DownloadLocation location);

/// Never create a missing root. On Android the app-specific directory must
/// still be among those reported by the OS, even when a stale path exists.
Future<StorageIssue?> probeStorage(
  DownloadLocation location, {
  Future<List<Directory>?> Function()? mountedDirectories,
}) async {
  final root = location.currentPath;
  if (!path.isAbsolute(root)) return StorageIssue.missing;
  try {
    if (location.baseDirectory == DownloadLocationType.external && (Platform.isAndroid || mountedDirectories != null)) {
      final roots = await (mountedDirectories ?? getExternalStorageDirectories)();
      if (roots == null || !roots.any((d) => path.equals(root, d.path))) return StorageIssue.missing;
    }
    final directory = Directory(root);
    // createTemp is exclusive and never creates missing parent directories.
    final test = await directory.createTemp('.finamp-write-');
    try {
      final file = File(path.join(test.path, 'probe'));
      await file.writeAsBytes(const [1], flush: true);
    } finally {
      // Only remove this probe. Never recursively delete a storage directory.
      final file = File(path.join(test.path, 'probe'));
      if (await file.exists()) await file.delete();
      await test.delete();
    }
    return null;
  } on FileSystemException catch (error) {
    return storageIssue(error);
  } on Exception {
    return StorageIssue.io;
  }
}

class StorageUnavailable implements Exception {
  const StorageUnavailable();
}

/// Queued work lives in Isar. Only the temporary pause and retry budget
/// are in memory. A new process must validate each destination again.
class DownloadStorage {
  DownloadStorage(this.lookup, this.onResume, {this.probe = probeStorage});

  final LocationLookup lookup;
  final VoidCallback onResume;
  final StorageProbe probe;
  final issues = ValueNotifier<Map<String?, StorageIssue>>(const {});
  final _pending = <String?, Future<bool>>{};
  final _timers = <String?, Timer>{};
  final _attempts = <String?, int>{};
  final _validated = <String?, (DownloadLocation, Stopwatch)>{};
  static const delays = [Duration(seconds: 2), Duration(seconds: 8), Duration(seconds: 30)];

  bool blocked(String? id) => issues.value.containsKey(id);
  bool get paused => issues.value.isNotEmpty;

  void pause(String? id, StorageIssue issue, {bool automatic = false}) {
    _validated.remove(id);
    if (issues.value[id] != issue) issues.value = {...issues.value, id: issue};
    if (!automatic || issue != StorageIssue.missing || id == null) {
      _timers.remove(id)?.cancel();
      return;
    }
    final attempt = _attempts[id] ?? 0;
    if (attempt >= delays.length || _timers.containsKey(id)) return;
    _attempts[id] = attempt + 1;
    _timers[id] = Timer(delays[attempt], () {
      _timers.remove(id);
      unawaited(_retry(id));
    });
  }

  Future<bool> ready(String? id) async {
    if (blocked(id)) return false;
    final location = lookup(id);
    if (location != null) {
      if (!location.baseDirectory.needsPath) return true;
      final cached = _validated[id];
      if (cached != null &&
          identical(cached.$1, location) &&
          cached.$2.elapsed < const Duration(seconds: 2) &&
          Directory(location.currentPath).existsSync()) {
        return true;
      }
    }
    return _check(id);
  }

  Future<bool> _check(String? id) => _pending.putIfAbsent(
    id,
    () => _validate(id).whenComplete(() {
      _pending.remove(id);
    }),
  );

  Future<bool> _validate(String? id) async {
    final location = lookup(id);
    final issue = location == null ? StorageIssue.missing : await probe(location);
    if (issue != null || location == null || !identical(location, lookup(id))) {
      pause(id, issue ?? StorageIssue.missing, automatic: location != null);
      return false;
    }
    _validated[id] = (location, Stopwatch()..start());
    _timers.remove(id)?.cancel();
    _attempts.remove(id);
    if (blocked(id)) issues.value = {...issues.value}..remove(id);
    return true;
  }

  Future<void> _retry(String? id) async {
    if (blocked(id) && await _check(id)) onResume();
  }

  Future<void> retry() async {
    for (final id in issues.value.keys.toList()) {
      _attempts.remove(id);
      _timers.remove(id)?.cancel();
      await _retry(id);
    }
  }

  void dispose() {
    for (final timer in _timers.values) {
      timer.cancel();
    }
    issues.dispose();
  }
}
