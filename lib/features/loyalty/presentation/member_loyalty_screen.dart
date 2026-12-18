import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';

import '../../../app/app_services.dart';
import '../../../core/domain/app_error.dart';
import '../../../core/domain/value_types.dart';
import '../../../core/money/money_field.dart';
import '../../../l10n/localization.dart';
import '../../management/presentation/fresh_authentication.dart';
import '../../management/presentation/managed_text_field.dart';
import '../../management/presentation/management_gate.dart';
import '../../management/presentation/protected_dialog.dart';
import '../application/loyalty_admin.dart';
import '../domain/loyalty_models.dart';

class MemberLoyaltyScreen extends StatefulWidget {
  const MemberLoyaltyScreen({super.key, required this.member});
  final EntityId member;

  @override
  State<MemberLoyaltyScreen> createState() => _MemberLoyaltyScreenState();
}

class _MemberLoyaltyScreenState extends State<MemberLoyaltyScreen> {
  LoyaltyProfile? profile;
  final entries = <Map<String, Object?>>[];
  LoyaltyCursor? cursor;
  bool tiers = false, busy = true;
  String? error;

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load({bool more = false}) async {
    final service = context.read<AppServices>().loyalty;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final current = more ? profile : await service.profile(widget.member);
      final page = await service.history(
        widget.member,
        tiers: tiers,
        after: more ? cursor : null,
      );
      if (!mounted) return;
      setState(() {
        profile = current;
        if (!more) entries.clear();
        entries.addAll(page.items);
        cursor = page.nextCursor;
        busy = false;
      });
    } catch (e) {
      if (mounted) {
        setState(() {
          error = safeError(e);
          busy = false;
        });
      }
    }
  }

  Future<void> changeCategory(
    LoyaltyCategoryMode before,
    LoyaltyCategoryMode next,
  ) async {
    if (before == next) return;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await context.read<AppServices>().loyalty.pricingMode(
        widget.member,
        before,
        next,
      );
      if (mounted) await load();
    } catch (e) {
      if (mounted) {
        setState(() {
          error = safeError(e);
          busy = false;
        });
      }
    }
  }

  Future<void> adjust(int balance) async {
    final service = context.read<AppServices>().loyalty;
    final result = await showDialog<({int points, String reason})>(
      context: context,
      builder: (_) => _AdjustmentInput(balance),
    );
    if (!mounted || result == null) return;
    if (!await freshAuthentication(
          context,
          LoyaltyAdmin.adjustmentPurpose,
          waitForExit: true,
        ) ||
        !mounted) {
      return;
    }
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await service.adjust(
        widget.member,
        const Uuid().v4(),
        balance,
        result.points,
        result.reason,
      );
      if (mounted) await load();
    } catch (e) {
      if (mounted) {
        setState(() {
          error = safeError(e);
          busy = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final stats = profile;
    final member = stats?.member;
    final status = member?.tier;
    final levels = stats?.program.tiers.levels ?? const <LoyaltyTier>[];
    final next = status == null
        ? null
        : levels
              .skip(status.tier == null ? 0 : levels.indexOf(status.tier!) + 1)
              .firstOrNull;
    final clock = context.read<AppServices>().management.clock;

    String modeLabel(LoyaltyCategoryMode mode) => tr(context, switch (mode) {
      LoyaltyCategoryMode.manual => 'm512Manual',
      LoyaltyCategoryMode.automatic => 'm512AutomaticCategory',
      LoyaltyCategoryMode.none => 'm512NoCategory',
    });

    String tierName(Object? id) {
      for (final tier in levels) {
        if (tier.id == id) return tier.name;
      }
      return id == null ? tr(context, 'm512NoTier') : tr(context, 'm512Tiers');
    }

    return ManagementGate(
      child: Scaffold(
        appBar: AppBar(
          title: Text(tr(context, 'm512Title')),
          actions: [
            IconButton(
              icon: const Icon(Icons.refresh),
              tooltip: tr(context, 'm512Refresh'),
              onPressed: busy ? null : load,
            ),
          ],
        ),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (busy) const LinearProgressIndicator(),
            if (error case final problem?) Text(message(context, problem)),
            if (stats != null) ...[
              if (member != null) ...[
                Text(
                  '${tr(context, member.balance >= 0 ? 'm512Available' : 'm512Deficit')} · ${member.balance.abs()}',
                ),
                Text('${tr(context, 'm512Pending')} · ${stats.pending}'),
                if (stats.program.points.enabled)
                  Text(
                    '${tr(context, 'm512PointsPerUnit')} · ${operationalMoneyLabel(context, stats.program.points.value, currency: stats.currency)}',
                  ),
                if (status != null) ...[
                  const SizedBox(height: 12),
                  Text(
                    status.tier?.name ?? tr(context, 'm512NoTier'),
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  if (status.graceUntil case final end?)
                    Text(
                      '${tr(context, 'm512Grace')} · ${clock.displayTime(end, stats.zone)}',
                    ),
                  if (next != null)
                    Text('${tr(context, 'm512NextTier')} · ${next.name}'),
                  Text(
                    '${tr(context, 'm512Spend')} · ${status.activity.spent}${next == null ? '' : ' / ${next.spent}'}',
                  ),
                  Text(
                    '${tr(context, 'm512Sales')} · ${status.activity.sales}${next == null ? '' : ' / ${next.sales}'}',
                  ),
                  Text(
                    '${tr(context, 'm512VisitDays')} · ${status.activity.days}${next == null ? '' : ' / ${next.days}'}',
                  ),
                ],
                DropdownButtonFormField<LoyaltyCategoryMode>(
                  key: ValueKey(member.mode),
                  initialValue: member.mode,
                  isExpanded: true,
                  decoration: InputDecoration(
                    labelText: tr(context, 'm512Category'),
                  ),
                  items: [
                    for (final mode in LoyaltyCategoryMode.values)
                      DropdownMenuItem(
                        value: mode,
                        child: Text(modeLabel(mode)),
                      ),
                  ],
                  onChanged: busy
                      ? null
                      : (value) {
                          if (value != null) changeCategory(member.mode, value);
                        },
                ),
                TextButton(
                  onPressed: busy ? null : () => adjust(member.balance),
                  child: Text(tr(context, 'm512Adjustment')),
                ),
              ],
              SegmentedButton<bool>(
                selected: {tiers},
                segments: [
                  ButtonSegment(
                    value: false,
                    label: Text(tr(context, 'm512PointHistory')),
                  ),
                  ButtonSegment(
                    value: true,
                    label: Text(tr(context, 'm512TierHistory')),
                  ),
                ],
                onSelectionChanged: busy
                    ? null
                    : (value) {
                        setState(() {
                          tiers = value.single;
                          entries.clear();
                        });
                        load();
                      },
              ),
              if (!busy && entries.isEmpty) Text(tr(context, 'm512NoEvents')),
              for (final event in entries)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    tiers
                        ? '${event['from_name'] ?? tierName(event['from_tier'])} → ${event['to_name'] ?? tierName(event['to_tier'])}'
                        : '${tr(context, switch (event['kind']) {
                            'earn' => 'm512EarnEvent',
                            'redeem' => 'm512RedeemEvent',
                            'reverse' => 'm512ReverseEvent',
                            'restore' => 'm512RestoreEvent',
                            'expiry' => 'm512ExpiryEvent',
                            'offset' => 'm512OffsetEvent',
                            _ => 'm512AdjustEvent',
                          })} · ${event['points']}',
                  ),
                  subtitle: Text(
                    [
                      clock.displayTime(event['created_at'] as int, stats.zone),
                      if (!tiers && event['reason'] != null) event['reason'],
                    ].join(' · '),
                  ),
                ),
              if (cursor != null)
                TextButton(
                  onPressed: busy ? null : () => load(more: true),
                  child: Text(tr(context, 'm512NextPage')),
                ),
            ],
          ],
        ),
      ),
    );
  }
}

