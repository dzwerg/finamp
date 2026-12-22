import 'dart:async';

import 'package:audio_service/audio_service.dart';
import 'package:finamp/services/finamp_settings_helper.dart';
import 'package:finamp/services/music_player_background_task.dart';
import 'package:finamp/services/progress_state_stream.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:get_it/get_it.dart';
import 'package:rxdart/rxdart.dart';

/// The UI owns this clock. AudioService and synchronized lyrics keep their
/// original streams. Zero means no periodic updates, even while playing.
const progressIntervals = [1, 5, 10, 30, 0];

final displayProgressProvider = Provider.autoDispose((ref) {
  final seconds = ref.watch(finampSettingsProvider.einkProgressSeconds);
  return DisplayProgress(progressIntervals.contains(seconds) ? seconds : 5);
});

class DisplayProgress {
  DisplayProgress(this.seconds);
  final int seconds;

  late final Stream<ProgressState> states = Stream.multi((sink) {
    final handler = GetIt.instance<MusicPlayerBackgroundTask>();
    final sub = presentationTicks(
      seconds: seconds,
      media: handler.mediaItem,
      playback: handler.playbackState,
      jumps: handler.positionJumps,
    ).listen(sink.add, onError: sink.addError, onDone: sink.close);
    sink.onCancel = sub.cancel;
  });
  late final positions = states.map((state) => state.position);
}

Stream<ProgressState> presentationTicks({
  required int seconds,
  required ValueStream<MediaItem?> media,
  required ValueStream<PlaybackState> playback,
  required Stream<Duration> jumps,
}) {
  ProgressState snapshot([Duration? position]) {
    final state = playback.value;
    return ProgressState(media.valueOrNull, state, position ?? state.position);
  }

  // Buffer growth and periodic player metadata do not restart the clock.
  final changes = Rx.combineLatest2(
    media.map((item) => (item?.id, item?.duration, item?.title)).distinct(),
    playback.map((state) => (state.playing, state.processingState, state.queueIndex, state.speed)).distinct(),
    (_, _) => snapshot(),
  );
  return Stream.multi((sink) {
    Timer? timer;
    final stateSub = changes.listen((current) {
      timer?.cancel();
      sink.add(current);
      if (seconds > 0 &&
          current.playbackState.playing &&
          current.playbackState.processingState == AudioProcessingState.ready) {
        timer = Timer.periodic(Duration(seconds: seconds), (_) => sink.add(snapshot()));
      }
    }, onError: sink.addError);
    // Keep this subscription alive across state changes so a simultaneous
    // seek cannot land in a gap while the periodic clock is restarted.
    final jumpSub = jumps.listen((position) => sink.add(snapshot(position)), onError: sink.addError);
    sink.onCancel = () async {
      timer?.cancel();
      await Future.wait([stateSub.cancel(), jumpSub.cancel()]);
    };
  });
}
