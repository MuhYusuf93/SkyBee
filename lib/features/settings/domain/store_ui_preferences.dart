/// Display choices owned by the store. These flags grant no capabilities.
final class StoreUiPreferences {
  const StoreUiPreferences({
    this.favorites = true,
    this.debts = false,
    this.returns = false,
    this.detailedProductForm = false,
    this.requirePurchaseCost = false,
    this.requireInitialStock = false,
  });

  final bool favorites, debts, returns, detailedProductForm;
  final bool requirePurchaseCost, requireInitialStock;

  factory StoreUiPreferences.fromFlags(int flags) => StoreUiPreferences(
    favorites: flags & 1 != 0,
    debts: flags & 2 != 0,
    returns: flags & 4 != 0,
    detailedProductForm: flags & 8 != 0,
    requirePurchaseCost: flags & 16 != 0,
    requireInitialStock: flags & 32 != 0,
  );

  int get flags =>
      (favorites ? 1 : 0) |
      (debts ? 2 : 0) |
      (returns ? 4 : 0) |
      (detailedProductForm ? 8 : 0) |
      (requirePurchaseCost ? 16 : 0) |
      (requireInitialStock ? 32 : 0);
}
