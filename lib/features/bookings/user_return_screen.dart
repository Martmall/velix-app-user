import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:velix_core/velix_core.dart';

import '../../providers/user_app_providers.dart';

/// The customer's side of the car return (velix-web return.service.ts). The partner starts it in
/// their app; this screen follows along and checks for changes every few seconds:
///   - not started / photos: what the partner is doing, the photos as they arrive.
///   - inspected: what changed since pickup, the photos, the return statement. The customer
///     agrees, or says what's wrong (Velix opens a dispute). Either way they get a code.
///   - signed: the return code on the navy stub. The server hands it out only once, so after
///     leaving the screen the customer asks for a new one.
///   - completed: the rental is over; back to the booking.
class UserReturnScreen extends ConsumerStatefulWidget {
  final String bookingId;
  const UserReturnScreen({super.key, required this.bookingId});

  @override
  ConsumerState<UserReturnScreen> createState() => _UserReturnScreenState();
}

class _UserReturnScreenState extends ConsumerState<UserReturnScreen> {
  static const _every = Duration(seconds: 4);
  static const _minNote = 10;

  BookingPickup? _return;
  String? _error;
  PickupAgreement? _statement;
  PickupCode? _code;

  /// null until the customer picks; true agree, false something's wrong.
  bool? _agree;
  bool _busy = false;
  Timer? _poll;
  final _note = TextEditingController();

  @override
  void initState() {
    super.initState();
    _load();
    _poll = Timer.periodic(_every, (_) => _load(quiet: true));
  }

  @override
  void dispose() {
    _poll?.cancel();
    _note.dispose();
    super.dispose();
  }

  Future<void> _load({bool quiet = false}) async {
    try {
      final current = await ref.read(returnRepositoryProvider).forBooking(widget.bookingId);
      if (!mounted) return;
      final session = current.session;
      setState(() {
        _return = current;
        _error = null;
        if (session == null || session.status != PickupStatus.signed) _code = null;
      });
      if (session?.status == PickupStatus.inspected && _statement == null) _loadStatement(session!.id);
      if (session?.status == PickupStatus.completed) {
        _poll?.cancel();
        ref.invalidate(bookingDetailProvider(widget.bookingId));
        ref.invalidate(userBookingsProvider);
      }
    } catch (e) {
      if (!mounted || quiet) return;
      setState(() => _error = ApiClient.parseErrorMessage(e));
    }
  }

  Future<void> _loadStatement(String sessionId) async {
    try {
      final st = await ref.read(returnRepositoryProvider).statement(sessionId);
      if (mounted) setState(() => _statement = st);
    } catch (e) {
      if (mounted) VelixToast.showError(context, ApiClient.parseErrorMessage(e));
    }
  }

  bool get _noteOk => _note.text.trim().length >= _minNote;
  bool get _canSend => _statement != null && _agree != null && (_agree! || _noteOk);

  Future<void> _send(PickupSession s) async {
    if (!_canSend) return;
    setState(() => _busy = true);
    try {
      final code = await ref
          .read(returnRepositoryProvider)
          .acknowledge(s.id, agree: _agree!, note: _agree! ? null : _note.text, statementHash: _statement!.hash);
      if (!mounted) return;
      setState(() => _code = code);
      VelixToast.showSuccess(
        context,
        code.disputeId == null ? 'Thanks. Show your code to the partner.' : 'Velix will look into it. Show your code to the partner.',
      );
    } catch (e) {
      // The statement may have changed under us: fetch it again.
      if (mounted) {
        VelixToast.showError(context, ApiClient.parseErrorMessage(e));
        setState(() => _statement = null);
      }
    } finally {
      if (mounted) setState(() => _busy = false);
      _load(quiet: true);
    }
  }

