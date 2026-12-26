part of 'stock_cause_review_screen.dart';

class _StockCauseEvidenceScreen extends StatefulWidget {
  const _StockCauseEvidenceScreen(this.operation, this.revision, this.delta);
  final EntityId operation;
  final int revision, delta;

  @override
  State<_StockCauseEvidenceScreen> createState() =>
      _StockCauseEvidenceScreenState();
}

class _StockCauseEvidenceScreenState extends State<_StockCauseEvidenceScreen> {
  late final app = context.read<AppServices>();
  final reason = TextEditingController(), quantity = TextEditingController();
  late var portions = app.inventory.stockCausePortions(widget.operation);
  final origins = <Map<String, Object?>>[], history = <Map<String, Object?>>[];
  String? cause;
  Map<String, Object?>? origin;
  bool moreOrigins = true, moreHistory = true, busy = false;
  Object? error;

  @override
  void initState() {
    super.initState();
    load();
  }

  @override
  void dispose() {
    reason.dispose();
    quantity.dispose();
    super.dispose();
  }

  Future<void> load({bool previous = true, bool reviews = true}) async {
    setState(() => busy = true);
    try {
      if (previous) {
        final last = origins.lastOrNull;
        final page = await app.inventory.stockEvidenceOrigins(
          widget.operation,
          after: last == null
              ? null
              : (last['created_at'] as int, last['id'] as String),
        );
        if (mounted) {
          setState(() {
            origins.addAll(page);
            moreOrigins = page.length == 30;
          });
        }
      }
      if (reviews) {
        final page = await app.inventory.stockEvidenceHistory(
          widget.operation,
          after: history.lastOrNull?['sequence'] as int?,
        );
        if (mounted) {
          setState(() {
            history.addAll(page);
            moreHistory = page.length == 30;
          });
        }
      }
    } catch (e) {
      if (mounted) setState(() => error = e);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> save([Map<String, Object?>? reversal]) async {
    final originId = (reversal?['evidence_id'] ?? origin?['id']) as String?;
    final chosenCause = (reversal?['cause'] ?? cause) as String?;
    final count =
        reversal?['quantity'] as int? ?? int.tryParse(quantity.text.trim());
    final labels = AppLocalizations.of(context)!;
    if (originId == null ||
        chosenCause == null ||
        count == null ||
        count <= 0 ||
        reason.text.trim().isEmpty) {
      setState(() => error = labels.stockCauseReviewInvalid);
      return;
    }
    setState(() {
      busy = true;
      error = null;
    });
    try {
      if (!await freshAuthentication(
            context,
            financePurpose,
            waitForExit: true,
          ) ||
          !mounted) {
        return;
      }
      final kind = reversal != null
          ? StockEvidenceKind.values.byName(
              reversal['classification'] as String,
            )
          : widget.delta > 0
          ? StockEvidenceKind.verifiedFound
          : origin?['kind'] == 'initial'
          ? StockEvidenceKind.openingInput
          : StockEvidenceKind.priorCount;
      await app.inventory.recordStockEvidence(
        operation: widget.operation,
        request: const IdGenerator().next(),
        evidence: EntityId(originId),
        cause: chosenCause,
        kind: kind,
        quantity: count,
        expectedRevision: widget.revision,
        reason: reason.text,
        proof: app.management.claimFresh(financePurpose),
        reverses: reversal?['id'] as String?,
      );
      if (!mounted) return;
      reason.clear();
      quantity.clear();
      setState(() {
        origins.clear();
        history.clear();
        origin = null;
        cause = null;
        portions = app.inventory.stockCausePortions(widget.operation);
      });
      await load();
    } catch (e) {
      if (mounted) setState(() => error = e);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final labels = AppLocalizations.of(context)!;
    return ManagementGate(
      capability: ManagementCapability.owner,
      child: Scaffold(
        appBar: AppBar(title: Text(labels.stockEvidenceTitle)),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(
              widget.delta > 0
                  ? labels.stockEvidenceFound
                  : labels.stockEvidenceCorrection,
            ),
            DropdownButtonFormField<Map<String, Object?>>(
              isExpanded: true,
              initialValue: origin,
              decoration: InputDecoration(
                labelText: labels.stockEvidenceOrigin,
              ),
              items: [
                for (final item in origins)
                  if ((item['available'] as int) > 0)
                    DropdownMenuItem(
                      value: item,
                      child: Text(
                        '${DateTime.fromMillisecondsSinceEpoch(item['created_at'] as int, isUtc: true).toIso8601String().split('T').first} · '
                        '${item['kind'] == 'initial' ? labels.stockEvidenceOpening : labels.stockEvidenceEarlierQty} · ${item['available']}',
                      ),
                    ),
              ],
              onChanged: busy
                  ? null
                  : (value) => setState(() => origin = value),
            ),
            if (moreOrigins && !busy)
              TextButton(
                onPressed: () => load(reviews: false),
                child: Text(labels.businessReportMore),
              ),
            FutureBuilder(
              future: portions,
              builder: (context, value) => DropdownButtonFormField<String>(
                isExpanded: true,
                initialValue: cause,
                decoration: InputDecoration(
                  labelText: labels.stocktakeCauseTitle,
                ),
                items: [
                  for (final row in value.data ?? <Map<String, Object?>>[])
                    DropdownMenuItem(
                      value: row['cause'] as String,
                      child: Text(
                        "${tr(context, 'stocktakeCause_${row['cause']}')} · ${row['quantity']}",
                      ),
                    ),
                ],
                onChanged: busy || !value.hasData
                    ? null
                    : (value) => setState(() => cause = value),
              ),
            ),
            TextField(
              controller: quantity,
              enabled: !busy,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(labelText: tr(context, 'quantity')),
            ),
            TextField(
              controller: reason,
              enabled: !busy,
              maxLength: 300,
              decoration: InputDecoration(
                labelText: labels.stockCauseReviewReason,
              ),
            ),
            if (error != null)
              Text(
                error is String ? error as String : message(context, '$error'),
              ),
            if (busy) const LinearProgressIndicator(),
            FilledButton(
              onPressed: busy ? null : () => save(),
              child: Text(tr(context, 'save')),
            ),
            for (final row in history)
              ListTile(
                title: Text('${row['quantity']} · ${row['reason']}'),
                subtitle: Text('${row['evidence_id']}'),
                trailing: row['active'] == 1
                    ? TextButton(
                        onPressed: busy ? null : () => save(row),
                        child: Text(labels.financeTaxSettlementReverse),
                      )
                    : null,
              ),
            if (history.isNotEmpty && moreHistory && !busy)
              TextButton(
                onPressed: () => load(previous: false),
                child: Text(labels.businessReportMore),
              ),
          ],
        ),
      ),
    );
  }
}
