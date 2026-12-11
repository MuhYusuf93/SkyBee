/// Display choices owned by the store. These flags grant no capabilities.
final class StoreUiPreferences {
  const StoreUiPreferences({
    this.favorites = true,
    this.debts = false,
    this.returns = false,
    this.detailedProductForm = false,
    this.requirePurchaseCost = false,
    this.requireInitialStock = false,
    this.qris = true,
    this.credit = true,
    this.member = true,
    this.cashRecording = true,
    this.mandatoryMember = false,
  });

  final bool favorites, debts, returns, detailedProductForm;
  final bool requirePurchaseCost, requireInitialStock;
  final bool qris, credit, member, cashRecording, mandatoryMember;
  static const cashRecordingBit = 8;

  StoreUiPreferences copyWith({
    bool? favorites,
    bool? debts,
    bool? returns,
    bool? detailedProductForm,
    bool? requirePurchaseCost,
    bool? requireInitialStock,
    bool? qris,
    bool? credit,
    bool? member,
    bool? cashRecording,
    bool? mandatoryMember,
  }) => StoreUiPreferences(
    favorites: favorites ?? this.favorites,
    debts: debts ?? this.debts,
    returns: returns ?? this.returns,
    detailedProductForm: detailedProductForm ?? this.detailedProductForm,
    requirePurchaseCost: requirePurchaseCost ?? this.requirePurchaseCost,
    requireInitialStock: requireInitialStock ?? this.requireInitialStock,
    qris: qris ?? this.qris,
    credit: credit ?? this.credit,
    member:
        (mandatoryMember ?? this.mandatoryMember) || (member ?? this.member),
    cashRecording: cashRecording ?? this.cashRecording,
    mandatoryMember: mandatoryMember ?? this.mandatoryMember,
  );

  factory StoreUiPreferences.fromFlags(int flags, {int checkout = 15}) =>
      StoreUiPreferences(
        favorites: flags & 1 != 0,
        debts: flags & 2 != 0,
        returns: flags & 4 != 0,
        detailedProductForm: flags & 8 != 0,
        requirePurchaseCost: flags & 16 != 0,
        requireInitialStock: flags & 32 != 0,
        qris: checkout & 1 != 0,
        credit: checkout & 2 != 0,
        member: checkout & (4 | 16) != 0,
        cashRecording: checkout & cashRecordingBit != 0,
        mandatoryMember: checkout & 16 != 0,
      );

  int get checkoutFlags =>
      (qris ? 1 : 0) |
      (credit ? 2 : 0) |
      (member || mandatoryMember ? 4 : 0) |
      (cashRecording ? cashRecordingBit : 0) |
      (mandatoryMember ? 16 : 0);

  int get flags =>
      (favorites ? 1 : 0) |
      (debts ? 2 : 0) |
      (returns ? 4 : 0) |
      (detailedProductForm ? 8 : 0) |
      (requirePurchaseCost ? 16 : 0) |
      (requireInitialStock ? 32 : 0);
}
