import 'dart:async';

import 'package:audio_service/audio_service.dart';
import 'package:finamp/models/finamp_models.dart';
import 'package:finamp/services/display_progress.dart';
import 'package:finamp/services/download_presentation.dart';
import 'package:finamp/services/eink_policy.dart';
import 'package:finamp/services/progress_state_stream.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rxdart/rxdart.dart';

void main() {
  testWidgets('default off passes through the original stream', (tester) async {
    const child = SizedBox();
    await tester.pumpWidget(const EinkPolicy(enabled: false, child: child));
    final original = Stream.fromIterable(List.generate(120, (i) => Duration(milliseconds: i)));
    final stream = EinkPolicy.progressOf(tester.element(find.byWidget(child)))?.positions ?? original;
    expect(stream, same(original));
    expect(await stream.length, 120);
    expect(DefaultSettings.einkProgressSeconds, 5);
  });
  for (final interval in [1, 5, 10, 30, 0]) {
    testWidgets('display $interval seconds bounds updates, seeks, changes state and cancels', (tester) async {
      final media = BehaviorSubject<MediaItem?>.seeded(const MediaItem(id: 'a', title: 'A'));
      PlaybackState state(bool playing, {int buffer = 0}) => PlaybackState(
        playing: playing,
        processingState: AudioProcessingState.ready,
        bufferedPosition: Duration(seconds: buffer),
      );
      final playback = BehaviorSubject.seeded(state(true));
      final jumps = StreamController<Duration>.broadcast();
      final events = <ProgressState>[];
      final sub = presentationTicks(
        seconds: interval,
        media: media,
        playback: playback,
        jumps: jumps.stream,
      ).listen(events.add);
      await tester.pump(Duration.zero);
      for (int i = 1; i <= 60; i++) {
        playback.add(state(true, buffer: i));
        await tester.pump(const Duration(seconds: 1));
      }
      expect(events.length, 1 + (interval == 0 ? 0 : 60 ~/ interval));
      jumps.add(const Duration(milliseconds: 2345));
      await tester.pump(Duration.zero);
      expect(events.last.position, const Duration(milliseconds: 2345));
      playback.add(state(false));
      await tester.pump(Duration.zero);
      expect(events.last.playbackState.playing, isFalse);
      final paused = events.length;
      await tester.pump(const Duration(minutes: 1));
      expect(events.length, paused);
      media.add(const MediaItem(id: 'b', title: 'B'));
      await tester.pump(Duration.zero);
      expect(events.last.mediaItem!.id, 'b');
      playback.add(state(true));
      await tester.pump(Duration.zero);
      expect(events.last.playbackState.playing, isTrue);
      await tester.runAsync(sub.cancel);
      expect(jumps.hasListener, isFalse);
      expect(playback.hasListener, isFalse);
      expect(media.hasListener, isFalse);
      unawaited(jumps.close());
      unawaited(playback.close());
      unawaited(media.close());
    });
  }

  testWidgets('latest download progress wins while terminal changes bypass pending updates', (tester) async {
    final counts = StreamController<Map<DownloadItemState, int>>();
    final output = <Map<DownloadItemState, int>>[];
    final sub = coalesceDownloads(counts.stream, immediateCountChange).listen(output.add);
    void send(int n, {int complete = 0, int failed = 0}) => counts.add({
      DownloadItemState.downloading: n,
      DownloadItemState.complete: complete,
      DownloadItemState.failed: failed,
    });
    for (int i = 1; i <= 30; i++) {
      send(i);
    }
    await tester.pump(Duration.zero);
    expect(output.length, 1);
    await tester.pump(const Duration(seconds: 1));
    expect(output.last[DownloadItemState.downloading], 30);
    send(31);
    send(30, complete: 1);
    send(29, complete: 1, failed: 1);
    await tester.pump(Duration.zero);
    expect(output.length, 4);
    await tester.pump(const Duration(seconds: 3));
    expect(output.length, 4);
    send(30, complete: 1, failed: 1);
    await tester.pump(Duration.zero);
    await tester.runAsync(sub.cancel);
    expect(counts.hasListener, isFalse);
    unawaited(counts.close());
  });
}
