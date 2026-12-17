import '../game_tuning.dart';
import '../game_sprites.dart';
import 'track_entity.dart';

/// Arch over the finish line. Only for show: the race ends by distance.
class FinishGateComponent extends TrackEntity {
  FinishGateComponent({required super.trackDistance})
    : super(
        art: Art.finishGate,
        width: GameTuning.designPerLateral * GameTuning.slopeHalfWidth * 2.1,
        lateral: 0,
        hasShadow: false,
      );
}
