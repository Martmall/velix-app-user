import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:velix_core/velix_core.dart';

import '../../core/routing/routes.dart';
import '../../providers/user_app_providers.dart';

/// One booking as a claim ticket (DESIGN.md), loaded fresh by id and refreshed while it waits
/// on the partner or on payment. What the customer can do follows the server's state:
///   - waiting for the partner: time left to answer; cancel.
///   - waiting for payment: a live countdown of the hold and the one Pay button; cancel.
///   - confirmed: the booking number to show at pickup; cancel (with the refund shown first).
///   - on trip: live trip updates. Completed: leave a review.
///   - declined / expired / cancelled: said plainly, with a way to find another car.
class UserBookingDetailScreen extends ConsumerStatefulWidget {
  final String bookingId;

  /// Shown while the fresh copy loads (e.g. the row tapped in My Bookings).
  final BookingModel? initial;

  const UserBookingDetailScreen({super.key, required this.bookingId, this.initial});

  @override
  ConsumerState<UserBookingDetailScreen> createState() => _UserBookingDetailScreenState();
}

class _UserBookingDetailScreenState extends ConsumerState<UserBookingDetailScreen> {
  bool _busy = false;

  void _refresh() {
    ref.invalidate(bookingDetailProvider(widget.bookingId));
    ref.invalidate(userBookingsProvider);
  }

  Future<void> _pay(BookingModel b) async {
    final payments = ref.read(paymentRepositoryProvider);
    setState(() => _busy = true);
    try {
      final session = await payments.startBookingCheckout(b.id);
      if (!mounted) return;
      final result = await FlutterwaveCheckoutScreen.open(context, session);
      if (!mounted || result.cancelled) return;
      final outcome = await payments.confirmBookingCheckout(session, result.transactionId!);
      if (!mounted) return;
      switch (outcome) {
        case PaymentOutcome.paid:
          VelixToast.showSuccess(context, 'Payment received. Your booking is confirmed.');
        case PaymentOutcome.pending:
          VelixToast.showInfo(context, "Payment is being confirmed. This page updates when it's done.");
        case PaymentOutcome.failed:
          VelixToast.showError(context, "The payment didn't go through. You can try again while the car is held.");
      }
    } catch (e) {
      if (mounted) VelixToast.showError(context, ApiClient.parseErrorMessage(e));
    } finally {
      _refresh();
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _cancel(BookingModel b) async {
    final repo = ref.read(bookingRepositoryProvider);
    CancellationQuote? quote;
    try {
      quote = await repo.cancellationQuote(b.id);
    } catch (e) {
      if (mounted) VelixToast.showError(context, ApiClient.parseErrorMessage(e));
      return;
    }
    if (!mounted) return;
    if (!quote.canCancel) {
      VelixToast.showInfo(context, "This booking can't be cancelled in the app any more. Contact support.");
      return;
    }
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Cancel this booking?'),
        content: Text(_refundText(quote!)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Keep booking')),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: TextButton.styleFrom(foregroundColor: Theme.of(ctx).colorScheme.error),
            child: const Text('Cancel booking'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => _busy = true);
    try {
      await repo.cancelBooking(b.id, reason: 'Cancelled by the customer in the app');
      if (mounted) VelixToast.showSuccess(context, 'Booking cancelled.');
    } catch (e) {
      if (mounted) VelixToast.showError(context, ApiClient.parseErrorMessage(e));
    } finally {
      _refresh();
      if (mounted) setState(() => _busy = false);
    }
  }

  static String _refundText(CancellationQuote q) => switch (q.rule) {
        'nothing_paid' => "You haven't paid, so nothing is charged.",
        'free_window' => "You'll get a full refund of ${formatNaira(q.refundAmount)}.",
        'late_cancellation' =>
          "It's less than the free-cancellation window before pickup, so a ${q.lateFeePercent.toStringAsFixed(0)}% "
              'late fee of ${formatNaira(q.cancellationFee)} applies. '
              "You'll get ${formatNaira(q.refundAmount)} back.",
        _ => "You'll get a full refund of ${formatNaira(q.refundAmount)}.",
      };

  void _back() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(AppRoutes.myBookings);
    }
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(bookingDetailProvider(widget.bookingId));
    final booking = async.valueOrNull ?? widget.initial;
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      backgroundColor: scheme.surface,
      appBar: AppBar(
        backgroundColor: scheme.surface,
        leading: IconButton(icon: const Icon(Icons.arrow_back), tooltip: 'Back', onPressed: _back),
        title: const Text('Booking'),
      ),
      body: booking == null
          ? _LoadState(error: async.hasError ? ApiClient.parseErrorMessage(async.error!) : null, onRetry: _refresh)
          : RefreshIndicator(
              onRefresh: () async => _refresh(),
              child: ListView(
                padding: const EdgeInsets.only(top: 8, bottom: 24),
                children: [
                  _StatusBanner(booking: booking, onDeadlinePassed: _refresh),
                  const SizedBox(height: 16),
                  _Ticket(booking: booking),
                  if (!booking.status.isClosed || booking.status == BookingStatus.completed) ...[
                    const SizedBox(height: 16),
                    StepList(_steps(booking)),
                  ],
                  if (_cancellable(booking.status)) ...[
                    const SizedBox(height: 8),
                    Center(
                      child: TextButton(
                        onPressed: _busy ? null : () => _cancel(booking),
                        style: TextButton.styleFrom(foregroundColor: scheme.error),
                        child: Text(booking.status.isUnconfirmed ? 'Cancel request' : 'Cancel booking'),
                      ),
                    ),
                  ],
                ],
              ),
            ),
      bottomNavigationBar: booking == null ? null : _dock(booking),
    );
  }

