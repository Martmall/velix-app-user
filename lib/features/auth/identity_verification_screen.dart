// The customer's driver's licence: a photo of the front (required), the back, and optionally a
// selfie to help the reviewer. Uploaded together for review (POST /customer/documents); the
// result shows in Account. Can be skipped and done later, but it's needed before pickup.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:velix_core/velix_core.dart';

import '../../core/routing/routes.dart';
import '../../providers/user_app_providers.dart';

class IdentityVerificationScreen extends ConsumerStatefulWidget {
  const IdentityVerificationScreen({super.key});

  @override
  ConsumerState<IdentityVerificationScreen> createState() => _IdentityVerificationScreenState();
}

class _IdentityVerificationScreenState extends ConsumerState<IdentityVerificationScreen> {
  UploadFile? _front;
  UploadFile? _back;
  UploadFile? _selfie;
  bool _isLoading = false;
  bool _sent = false;

  Future<UploadFile?> _pick(String title, String category, {bool document = true}) =>
      ImagePickerModal.show(context: context, title: title, isDocument: document, category: category);

  Future<void> _submit() async {
    final front = _front;
    if (front == null) {
      VelixToast.showInfo(context, "Add a photo of the front of your licence.");
      return;
    }
    setState(() => _isLoading = true);
    final status = await ref.read(userAuthProvider.notifier).submitLicence([front, if (_back != null) _back!, if (_selfie != null) _selfie!]);
    if (!mounted) return;
    setState(() {
      _isLoading = false;
      _sent = status != null;
    });
    if (status == null) {
      VelixToast.showError(context, ref.read(userAuthProvider).error ?? "The upload didn't go through. Please try again.");
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_sent) {
      return Scaffold(
        bottomNavigationBar: VelixDock(child: VelixButton('Start exploring', onPressed: () => context.go(AppRoutes.home))),
        body: const SafeArea(
          child: Center(
            child: VelixStatePanel(
              icon: Icons.hourglass_top_rounded,
              title: 'Your licence is in review',
              message: "We'll tell you when it's checked, usually within a day. You can look for cars and send requests meanwhile.",
            ),
          ),
        ),
      );
    }

    return Scaffold(
      appBar: VelixTopBar(
        actions: [VelixButton.quiet('Skip for now', onPressed: () => context.go(AppRoutes.home))],
      ),
      bottomNavigationBar: VelixDock(child: VelixButton('Send for review', busy: _isLoading, onPressed: _front == null ? null : _submit)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(0, 0, 0, 24),
        children: [
          const VelixPageTitle(
            "Add your driver's licence",
            subtitle: 'The partner checks it at pickup. Velix reviews it first, usually within a day.',
          ),
          VelixGroup(
            children: [
              _PhotoRow(
                icon: Icons.badge_outlined,
                title: 'Front of the licence',
                subtitle: 'Required',
                file: _front,
                onTap: () async {
                  final f = await _pick('Front of your licence', 'id_front');
                  if (f != null) setState(() => _front = f);
                },
              ),
              _PhotoRow(
                icon: Icons.flip_rounded,
                title: 'Back of the licence',
                subtitle: 'Helps the review go faster',
                file: _back,
                onTap: () async {
                  final f = await _pick('Back of your licence', 'id_back');
                  if (f != null) setState(() => _back = f);
                },
              ),
              _PhotoRow(
                icon: Icons.face_outlined,
                title: 'A selfie',
                subtitle: 'Optional: helps match you to the licence',
                file: _selfie,
                onTap: () async {
                  final f = await _pick('Take a selfie', 'selfie', document: false);
                  if (f != null) setState(() => _selfie = f);
                },
              ),
            ],
          ),
          const SizedBox(height: 16),
          const VelixBanner(
            tone: BannerTone.neutral,
            icon: Icons.lock_outline_rounded,
            title: 'Who sees these photos',
            body: 'Only the Velix team reviewing your licence. Partners see that it is verified, not the photos.',
          ),
        ],
      ),
    );
  }
}

class _PhotoRow extends StatelessWidget {
  const _PhotoRow({required this.icon, required this.title, required this.subtitle, required this.file, required this.onTap});

  final IconData icon;
  final String title;
  final String subtitle;
  final UploadFile? file;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final added = file != null;
    return VelixRow(
      icon: added ? Icons.check_rounded : icon,
      title: title,
      subtitle: added ? 'Added · tap to replace' : subtitle,
      trailing: added ? const VelixTag('Added', tone: VelixTagTone.success) : const VelixTag('Add photo', tone: VelixTagTone.brand),
      onTap: onTap,
    );
  }
}
