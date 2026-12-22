import 'dart:io';
import 'package:background_downloader/background_downloader.dart';
import 'package:finamp/models/finamp_models.dart';
import 'package:finamp/services/download_storage.dart';
import 'package:flutter_test/flutter_test.dart';

DownloadLocation external(String root) =>
    DownloadLocation(name: 'removable', relativePath: root, id: 'card', baseDirectory: DownloadLocationType.external);

void main() {
  test('errno takes precedence over text and ENOSPC remains specific', () {
    for (final entry in {
      28: StorageIssue.full,
      2: StorageIssue.missing,
      19: StorageIssue.missing,
      1: StorageIssue.denied,
      13: StorageIssue.denied,
      30: StorageIssue.denied,
      5: StorageIssue.io,
    }.entries) {
      expect(storageIssue(FileSystemException('ENOSPC', '', OSError('failure', entry.key))), entry.value);
    }
    for (final text in ['No space left on device', 'ENOSPC', 'Insufficient space to store the file']) {
      expect(storageIssue(TaskFileSystemException(text)), StorageIssue.full);
    }
    expect(storageIssue(TaskFileSystemException('EACCES')), StorageIssue.denied);
    expect(storageIssue(TaskFileSystemException('No such file or directory')), StorageIssue.missing);
    expect(storageIssue(TaskFileSystemException('unknown')), StorageIssue.io);
    expect(storageIssue(TaskConnectionException('timeout')), isNull);
  });
  test('missing mount never recreates its path or touches completed files', () async {
    final dir = await Directory.systemTemp.createTemp('storage-test');
    addTearDown(() => dir.delete(recursive: true));
    final marker = await File('${dir.path}/completed').writeAsString('keep');
    final card = external(dir.path);
    await card.updateCurrentPath();
    expect(await probeStorage(card, mountedDirectories: () async => [dir.parent]), StorageIssue.missing);
    expect(await probeStorage(card, mountedDirectories: () async => [dir]), isNull);
    expect(dir.listSync(), hasLength(1));
    expect(await marker.readAsString(), 'keep');
    final absent = Directory('${dir.path}/absent');
    final other = external(absent.path);
    await other.updateCurrentPath();
    expect(await probeStorage(other, mountedDirectories: () async => [absent]), StorageIssue.missing);
    expect(await absent.exists(), isFalse);
  });
  testWidgets('cold boot backs off and stops until the intended card is writable', (tester) async {
    final card = external('/test/card');
    int probes = 0, resumes = 0;
    StorageIssue? issue = StorageIssue.missing;
    final gate = DownloadStorage(
      (id) => id == card.id ? card : null,
      () => resumes++,
      probe: (location) async {
        expectSync(location, same(card));
        probes++;
        return issue;
      },
    );
    addTearDown(gate.dispose);
    expect(await gate.ready('card'), isFalse);
    expect(await gate.ready('card'), isFalse);
    expect(probes, 1);
    for (final delay in [2, 8, 30]) {
      final before = probes;
      await tester.pump(Duration(seconds: delay - 1));
      expect(probes, before);
      await tester.pump(const Duration(seconds: 1));
      expect(probes, before + 1);
    }
    await tester.pump(const Duration(hours: 2));
    expect(probes, 4);
    expect(resumes, 0);
    for (final failure in [StorageIssue.denied, StorageIssue.full, StorageIssue.io]) {
      issue = failure;
      await gate.retry();
      expect(gate.issues.value['card'], failure);
      await tester.pump(const Duration(hours: 1));
    }
    expect(probes, 7);
    expect(resumes, 0);
    issue = null;
    await gate.retry();
    expect(gate.paused, isFalse);
    expect(resumes, 1);
  });
  testWidgets('restart validates again and recovery does not substitute other storage', (tester) async {
    final card = external('/test/card');
    final internal = DownloadLocation(
      name: 'internal',
      relativePath: null,
      id: 'internal',
      baseDirectory: DownloadLocationType.internalSupport,
    );
    bool mounted = true;
    int resumes = 0;
    DownloadStorage start() => DownloadStorage(
      (id) => {'card': card, 'internal': internal}[id],
      () => resumes++,
      probe: (location) async {
        expectSync(location.id, 'card');
        return mounted ? null : StorageIssue.missing;
      },
    );
    final first = start();
    expect(await first.ready('card'), isTrue);
    first.dispose();
    mounted = false;
    final next = start();
    addTearDown(next.dispose);
    expect(await next.ready('card'), isFalse);
    expect(await next.ready('internal'), isTrue);
    expect(await next.ready('removed'), isFalse);
    mounted = true;
    await tester.pump(const Duration(seconds: 2));
    expect(resumes, 1);
    expect(next.issues.value, {'removed': StorageIssue.missing});
  });
}
