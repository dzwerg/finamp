import 'dart:async';

import 'package:finamp/models/finamp_models.dart';

/// Emit the most recent pending update once per second. A terminal event
/// supersedes pending progress, so a stale count can never follow an error.
Stream<T> coalesceDownloads<T extends Object>(Stream<T> source, bool Function(T previous, T next) immediate) =>
    Stream.multi((sink) {
      Timer? timer;
      T? previous;
      T? pending;
      void flush() {
        timer?.cancel();
        timer = null;
        final latest = pending;
        pending = null;
        if (latest != null) sink.add(latest);
      }

      final subscription = source.listen(
        (next) {
          final last = previous;
          previous = next;
          pending = next;
          if (last == null || immediate(last, next)) {
            flush();
          } else {
            timer ??= Timer(const Duration(seconds: 1), flush);
          }
        },
        onError: (Object error, StackTrace stack) {
          flush();
          sink.addError(error, stack);
        },
        onDone: () {
          flush();
          sink.close();
        },
      );
      sink.onCancel = () {
        timer?.cancel();
        return subscription.cancel();
      };
    });

bool immediateCountChange(Map<DownloadItemState, int> previous, Map<DownloadItemState, int> next) =>
    DownloadItemState.values.any((state) => state.isFinal && previous[state] != next[state]) ||
    (next[DownloadItemState.downloading] ?? 0) + (next[DownloadItemState.enqueued] ?? 0) == 0;
