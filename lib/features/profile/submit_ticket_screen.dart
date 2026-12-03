import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:velix_core/velix_core.dart';
import '../../core/routing/routes.dart';
import '../../providers/user_app_providers.dart';

class SubmitTicketScreen extends ConsumerStatefulWidget {
  const SubmitTicketScreen({super.key});

  @override
  ConsumerState<SubmitTicketScreen> createState() => _SubmitTicketScreenState();
}

class _SubmitTicketScreenState extends ConsumerState<SubmitTicketScreen> {
  final _formKey = GlobalKey<FormState>();
  final _subjectController = TextEditingController();
  final _descriptionController = TextEditingController();
  String _selectedCategory = 'Booking & Scheduling';
  String? _attachmentUrl;
  bool _isLoading = false;

  final List<String> _categories = [
    'Booking & Scheduling',
    'Billing & Invoicing',
    'Vehicle Condition & Damage',
    'Refund & Cancellation',
    'Account & Verification',
  ];

  void _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isLoading = true);
    try {
      await ref.read(supportRepositoryProvider).createSupportTicket(
            subject: _subjectController.text.trim(),
            category: _selectedCategory,
            description: _descriptionController.text.trim(),
            attachmentUrl: _attachmentUrl,
          );
      ref.invalidate(userSupportTicketsProvider);
      if (mounted) {
        setState(() => _isLoading = false);
        VelixToast.showSuccess(context, 'Ticket submitted. Our support team will reply here.');
        // Back to Help, where it was opened from (never a fresh stack, or Back would close the app).
        context.canPop() ? context.pop() : context.go(AppRoutes.helpSupport);
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        VelixToast.showError(context, ApiClient.parseErrorMessage(e));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const VelixTopBar(title: 'Open a ticket'),
      bottomNavigationBar: VelixDock(child: VelixButton('Send ticket', busy: _isLoading, onPressed: _submit)),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          children: [
            Text(
              "Tell us what happened. We reply in your support messages, usually within a few hours.",
              style: Theme.of(context)
                  .textTheme
                  .bodyMedium!
                  .copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
            ),
            const SizedBox(height: 20),
            Text('What is it about?', style: Theme.of(context).textTheme.labelMedium),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final c in _categories)
                  ChoiceChip(
                      label: Text(c),
                      selected: c == _selectedCategory,
                      onSelected: (_) => setState(() => _selectedCategory = c)),
              ],
            ),
            const SizedBox(height: 20),
            VelixField(
              label: 'Subject',
              controller: _subjectController,
              hint: 'A short summary',
              textCapitalization: TextCapitalization.sentences,
              validator: (v) => (v ?? '').trim().length < 4 ? 'Add a short summary' : null,
            ),
            const SizedBox(height: 16),
            VelixField(
              label: 'Details',
              controller: _descriptionController,
              hint: 'What happened, and your booking number if it is about a booking',
              maxLines: 6,
              textCapitalization: TextCapitalization.sentences,
              validator: (v) => (v ?? '').trim().length < 10 ? 'Tell us a little more' : null,
            ),
          ],
        ),
      ),
    );
  }
}
