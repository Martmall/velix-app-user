import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:velix_core/velix_core.dart';

import '../../providers/user_app_providers.dart';

/// The customer's side of the pickup handover (velix-web pickup.service.ts). The partner starts
/// it in their app; this screen follows along and checks for changes every few seconds:
///   - not started / photos: what the partner is doing, the photos as they arrive.
///   - inspected: the photos, the partner's inspection, the agreement; type your name to sign.
///   - signed: the pickup code on the navy stub, with time left. The server hands the code out
///     only once, so after leaving the screen the customer asks for a new one.
///   - completed: the car is theirs; back to the booking, which is now a trip.
class UserPickupScreen extends ConsumerStatefulWidget {
  final String bookingId;
  const UserPickupScreen({super.key, required this.bookingId});

  @override
  ConsumerState<UserPickupScreen> createState() => _UserPickupScreenState();
}

class _UserPickupScreenState extends ConsumerState<UserPickupScreen> {
  static const _every = Duration(seconds: 4);

  BookingPickup? _pickup;
  String? _error;
  PickupAgreement? _agreement;
  PickupCode? _code;
  bool _agreed = false;
  bool _busy = false;
  Timer? _poll;
  final _name = TextEditingController();

  @override
  void initState() {
    super.initState();
    _load();
    _poll = Timer.periodic(_every, (_) => _load(quiet: true));
  }

  @override
  void dispose() {
    _poll?.cancel();
    _name.dispose();
    super.dispose();
  }

  Future<void> _load({bool quiet = false}) async {
    try {
      final pickup = await ref.read(pickupRepositoryProvider).forBooking(widget.bookingId);
      if (!mounted) return;
      final session = pickup.session;
      setState(() {
        _pickup = pickup;
        _error = null;
        if (session == null || session.status != PickupStatus.signed) _code = null;
      });
      if (session?.status == PickupStatus.inspected && _agreement == null) _loadAgreement(session!.id);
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

  Future<void> _loadAgreement(String sessionId) async {
    try {
      final a = await ref.read(pickupRepositoryProvider).agreement(sessionId);
      if (mounted) setState(() => _agreement = a);
    } catch (e) {
      if (mounted) VelixToast.showError(context, ApiClient.parseErrorMessage(e));
    }
  }

  Future<void> _sign(PickupSession s) async {
    final name = _name.text.trim();
    if (name.length < 3) {
      VelixToast.showError(context, 'Type your full name to sign.');
      return;
    }
    if (!_agreed || _agreement == null) return;
    setState(() => _busy = true);
    try {
      final code = await ref.read(pickupRepositoryProvider).sign(s.id, fullName: name, agreementHash: _agreement!.hash);
      if (!mounted) return;
      setState(() => _code = code);
      VelixToast.showSuccess(context, 'Signed. Show your code to the partner.');
    } catch (e) {
      // The text may have changed under us (the partner re-did the inspection): fetch it again.
      if (mounted) {
        VelixToast.showError(context, ApiClient.parseErrorMessage(e));
        setState(() => _agreement = null);
      }
    } finally {
      if (mounted) setState(() => _busy = false);
      _load(quiet: true);
    }
  }

  Future<void> _newCode(PickupSession s) async {
    setState(() => _busy = true);
    try {
      final code = await ref.read(pickupRepositoryProvider).newCode(s.id);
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
    final session = _pickup?.session;
    return Scaffold(
      backgroundColor: scheme.surface,
      appBar: AppBar(
        backgroundColor: scheme.surface,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          tooltip: 'Back',
          onPressed: () => context.canPop() ? context.pop() : null,
        ),
        title: const Text('Pickup'),
      ),
      body: _pickup == null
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
          label: 'Sign and get my code',
          busy: _busy,
          onPressed: _agreed && _agreement != null ? () => _sign(s) : null,
        );
      case PickupStatus.completed:
        return VelixDockButton(label: 'Back to my booking', onPressed: () => context.pop());
      default:
        return null;
    }
  }

  List<Widget> _content(PickupSession? s) {
    const gap = SizedBox(height: 16);
    final progress = PickupProgress(session: s?.status == PickupStatus.cancelled ? null : s, forCustomer: true);
    if (s == null || s.status == PickupStatus.cancelled) {
      return [
        if (s != null)
          VelixBanner(
            tone: BannerTone.neutral,
            icon: Icons.restart_alt,
            title: 'The partner stopped the pickup',
            body: s.cancelReason == null
                ? 'They can start it again when you are both ready.'
                : '"${s.cancelReason}". They can start it again when you are both ready.',
          )
        else
          const VelixBanner(
            tone: BannerTone.neutral,
            icon: Icons.handshake_outlined,
            title: 'Waiting for the partner',
            body: 'When you meet, the partner starts the pickup in their app. This page updates by itself.',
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
        return [
          const VelixBanner(
            tone: BannerTone.warning,
            icon: Icons.fact_check_outlined,
            title: 'Check the car, then sign',
            body: 'Look at the photos and the partner\'s notes. If something is wrong, tell them before you sign.',
          ),
          gap,
          _section('Photos'),
          _padded(PickupPhotoGrid(session: s)),
          gap,
          _section('Inspection'),
          PickupInspectionSummary(session: s),
          gap,
          _section('Rental agreement'),
          _padded(_AgreementBox(agreement: _agreement)),
          const SizedBox(height: 12),
          _padded(VelixField(
            label: 'Your full name',
            controller: _name,
            textCapitalization: TextCapitalization.words,
            autofillHints: const [AutofillHints.name],
            enabled: !_busy,
            onChanged: (_) => setState(() {}),
          )),
          _padded(CheckboxListTile(
            value: _agreed,
            onChanged: _busy || _agreement == null ? null : (v) => setState(() => _agreed = v ?? false),
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
            title: const Text('I\'ve checked the car and I agree to the rental agreement.'),
          )),
        ];
      case PickupStatus.signed:
        return [
          const VelixBanner(
            tone: BannerTone.success,
            icon: Icons.draw_outlined,
            title: 'Signed',
            body: 'Show this code to the partner. They type it in to hand you the keys.',
          ),
          gap,
          _padded(PickupCodeStub(
            code: _code,
            renewing: _busy,
            onRenew: () => _newCode(s),
            onExpired: () => setState(() {}),
          )),
          gap,
          progress,
        ];
      case PickupStatus.completed:
        return [
          const VelixBanner(
            tone: BannerTone.success,
            icon: Icons.key_outlined,
            title: 'The car is yours',
            body: 'Pickup done. Your trip has started. Drive safely.',
          ),
          gap,
          progress,
          gap,
          _section('Inspection at pickup'),
          PickupInspectionSummary(session: s),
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

/// The agreement, scrollable inside its own box so the name field stays close.
class _AgreementBox extends StatelessWidget {
  final PickupAgreement? agreement;
  const _AgreementBox({required this.agreement});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    return Container(
      height: 240,
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(VelixRadius.card),
        border: Border.all(color: scheme.outline),
      ),
      child: agreement == null
          ? const Center(child: CircularProgressIndicator())
          : Scrollbar(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(agreement!.text, style: text.bodySmall!.copyWith(height: 1.5)),
                    const SizedBox(height: 8),
                    Text('Version ${agreement!.version}', style: text.labelSmall!.copyWith(color: scheme.onSurfaceVariant)),
                  ],
                ),
              ),
            ),
    );
  }
}