  static bool _cancellable(BookingStatus s) =>
      s == BookingStatus.awaitingPartner || s == BookingStatus.awaitingPayment || s == BookingStatus.confirmed;

  Widget? _dock(BookingModel b) {
    switch (b.status) {
      case BookingStatus.awaitingPayment:
        final open = b.paymentDueAt == null || b.paymentDueAt!.isAfter(DateTime.now());
        if (!open) return null;
        return VelixDockButton(label: 'Pay ${formatNaira(b.totalPrice)}', busy: _busy, onPressed: () => _pay(b));
      case BookingStatus.active:
        // Back from trip updates returns here (push, not go).
        return VelixDockButton(label: 'Live trip updates', onPressed: () => context.push(AppRoutes.tripUpdates));
      case BookingStatus.completed:
        return VelixDockButton(label: 'Leave a review', onPressed: () => context.push(AppRoutes.leaveReview));
      case BookingStatus.rejected:
      case BookingStatus.expired:
      case BookingStatus.cancelled:
        return VelixDockButton(label: 'Find another car', onPressed: () => context.go(AppRoutes.home));
      case BookingStatus.awaitingPartner:
      case BookingStatus.confirmed:
        return null;
    }
  }

  static List<(String, String?, TicketStep)> _steps(BookingModel b) {
    // How far along: 0 waiting for partner, 1 waiting for payment, 2 confirmed, 3 on trip, 4 done.
    final reached = switch (b.status) {
      BookingStatus.awaitingPartner => 0,
      BookingStatus.awaitingPayment => 1,
      BookingStatus.confirmed => 2,
      BookingStatus.active => 3,
      _ => 4,
    };
    TicketStep at(int i) => i < reached ? TicketStep.done : (i == reached ? TicketStep.current : TicketStep.upcoming);
    return [
      ('Partner accepts', reached == 0 ? 'Waiting for their answer' : null, at(0)),
      ('Pay to confirm', reached == 1 ? 'The car is held while you pay' : null, at(1)),
      ('Pick up the car', 'Show your booking number', at(2)),
      ('Return the car', null, at(3)),
    ];
  }
}

class _LoadState extends StatelessWidget {
  final String? error;
  final VoidCallback onRetry;
  const _LoadState({required this.error, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    if (error == null) return const Center(child: CircularProgressIndicator());
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(error!, textAlign: TextAlign.center),
            const SizedBox(height: 12),
            OutlinedButton(onPressed: onRetry, child: const Text('Try again')),
          ],
        ),
      ),
    );
  }
}

/// The state, in plain words, with live deadlines.
class _StatusBanner extends StatelessWidget {
  final BookingModel booking;
  final VoidCallback onDeadlinePassed;
  const _StatusBanner({required this.booking, required this.onDeadlinePassed});

  @override
  Widget build(BuildContext context) {
    final b = booking;
    switch (b.status) {
      case BookingStatus.awaitingPartner:
        return _Countdown(
          until: b.partnerRespondBy,
          onDone: onDeadlinePassed,
          builder: (left) => VelixBanner(
            tone: BannerTone.warning,
            icon: Icons.hourglass_top_rounded,
            title: 'Waiting for the partner',
            body: left == null
                ? "We've asked the partner to confirm this car for your dates. You won't be charged until they do."
                : "They have ${_long(left)} to accept. You won't be charged until they do.",
          ),
        );
      case BookingStatus.awaitingPayment:
        return _Countdown(
          until: b.paymentDueAt,
          onDone: onDeadlinePassed,
          builder: (left) => VelixBanner(
            tone: BannerTone.warning,
            icon: Icons.timer_outlined,
            title: left == Duration.zero ? 'The hold has run out' : 'Pay to confirm your booking',
            body: left == Duration.zero
                ? 'Checking with the server…'
                : 'The partner accepted. The car is held for you while you pay; after that it is released.',
            trailing: left == null || left == Duration.zero
                ? null
                : Text(
                    _clock(left),
                    style: VelixTypography.number(Theme.of(context).textTheme.titleMedium!, weight: FontWeight.w700)
                        .copyWith(color: VelixColors.of(context).onWarningContainer),
                    semanticsLabel: '${_long(left)} left to pay',
                  ),
          ),
        );
      case BookingStatus.confirmed:
        return VelixBanner(
          tone: BannerTone.success,
          icon: Icons.check_circle_outline,
          title: 'Booking confirmed',
          body: 'Show your booking number ${bookingReference(b.id)} to the partner at pickup.',
        );
      case BookingStatus.active:
        return const VelixBanner(tone: BannerTone.success, icon: Icons.directions_car_outlined, title: 'Trip in progress');
      case BookingStatus.completed:
        return const VelixBanner(tone: BannerTone.neutral, icon: Icons.flag_outlined, title: 'Trip completed', body: 'Thanks for riding with Velix.');
      case BookingStatus.rejected:
        return const VelixBanner(
          tone: BannerTone.alert,
          icon: Icons.block,
          title: "The partner couldn't take this booking",
          body: "You haven't been charged. Another car may be free for these dates.",
        );
      case BookingStatus.expired:
        return const VelixBanner(
          tone: BannerTone.alert,
          icon: Icons.timer_off_outlined,
          title: 'This booking expired',
          body: "It wasn't confirmed in time, so the car was released. You haven't been charged.",
        );
      case BookingStatus.cancelled:
        return VelixBanner(
          tone: BannerTone.neutral,
          icon: Icons.cancel_outlined,
          title: 'Booking cancelled',
          body: b.cancellationReason,
        );
    }
  }

