import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:velix_core/velix_core.dart';
import '../../core/routing/routes.dart';
import '../../providers/user_app_providers.dart';

class LiveChatScreen extends ConsumerStatefulWidget {
  final Map<String, dynamic>? extra;

  const LiveChatScreen({super.key, this.extra});

  @override
  ConsumerState<LiveChatScreen> createState() => _LiveChatScreenState();
}

class _LiveChatScreenState extends ConsumerState<LiveChatScreen> {
  final _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final List<ChatMessageModel> _chatMessages = [];
  Timer? _poll;
  bool _sending = false;

  late bool _isHostChat;
  late String _title;
  late String _subtitle;

  @override
  void initState() {
    super.initState();
    // There is no customer-to-host messaging API; every conversation here is with Velix support
    // (answered from the admin support inbox), who relay to the host when needed.
    _isHostChat = widget.extra?['isHost'] == true;
    final carName = widget.extra?['carName'] as String?;
    _title = 'Velix Support';
    _subtitle = _isHostChat && carName != null
        ? 'About $carName -- we\'ll relay to your host'
        : 'We usually reply within a few hours';
    _load();
    _poll = Timer.periodic(const Duration(seconds: 15), (_) => _load());
  }

  @override
  void dispose() {
    _poll?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    final user = ref.read(userAuthProvider).user;
    if (user == null) return;
    try {
      final messages = await ref.read(supportRepositoryProvider).getSupportChat(currentUserId: user.id);
      if (!mounted) return;
      final grew = messages.length != _chatMessages.length;
      setState(() => _chatMessages
        ..clear()
        ..addAll(messages));
      if (grew) _scrollToBottom();
    } catch (_) {
      // Keep showing what we have; the next poll retries.
    }
  }

  Future<void> _sendMessage() async {
    final text = _messageController.text.trim();
    if (text.isEmpty || _sending) return;
    setState(() => _sending = true);
    try {
      await ref.read(supportRepositoryProvider).sendSupportMessage(text);
      _messageController.clear();
      await _load();
    } catch (e) {
      if (mounted) VelixToast.showError(context, ApiClient.parseErrorMessage(e));
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final messages = _chatMessages;
    return Scaffold(
      appBar: VelixTopBar(
        title: _title,
        onBack: () => context.canPop() ? context.pop() : context.go(AppRoutes.helpSupport),
      ),
      body: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
            child: Text(_subtitle,
                textAlign: TextAlign.center, style: text.bodySmall!.copyWith(color: scheme.onSurfaceVariant)),
          ),
          Divider(height: 1, color: scheme.outlineVariant),
          Expanded(
            child: messages.isEmpty
                ? const Center(
                    child: VelixStatePanel(
                      icon: Icons.chat_bubble_outline_rounded,
                      title: 'Ask us anything',
                      message:
                          'A Velix team member answers here. Include your booking number if it\'s about a booking.',
                    ),
                  )
                : ListView.builder(
                    controller: _scrollController,
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
                    itemCount: messages.length,
                    itemBuilder: (_, i) {
                      final m = messages[i];
                      final mine = m.isUser;
                      final time =
                          '${m.timestamp.hour.toString().padLeft(2, '0')}:${m.timestamp.minute.toString().padLeft(2, '0')}';
                      return Align(
                        alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
                        child: Container(
                          constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * 0.78),
                          margin: const EdgeInsets.only(bottom: 10),
                          padding: const EdgeInsets.fromLTRB(14, 10, 14, 8),
                          decoration: BoxDecoration(
                            color: mine ? scheme.primary : scheme.surfaceContainerLowest,
                            border: mine ? null : Border.all(color: scheme.outlineVariant),
                            borderRadius: BorderRadius.only(
                              topLeft: const Radius.circular(VelixRadius.card),
                              topRight: const Radius.circular(VelixRadius.card),
                              bottomLeft: Radius.circular(mine ? VelixRadius.card : 4),
                              bottomRight: Radius.circular(mine ? 4 : VelixRadius.card),
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (!mine)
                                Padding(
                                  padding: const EdgeInsets.only(bottom: 2),
                                  child: Text(m.senderName.isEmpty ? 'Velix support' : m.senderName,
                                      style: text.labelMedium!.copyWith(color: scheme.secondary)),
                                ),
                              Text(m.text,
                                  style: text.bodyMedium!.copyWith(color: mine ? scheme.onPrimary : scheme.onSurface)),
                              const SizedBox(height: 4),
                              Align(
                                alignment: Alignment.centerRight,
                                child: VelixNum(
                                  time,
                                  style: text.labelSmall!.copyWith(
                                      color: mine ? scheme.onPrimary.withValues(alpha: 0.7) : scheme.onSurfaceVariant),
                                  weight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
          Container(
            padding: EdgeInsets.fromLTRB(12, 8, 8, 8 + MediaQuery.paddingOf(context).bottom),
            decoration:
                BoxDecoration(color: scheme.surface, border: Border(top: BorderSide(color: scheme.outlineVariant))),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _messageController,
                    minLines: 1,
                    maxLines: 4,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: const InputDecoration(hintText: 'Write a message'),
                    onSubmitted: (_) => _sendMessage(),
                  ),
                ),
                const SizedBox(width: 4),
                IconButton.filled(
                  tooltip: 'Send',
                  onPressed: _sending ? null : _sendMessage,
                  style: IconButton.styleFrom(
                    fixedSize: const Size(48, 48),
                    backgroundColor: scheme.primary,
                    foregroundColor: scheme.onPrimary,
                  ),
                  icon: _sending
                      ? SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2, color: scheme.onPrimary))
                      : const Icon(Icons.send_rounded, size: 20),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
