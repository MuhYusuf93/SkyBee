import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../app/app_services.dart';
import '../../../core/domain/app_error.dart';
import '../../../l10n/localization.dart';
import '../../members/domain/member_models.dart';
import '../domain/cashier_models.dart';

/// The same protected member lookup used at checkout, bound to this draft.
Future<CustomerChoice?> pickCashierMember(
  BuildContext context,
  CartSnapshot cart,
) => showDialog<CustomerChoice>(
  context: context,
  builder: (_) => _MemberPicker(cart),
);

class _MemberPicker extends StatefulWidget {
  const _MemberPicker(this.cart);
  final CartSnapshot cart;
  @override
  State<_MemberPicker> createState() => _MemberPickerState();
}

class _MemberPickerState extends State<_MemberPicker> {
  final search = TextEditingController();
  List<MemberProfile> matches = [];
  MemberCursor? cursor;
  Timer? timer;
  int revision = 0;
  String? error;
  bool loading = false;

  @override
  void initState() {
    super.initState();
    load(revision);
  }

  Future<void> load(int attempt, {bool next = false}) async {
    final service = context.read<AppServices>().members;
    setState(() {
      loading = true;
      error = null;
    });
    try {
      final page = await service.forCheckout(
        widget.cart.id,
        query: search.text,
        after: next ? cursor : null,
      );
      if (mounted && attempt == revision) {
        setState(() {
          matches = [if (next) ...matches, ...page.items];
          cursor = page.nextCursor;
          loading = false;
        });
      }
    } catch (e) {
      if (mounted && attempt == revision) {
        setState(() {
          error = safeError(e);
          loading = false;
        });
      }
    }
  }

  @override
  void dispose() {
    timer?.cancel();
    search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(tr(context, 'm510MemberChoose')),
    content: SizedBox(
      width: 420,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: search,
            decoration: InputDecoration(
              labelText: tr(context, 'm53MemberSearch'),
            ),
            onChanged: (_) {
              timer?.cancel();
              final attempt = ++revision;
              setState(() {
                matches = [];
                cursor = null;
              });
              timer = Timer(
                const Duration(milliseconds: 275),
                () => load(attempt),
              );
            },
          ),
          if (loading) const LinearProgressIndicator(),
          if (error case final problem?) Text(message(context, problem)),
          Flexible(
            child: ListView(
              shrinkWrap: true,
              children: [
                for (final user in matches)
                  ListTile(
                    title: Text(user.name),
                    subtitle: user.phone == null ? null : Text(user.phone!),
                    onTap: () =>
                        Navigator.pop(context, CustomerChoice(id: user.id)),
                  ),
                if (cursor != null)
                  TextButton(
                    onPressed: loading
                        ? null
                        : () => load(revision, next: true),
                    child: Text(tr(context, 'loadMore')),
                  ),
              ],
            ),
          ),
        ],
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: Text(tr(context, 'cancel')),
      ),
      if (widget.cart.input.customer.id != null)
        TextButton(
          onPressed: () => Navigator.pop(context, const CustomerChoice()),
          child: Text(tr(context, 'm510General')),
        ),
    ],
  );
}
