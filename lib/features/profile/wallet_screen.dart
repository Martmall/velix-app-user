// Wallet: the customer's Velix credit (for example a credit from support). Bookings are paid at
// checkout, so there's no top-up here: the backend can't yet spend or withdraw a customer's
// balance, and money put in couldn't come out.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:velix_core/velix_core.dart';

import '../../providers/user_app_providers.dart';

class WalletScreen extends ConsumerWidget {
  const WalletScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final wallet = ref.watch(walletProvider);
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: const VelixTopBar(title: 'Wallet'),
      body: RefreshIndicator(
        onRefresh: () async => ref.invalidate(walletProvider),
        child: ListView(
          padding: const EdgeInsets.only(top: 8, bottom: 32),
          children: [
            wallet.when(
              loading: () => const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 16),
                  child: VelixSkeleton(height: 120, radius: VelixRadius.card)),
              error: (e, _) => VelixStatePanel.error(
                  message: ApiClient.parseErrorMessage(e), onRetry: () => ref.invalidate(walletProvider)),
              data: (w) => VelixGroup(
                children: [
                  Padding(
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Velix credit', style: text.labelMedium!.copyWith(color: scheme.onSurfaceVariant)),
                        const SizedBox(height: 6),
                        VelixNum(formatNaira(w.balance), style: text.headlineMedium, weight: FontWeight.w700),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            const VelixBanner(
              tone: BannerTone.neutral,
              icon: Icons.info_outline_rounded,
              title: 'How you pay for bookings',
              body: 'You pay at checkout by card, bank transfer or USSD through Flutterwave, once the partner accepts. '
                  'Refunds go back to the card or account you paid with.',
            ),
          ],
        ),
      ),
    );
  }
}
