// After confirming their email: the customer checks their name and phone (what partners see
// on a booking), then goes on to add their driver's licence.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:velix_core/velix_core.dart';

import '../../core/routing/routes.dart';
import '../../providers/user_app_providers.dart';

class SetUpScreen extends ConsumerStatefulWidget {
  const SetUpScreen({super.key});

  @override
  ConsumerState<SetUpScreen> createState() => _SetUpScreenState();
}

class _SetUpScreenState extends ConsumerState<SetUpScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _phone;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    final user = ref.read(userAuthProvider).user;
    _name = TextEditingController(text: user?.fullName ?? '');
    _phone = TextEditingController(text: user?.phone ?? '');
  }

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isLoading = true);
    final ok = await ref.read(userAuthProvider.notifier).updateProfile(fullName: _name.text.trim(), phone: _phone.text.trim());
    if (!mounted) return;
    setState(() => _isLoading = false);
    if (ok) {
      context.push(AppRoutes.identityVerification);
    } else {
      VelixToast.showError(context, ref.read(userAuthProvider).error ?? "Couldn't save your details.");
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const VelixTopBar(showBack: false),
      bottomNavigationBar: VelixDock(child: VelixButton('Continue', busy: _isLoading, onPressed: _submit)),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
          children: [
            const VelixPageTitle(
              'Your details',
              subtitle: 'Partners see your name and phone number on your booking, so they can reach you at pickup.',
              padding: EdgeInsets.only(bottom: 24),
            ),
            VelixField(
              label: 'Full name',
              controller: _name,
              textCapitalization: TextCapitalization.words,
              autofillHints: const [AutofillHints.name],
              helper: "As it appears on your driver's licence",
              validator: (v) => (v ?? '').trim().length < 2 ? 'Enter your full name' : null,
            ),
            const SizedBox(height: 16),
            VelixField(
              label: 'Phone number',
              controller: _phone,
              keyboardType: TextInputType.phone,
              autofillHints: const [AutofillHints.telephoneNumber],
              validator: (v) => (v ?? '').replaceAll(RegExp(r'\D'), '').length < 7 ? 'Enter your phone number' : null,
            ),
          ],
        ),
      ),
    );
  }
}
