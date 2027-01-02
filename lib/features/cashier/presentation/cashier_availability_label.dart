import 'package:flutter/widgets.dart';

import '../../../l10n/localization.dart';
import '../domain/cashier_models.dart';

/// Shows independent facts so overlapping causes do not hide saleable stock.
String cashierAvailabilityLabel(
  BuildContext context,
  CashierProduct product, {
  required int requested,
  bool showExpiry = true,
}) => [
  if (product.archived)
    tr(context, 'productIsArchivedRestoreItFirst')
  else ...[
    if (!product.stockTracked && !product.referenceExpired)
      tr(context, 'm52Untracked')
    else if (product.stockTracked)
      '${tr(context, 'm3Available')}: ${product.saleable}',
    if (product.physicalStock == 0) tr(context, 'cashierStockEmpty'),
    if (product.referenceExpired ||
        (product.expiredStock > 0 &&
            (showExpiry || !product.canSell(requested))))
      tr(context, 'cashierStockExpired'),
    if (product.reservedStock > 0) tr(context, 'cashierStockReserved'),
    if (!product.canSell(requested) &&
        (product.saleable > 0 ||
            (product.physicalStock != 0 &&
                !product.referenceExpired &&
                product.expiredStock == 0 &&
                product.reservedStock == 0)))
      tr(context, 'insufficientSaleableStock'),
  ],
].join(' · ');
