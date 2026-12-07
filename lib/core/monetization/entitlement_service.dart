/// Monetization-ready entitlement abstraction.
/// Keeps the app 100% free today while allowing future IAP/Pro upgrades
/// by swapping the implementation in GetIt without touching UI/BLoCs.
enum EntitlementTier { free, pro }

abstract interface class EntitlementService {
  EntitlementTier get currentTier;
  bool get canUseCloudSync;
  bool get hasAds;
  int get maxDailyAiRequests;
}

class FreeEntitlementService implements EntitlementService {
  const FreeEntitlementService();

  @override
  EntitlementTier get currentTier => EntitlementTier.free;

  @override
  bool get canUseCloudSync => true;

  @override
  bool get hasAds => false;

  @override
  int get maxDailyAiRequests => 50;
}
