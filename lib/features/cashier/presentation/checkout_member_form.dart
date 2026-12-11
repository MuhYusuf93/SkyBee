import 'package:flutter/material.dart';

import '../../../core/domain/app_error.dart';
import '../../../core/presentation/screen_privacy.dart';
import '../../../l10n/localization.dart';
import '../../management/presentation/managed_text_field.dart';
import '../../members/domain/member_models.dart';

/// Returns a validated draft. Only checkout can write the member and sale.
class CheckoutMemberForm extends StatefulWidget {
  const CheckoutMemberForm({
    super.key,
    required this.validate,
    required this.phoneOptional,
  });

  final Future<MemberInput> Function(MemberInput) validate;
  final bool phoneOptional;

  @override
  State<CheckoutMemberForm> createState() => _CheckoutMemberFormState();
}

class _CheckoutMemberFormState extends State<CheckoutMemberForm> {
  final name = TextEditingController();
  final phone = TextEditingController();
  final address = TextEditingController();
  bool busy = false;
  String? error;

  Future<void> _prepare() async {
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final draft = await widget.validate(
        MemberInput(name: name.text, phone: phone.text, address: address.text),
      );
      if (mounted) Navigator.pop(context, draft);
    } on Object catch (failure) {
      if (mounted) {
        setState(() {
          busy = false;
          error = safeError(failure);
        });
      }
    }
  }

  @override
  void dispose() {
    name.dispose();
    phone.dispose();
    address.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(tr(context, 'm571CreateMember'))),
    body: SensitiveInputPrivacy(
      controllers: [name, phone, address],
      child: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            ManagedTextField(
              key: const ValueKey('checkout-member-name'),
              controller: name,
              enabled: !busy,
              maxLength: 200,
              decoration: InputDecoration(
                labelText: tr(context, 'm53MemberName'),
              ),
            ),
            ManagedTextField(
              key: const ValueKey('checkout-member-phone'),
              controller: phone,
              enabled: !busy,
              maxLength: 128,
              keyboardType: TextInputType.phone,
              decoration: InputDecoration(
                labelText: tr(context, 'm53MemberPhone'),
                helperText: tr(
                  context,
                  widget.phoneOptional
                      ? 'storeProfileMemberPhoneOptional'
                      : 'm53MemberPhoneHelp',
                ),
              ),
            ),
            ManagedTextField(
              key: const ValueKey('checkout-member-address'),
              controller: address,
              enabled: !busy,
              maxLength: 4096,
              decoration: InputDecoration(
                labelText: tr(context, 'm53MemberAddress'),
              ),
            ),
            if (error case final message?)
              Semantics(liveRegion: true, child: Text(tr(context, message))),
            FilledButton(
              key: const ValueKey('checkout-prepare-member'),
              onPressed: busy ? null : _prepare,
              child: Text(tr(context, 'm571PrepareMember')),
            ),
          ],
        ),
      ),
    ),
  );
}
