import 'quick_cash_settings_screen.dart';
import '../../cash_drawer/domain/cash_pieces.dart';
import '../../cash_drawer/presentation/cash_pieces_screen.dart';
import '../../cash_drawer/presentation/cash_drawer_screen.dart';
import 'package:flutter/material.dart';
import '../../../core/domain/value_types.dart';
import '../../../core/money/money_field.dart';
import '../../../l10n/localization.dart';
import 'checkout_provider.dart';
import '../domain/cashier_models.dart';

/// No EditableText/IME on the tender panel. Customer fields keep normal keyboards.
class CashPad extends StatelessWidget {
  const CashPad({
    super.key,
    required this.form,
    this.amountField,
    this.externalTarget = false,
    this.onExternalKey,
    this.showCashEntry = true,
    this.showExternalKeys = false,
  });
  final CheckoutProvider form;
  final Widget? amountField;
  final bool externalTarget, showCashEntry, showExternalKeys;
  final ValueChanged<String>? onExternalKey;

  void _key(String value) {
    if (externalTarget && onExternalKey != null) {
      onExternalKey!(value);
    } else {
      form.key(value);
    }
  }

  @override
  Widget build(BuildContext context) {
    final currency = form.cart.snapshot!.currency;
    if (!form.drawerReady) {
      return Column(
        children: [
          const LinearProgressIndicator(),
          TextButton(
            onPressed: form.loadDrawerContext,
            child: Text(tr(context, 'm53SearchRefresh')),
          ),
        ],
      );
    }
    Future<void> openDrawer() async {
      await Navigator.of(
        context,
      ).push<void>(MaterialPageRoute(builder: (_) => const CashDrawerScreen()));
      if (context.mounted) await form.loadDrawerContext();
    }

    final settlement = form.settlement;
    final display = form.digits.display(
      Localizations.localeOf(context).languageCode == 'id' ? 'id_ID' : 'en_US',
      operational: true,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (form.error == 'm53CashSessionChanged' ||
            form.error == 'm53CashSessionRequired' ||
            (!form.cashRecordingActive &&
                form.error == 'm53CashCompositionRequired'))
          OutlinedButton(
            key: const ValueKey('reload-cash-session'),
            onPressed: form.submitting ? null : form.loadDrawerContext,
            child: Text(tr(context, 'm53SearchRefresh')),
          ),
        if (form.cashRecordingActive) ...[
          Text(
            tr(
              context,
              form.drawerContext!.policy.mandatory
                  ? 'm53CashAudit'
                  : 'm53CashNotes',
            ),
          ),
          Text(
            '${tr(context, 'm53CashCurrentSession')}: ${form.drawerContext!.day}',
          ),
          if (form.needsSessionReview) ...[
            Text(tr(context, 'm53CashSessionRequired')),
            if (form.drawerContext!.session case final session?
                when !session.closed &&
                    session.timeZone == form.drawerContext!.timeZone)
              OutlinedButton(
                onPressed: form.submitting ? null : form.reviewSession,
                child: Text(tr(context, 'm53CashReviewSession')),
              )
            else
              OutlinedButton(
                key: const ValueKey('checkout-open-cash-session'),
                onPressed: form.submitting ? null : openDrawer,
                child: Text(tr(context, 'm53CashOpenSession')),
              ),
          ],
          if (form.tender != null && !form.completeReceivedPieces)
            Text(tr(context, 'm53CashMissingDetails')),
        ],
        if ((showCashEntry || showExternalKeys) && !form.cashRecordingActive)
          SegmentedButton<bool>(
            segments: [
              ButtonSegment(
                value: true,
                label: Text(tr(context, 'm51QuickCash')),
              ),
              ButtonSegment(
                value: false,
                label: Text(tr(context, 'm51Numpad')),
              ),
            ],
            selected: {form.quickMode},
            onSelectionChanged: form.submitting
                ? null
                : (v) => form.useQuick(v.single),
          ),
        if (showCashEntry) const SizedBox(height: 12),
        if (showCashEntry)
          amountField ??
              Semantics(
                liveRegion: true,
                label: '${tr(context, 'm51Tender')}: $display',
                child: Text(
                  '${tr(context, 'm51Tender')}: $display',
                  key: const ValueKey('cash-tender'),
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
              ),
        if (showCashEntry && !form.cashRecordingActive)
          FilledButton.tonal(
            onPressed: form.submitting ? null : form.exact,
            child: Text(tr(context, 'm51ExactCash')),
          ),
        if (showCashEntry || (showExternalKeys && !form.quickMode))
          TextButton(
            key: const ValueKey('cash-clear'),
            onPressed: form.submitting ? null : () => _key('clear'),
            child: Text(tr(context, 'm51ClearTender')),
          ),
        if (showCashEntry && (form.quickMode || form.cashRecordingActive)) ...[
          LayoutBuilder(
            builder: (context, constraints) => Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final minor in form.cashAmounts)
                  ConstrainedBox(
                    constraints: BoxConstraints(maxWidth: constraints.maxWidth),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          key: ValueKey('cash-minus-$minor'),
                          tooltip:
                              '${tr(context, 'm53RemoveDenomination')} ${operationalMoneyLabel(context, minor, currency: currency)}',
                          onPressed:
                              form.submitting ||
                                  (form.digits.counts[minor] ?? 0) == 0
                              ? null
                              : () => form.removeDenomination(minor),
                          icon: const Icon(Icons.remove_circle_outline),
                        ),
                        Flexible(
                          child: OutlinedButton(
                            key: ValueKey('cash-denomination-$minor'),
                            onPressed: form.submitting
                                ? null
                                : () => form.addDenomination(
                                    Money(minor, currency.code, currency.scale),
                                  ),
                            child: Text(
                              '${operationalMoneyLabel(context, minor, currency: currency)} \u00d7${form.digits.counts[minor] ?? 0}',
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          if (!form.cashRecordingActive)
            TextButton.icon(
              key: const ValueKey('cash-quick-settings'),
              icon: const Icon(Icons.tune),
              onPressed: form.submitting
                  ? null
                  : () async {
                      await Navigator.of(context).push<void>(
                        MaterialPageRoute(
                          builder: (_) =>
                              QuickCashSettingsScreen(currency: currency),
                        ),
                      );
                      await form.loadAmounts();
                    },
              label: Text(tr(context, 'm53EditQuickAmounts')),
            ),
        ] else if (showCashEntry || (showExternalKeys && !form.quickMode)) ...[
          for (final row in [
            ['1', '2', '3'],
            ['4', '5', '6'],
            ['7', '8', '9'],
            [if (currency.scale > 0) '.' else '00', '0', '000'],
          ])
            Row(
              children: [
                for (final key in row)
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.all(3),
                      child: OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(48, 56),
                        ),
                        onPressed: form.submitting ? null : () => _key(key),
                        child: Text(
                          key == 'back'
                              ? tr(context, 'm51Backspace')
                              : key == '.'
                              ? (Localizations.localeOf(context).languageCode ==
                                        'id'
                                    ? ','
                                    : '.')
                              : key,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          Row(
            children: [
              Expanded(
                child: TextButton(
                  key: const ValueKey('cash-backspace'),
                  onPressed: form.submitting ? null : () => _key('back'),
                  child: Text(tr(context, 'm51Backspace')),
                ),
              ),
            ],
          ),
        ],
        if (showCashEntry && form.cashRecordingActive)
          OutlinedButton(
            key: const ValueKey('cash-edit-received'),
            onPressed: form.submitting
                ? null
                : () async {
                    final result = await Navigator.of(context).push<CashPieces>(
                      MaterialPageRoute(
                        builder: (_) => CashPiecesScreen(
                          currency: currency,
                          titleKey: 'm53CashIncoming',
                          initial: form.supportedReceivedPieces,
                        ),
                      ),
                    );
                    if (context.mounted && result != null) {
                      await form.setReceivedPieces(result);
                    }
                  },
            child: Text(tr(context, 'm53CashEditReceived')),
          ),
        if (showCashEntry && form.digits.unclassifiedMinor > 0)
          Text(
            '${tr(context, 'm53UnclassifiedTender')}: ${operationalMoneyLabel(context, form.digits.unclassifiedMinor, currency: currency)}',
          ),
        if (showCashEntry && form.digits.counts.isNotEmpty && !form.quickMode)
          Text(tr(context, 'm53TenderCompositionRetained')),
        if (settlement != null) ...[
          Text(
            '${tr(context, 'm51Applied')}: ${operationalMoneyLabel(context, settlement.applied.amountMinor)}',
          ),
          Text(
            '${tr(context, 'm51Change')}: ${operationalMoneyLabel(context, settlement.change.amountMinor)}',
            style: Theme.of(context).textTheme.headlineMedium,
          ),
          Text(
            '${tr(context, form.externalShortfall && !form.allowExternalDebt ? 'm56CashShortfall' : 'm3RemainingDebt')}: ${operationalMoneyLabel(context, settlement.debt.amountMinor)}',
          ),
          if (showCashEntry && settlement.change.amountMinor > 0)
            ExpansionTile(
              key: ValueKey(
                'cash-change-${form.cashRecordingActive}-${settlement.change.amountMinor}',
              ),
              initiallyExpanded: form.cashRecordingActive,
              title: Text(tr(context, 'm53CashChangeCounts')),
              children: [
                if (form.changePieces != null)
                  Text(
                    operationalMoneyLabel(
                      context,
                      form.changePieces!.total.amountMinor,
                      currency: currency,
                    ),
                  ),
                OutlinedButton(
                  key: const ValueKey('cash-edit-change'),
                  onPressed: form.submitting
                      ? null
                      : () async {
                          final result = await Navigator.of(context)
                              .push<CashPieces>(
                                MaterialPageRoute(
                                  builder: (_) => CashPiecesScreen(
                                    currency: currency,
                                    titleKey: 'm53CashChangeCounts',
                                    initial: form.changePieces,
                                    expected: settlement.change,
                                    quickButtons: true,
                                  ),
                                ),
                              );
                          if (context.mounted && result != null) {
                            await form.setChangePieces(result);
                          }
                        },
                  child: Text(tr(context, 'm53CashChangeCounts')),
                ),
              ],
            ),
        ],
        TextButton.icon(
          key: const ValueKey('cash-drawer'),
          onPressed: form.submitting ? null : openDrawer,
          icon: const Icon(Icons.point_of_sale),
          label: Text(tr(context, 'm53CashDrawer')),
        ),
        if (showCashEntry && form.nonCashMethod == null)
          TextButton(
            onPressed: form.submitting
                ? null
                : () => form.selectMode(PaymentMode.debt),
            child: Text(tr(context, 'm3AllDebt')),
          ),
      ],
    );
  }
}