  static String _clock(Duration d) {
    final m = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return d.inHours > 0 ? '${d.inHours}:$m:$s' : '$m:$s';
  }

  static String _long(Duration d) {
    if (d.inHours >= 1) return '${d.inHours}h ${d.inMinutes.remainder(60)}m';
    if (d.inMinutes >= 1) return '${d.inMinutes} min';
    return 'less than a minute';
  }
}

/// Rebuilds every second with the time left until [until] (null if there's no deadline), and
/// calls [onDone] once when it reaches zero so the screen fetches the server's new state.
class _Countdown extends StatefulWidget {
  final DateTime? until;
  final VoidCallback onDone;
  final Widget Function(Duration? left) builder;
  const _Countdown({required this.until, required this.onDone, required this.builder});

  @override
  State<_Countdown> createState() => _CountdownState();
}

class _CountdownState extends State<_Countdown> {
  Timer? _timer;
  bool _fired = false;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => setState(() {}));
  }

  @override
  void didUpdateWidget(_Countdown old) {
    super.didUpdateWidget(old);
    if (old.until != widget.until) _fired = false;
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final until = widget.until;
    if (until == null) return widget.builder(null);
    var left = until.difference(DateTime.now());
    if (left.isNegative) left = Duration.zero;
    if (left == Duration.zero && !_fired) {
      _fired = true;
      WidgetsBinding.instance.addPostFrameCallback((_) => widget.onDone());
    }
    return widget.builder(left);
  }
}

/// The claim ticket: the car, the booking number, the facts and the frozen price.
class _Ticket extends StatelessWidget {
  final BookingModel booking;
  const _Ticket({required this.booking});

  @override
  Widget build(BuildContext context) {
    final b = booking;
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final when = DateFormat('EEE d MMM, HH:mm');
    final days = '${b.days} day${b.days == 1 ? '' : 's'}';

    return ClaimTicket(
      lifted: true,
      children: [
        TicketSection(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(b.carName.isEmpty ? 'Vehicle' : b.carName, style: text.headlineSmall),
                    const SizedBox(height: 2),
                    Text(
                      b.pickupLocation.isNotEmpty ? b.pickupLocation : 'Pickup location shared by the partner',
                      style: text.bodySmall!.copyWith(color: scheme.onSurfaceVariant),
                    ),
                    const SizedBox(height: 10),
                    ClaimNumberTag(bookingReference(b.id)),
                  ],
                ),
              ),
              if (b.carImage.isNotEmpty) ...[
                const SizedBox(width: 12),
                ClipRRect(
                  borderRadius: BorderRadius.circular(VelixRadius.strip),
                  child: Image.network(
                    b.carImage,
                    width: 96,
                    height: 68,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => const SizedBox(width: 96, height: 68),
                  ),
                ),
              ],
            ],
          ),
        ),
        const TicketPerforation(),
        TicketSection(
          padding: const EdgeInsets.fromLTRB(VelixSpacing.ticketPad, 12, VelixSpacing.ticketPad, 14),
          child: TicketFacts([
            ('Pickup', when.format(b.startDate)),
            ('Return', when.format(b.endDate)),
            ('Duration', days),
            ('Status', b.status.label),
          ]),
        ),
        const TicketPerforation(),
        TicketSection(
          padding: const EdgeInsets.fromLTRB(VelixSpacing.ticketPad, 12, VelixSpacing.ticketPad, 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              PriceLine(
                b.dailyRate > 0 ? '${formatNaira(b.dailyRate)} × $days' : 'Rental, $days',
                formatNaira(b.subtotal),
              ),
              if (b.fee > 0) PriceLine('Service fee', formatNaira(b.fee)),
              if (b.tax > 0) PriceLine('VAT', formatNaira(b.tax)),
              PriceLine('Total', formatNaira(b.totalPrice), total: true),
              Text(
                'Price fixed when you requested this booking.',
                style: text.bodySmall!.copyWith(color: scheme.onSurfaceVariant),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