  Future<void> _newCode(PickupSession s) async {
    setState(() => _busy = true);
    try {
      final code = await ref.read(returnRepositoryProvider).newCode(s.id);
      if (mounted) setState(() => _code = code);
    } catch (e) {
      if (mounted) VelixToast.showError(context, ApiClient.parseErrorMessage(e));
      _load(quiet: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final session = _return?.session;
    return Scaffold(
      backgroundColor: scheme.surface,
      appBar: AppBar(
        backgroundColor: scheme.surface,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          tooltip: 'Back',
          onPressed: () => context.canPop() ? context.pop() : null,
        ),
        title: const Text('Return'),
      ),
      body: _return == null
          ? (_error == null
              ? const Center(child: CircularProgressIndicator())
              : VelixStatePanel.error(message: _error, onRetry: _load))
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                padding: const EdgeInsets.only(top: 8, bottom: 24),
                children: _content(session),
              ),
            ),
      bottomNavigationBar: _dock(session),
    );
  }

  Widget? _dock(PickupSession? s) {
    if (s == null) return null;
    switch (s.status) {
      case PickupStatus.inspected:
        return VelixDockButton(
          label: _agree == false ? 'Send and get my code' : 'Agree and get my code',
          busy: _busy,
          onPressed: _canSend ? () => _send(s) : null,
        );
      case PickupStatus.completed:
        return VelixDockButton(label: 'Back to my booking', onPressed: () => context.pop());
      default:
        return null;
    }
  }

  List<Widget> _content(PickupSession? s) {
    const gap = SizedBox(height: 16);
    final progress = PickupProgress(session: s?.status == PickupStatus.cancelled ? null : s, forCustomer: true, isReturn: true);
    if (s == null || s.status == PickupStatus.cancelled) {
      return [
        if (s != null)
          VelixBanner(
            tone: BannerTone.neutral,
            icon: Icons.restart_alt,
            title: 'The return was stopped',
            body: s.cancelReason == null
                ? 'The partner can start it again when you are both ready.'
                : '"${s.cancelReason}". The partner can start it again when you are both ready.',
          )
        else
          const VelixBanner(
            tone: BannerTone.neutral,
            icon: Icons.assignment_return_outlined,
            title: 'Waiting for the partner',
            body: 'When you bring the car back, the partner starts the return in their app. This page updates by itself.',
          ),
        gap,
        progress,
      ];
    }
    switch (s.status) {
      case PickupStatus.open:
        return [
          VelixBanner(
            tone: BannerTone.warning,
            icon: Icons.photo_camera_outlined,
            title: 'The partner is checking the car',
            body: s.allPhotosTaken
                ? 'Photos done. They are noting the mileage, fuel and condition.'
                : 'Walk round the car with them. ${s.photosTaken} of ${s.requiredPhotos.length} photos taken.',
          ),
          gap,
          progress,
          gap,
          _section('Photos'),
          _padded(PickupPhotoGrid(session: s)),
        ];
      case PickupStatus.inspected:
        final newIssues = s.comparison?.newIssues.length ?? 0;
        return [
          VelixBanner(
            tone: BannerTone.warning,
            icon: Icons.fact_check_outlined,
            title: 'Check the return',
            body: newIssues == 0
                ? 'Here is what changed since pickup. If it\'s right, agree to get your return code.'
                : 'The partner noted ${newIssues == 1 ? 'a new problem' : '$newIssues new problems'}. If you don\'t agree, say why: Velix reviews it before anything is charged.',
          ),
          gap,
          _section('Since pickup'),
          ReturnComparisonCard(session: s),
          gap,
          _section('Photos'),
          _padded(PickupPhotoGrid(session: s)),
          gap,
          _section('Return statement'),
          _padded(_StatementBox(statement: _statement)),
          const SizedBox(height: 12),
          _padded(_Choice(
            agree: _agree,
            enabled: !_busy && _statement != null,
            onChanged: (v) => setState(() => _agree = v),
          )),
          if (_agree == false) ...[
            const SizedBox(height: 8),
            _padded(VelixField(
              label: 'What\'s wrong?',
              controller: _note,
              hint: 'For example: the scratch on the back door was there at pickup.',
              maxLines: 4,
              enabled: !_busy,
              textCapitalization: TextCapitalization.sentences,
              onChanged: (_) => setState(() {}),
              helper: _noteOk ? null : 'A sentence is enough ($_minNote characters or more).',
            )),
          ],
        ];
      case PickupStatus.signed:
        final disputed = s.acknowledgement?.agreed == false;
        return [
          VelixBanner(
            tone: disputed ? BannerTone.warning : BannerTone.success,
            icon: disputed ? Icons.gavel_outlined : Icons.check_circle_outline,
            title: disputed ? 'Velix will look into it' : 'Thanks',
            body: disputed
                ? 'We\'ve opened a dispute with what you said. Show this code to the partner to finish the return.'
                : 'Show this code to the partner. They type it in to finish the return.',
          ),
          gap,
          _padded(PickupCodeStub(
            title: 'YOUR RETURN CODE',
            code: _code,
            renewing: _busy,
            onRenew: () => _newCode(s),
            onExpired: () => setState(() {}),
          )),
          gap,
          progress,
        ];
      case PickupStatus.completed:
        final disputed = s.acknowledgement?.agreed == false;
        return [
          VelixBanner(
            tone: BannerTone.success,
            icon: Icons.flag_outlined,
            title: 'Car returned',
            body: disputed
                ? 'Your rental is complete. Velix is reviewing what you said and will be in touch.'
                : 'Your rental is complete. Thanks for riding with Velix.',
          ),
          gap,
          progress,
          gap,
          _section('Since pickup'),
          ReturnComparisonCard(session: s),
        ];
      case PickupStatus.cancelled:
        return const [];
    }
  }

  Widget _padded(Widget child) =>
      Padding(padding: const EdgeInsets.symmetric(horizontal: VelixSpacing.gutter), child: child);

  Widget _section(String title) => Padding(
        padding: const EdgeInsets.fromLTRB(VelixSpacing.gutter, 0, VelixSpacing.gutter, 8),
        child: Text(title, style: Theme.of(context).textTheme.titleMedium),
      );
}

