enum AdRewardPlacement { doubleCoins }

/// Rewarded ads. No SDK is integrated yet.
abstract interface class AdRewardService {
  bool isAvailable(AdRewardPlacement placement);

  /// Completes with true only if the user earned the reward.
  Future<bool> show(AdRewardPlacement placement);
}

/// Stub: never has an ad, never grants a reward.
// TODO(ads): replace with a real SDK-backed implementation.
class NoAdRewardService implements AdRewardService {
  const NoAdRewardService();

  @override
  bool isAvailable(AdRewardPlacement placement) => false;

  @override
  Future<bool> show(AdRewardPlacement placement) async => false;
}