class _AdjustmentInput extends StatefulWidget {
  const _AdjustmentInput(this.balance);
  final int balance;

  @override
  State<_AdjustmentInput> createState() => _AdjustmentInputState();
}

class _AdjustmentInputState extends State<_AdjustmentInput> {
  final points = TextEditingController(), reason = TextEditingController();
  bool error = false;

  @override
  void dispose() {
    points.dispose();
    reason.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final amount = int.tryParse(points.text.trim());
    return ProtectedDialog(
      child: AlertDialog(
        title: Text(tr(context, 'm512Adjustment')),
        scrollable: true,
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ManagedTextField(
              controller: points,
              keyboardType: const TextInputType.numberWithOptions(signed: true),
              decoration: InputDecoration(labelText: tr(context, 'm512Delta')),
              onChanged: (_) => setState(() => error = false),
            ),
            ManagedTextField(
              controller: reason,
              maxLength: 320,
              decoration: InputDecoration(labelText: tr(context, 'm512Reason')),
            ),
            if (amount != null && amount.abs() <= maxLoyaltyPoints)
              Text(
                '${tr(context, 'm512BalanceAfter')} · ${widget.balance + amount}',
              ),
            if (error) Text(tr(context, 'm512Invalid')),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(tr(context, 'cancel')),
          ),
          FilledButton(
            onPressed: () {
              if (amount == null ||
                  amount == 0 ||
                  amount.abs() > maxLoyaltyPoints ||
                  (amount < 0 && widget.balance + amount < 0) ||
                  reason.text.trim().isEmpty) {
                setState(() => error = true);
              } else {
                Navigator.pop(context, (
                  points: amount,
                  reason: reason.text.trim(),
                ));
              }
            },
            child: Text(tr(context, 'save')),
          ),
        ],
      ),
    );
  }
}