/// Agree, or something's wrong. Two plain choices, nothing picked at first.
class _Choice extends StatelessWidget {
  final bool? agree;
  final bool enabled;
  final ValueChanged<bool> onChanged;
  const _Choice({required this.agree, required this.enabled, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return RadioGroup<bool>(
      groupValue: agree,
      onChanged: (v) {
        if (enabled && v != null) onChanged(v);
      },
      child: Column(
        children: [
          RadioListTile<bool>(
            value: true,
            enabled: enabled,
            contentPadding: EdgeInsets.zero,
            title: const Text('This is right'),
            subtitle: const Text('The car came back as described above.'),
          ),
          RadioListTile<bool>(
            value: false,
            enabled: enabled,
            contentPadding: EdgeInsets.zero,
            title: const Text('Something isn\'t right'),
            subtitle: const Text('Say what. You still get your code; Velix reviews it.'),
          ),
        ],
      ),
    );
  }
}

/// The statement, scrollable inside its own box so the choice stays close.
class _StatementBox extends StatelessWidget {
  final PickupAgreement? statement;
  const _StatementBox({required this.statement});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    return Container(
      height: 220,
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(VelixRadius.card),
        border: Border.all(color: scheme.outline),
      ),
      child: statement == null
          ? const Center(child: CircularProgressIndicator())
          : Scrollbar(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(statement!.text, style: text.bodySmall!.copyWith(height: 1.5)),
                    const SizedBox(height: 8),
                    Text('Version ${statement!.version}', style: text.labelSmall!.copyWith(color: scheme.onSurfaceVariant)),
                  ],
                ),
              ),
            ),
    );
  }
}
