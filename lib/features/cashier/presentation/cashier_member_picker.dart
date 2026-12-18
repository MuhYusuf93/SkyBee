import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../app/app_services.dart';
import '../../../core/domain/app_error.dart';
import '../../../l10n/localization.dart';
import '../../members/domain/member_models.dart';
import '../domain/cashier_models.dart';
import 'checkout_member_form.dart';
import '../../settings/domain/store_profile.dart';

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

  Future<void> prepare() async {
    final checkout = context.read<AppServices>().checkout;
    try {
      final identity = await checkout.memberIdentityMode();
      if (!mounted) return;
      final value = await Navigator.of(context).push<MemberInput>(
        MaterialPageRoute(
          builder: (_) => CheckoutMemberForm(
            validate: (input) => checkout.prepareMember(widget.cart.id, input),
            phoneOptional: identity == MemberIdentityMode.uniqueName,
          ),
        ),
      );
      if (mounted && value != null) {
        Navigator.pop(
          context,
          CustomerChoice(
            name: value.name,
            phone: value.phone,
            address: value.address,
            prepared: true,
          ),
        );
      }
    } catch (e) {
      if (mounted) setState(() => error = safeError(e));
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
    scrollable: true,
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
          SizedBox(
            height: 180,
            child: ListView.builder(
              primary: false,
              itemCount: matches.length + (cursor == null ? 0 : 1),
              itemBuilder: (context, index) {
                if (index == matches.length) {
                  return TextButton(
                    onPressed: loading
                        ? null
                        : () => load(revision, next: true),
                    child: Text(tr(context, 'loadMore')),
                  );
                }
                final user = matches[index];
                return ListTile(
                  title: Text(user.name),
                  subtitle: user.phone == null ? null : Text(user.phone!),
                  onTap: () =>
                      Navigator.pop(context, CustomerChoice(id: user.id)),
                );
              },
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
      if (widget.cart.supportsPriceChoice)
        TextButton(
          onPressed: prepare,
          child: Text(tr(context, 'm571CreateMember')),
        ),
      if (widget.cart.input.customer.id != null ||
          widget.cart.input.memberPrepared)
        TextButton(
          onPressed: () => Navigator.pop(context, const CustomerChoice()),
          child: Text(tr(context, 'm510General')),
        ),
    ],
  );
}
