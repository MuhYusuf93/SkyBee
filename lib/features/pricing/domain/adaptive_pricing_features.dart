/// Upgrade leaves the new flags clear. New stores and explicit presets use
/// these defaults through the same transactional store-profile path.
enum AdaptivePricingFeature {
  wholesale,
  categories,
  specialPrices,
  productPromotions,
  transactionPromotions,
  packagePromotions,
  scheduling;

  int get bit => 1 << index;
  bool enabled(int flags) => flags & bit != 0;

  static const simple = 0;
  static const growing = 1 | 8 | 64;
  static const advanced = 127;
}
