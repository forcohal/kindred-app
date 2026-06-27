import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../core/theme.dart';
import '../core/constants.dart';
import '../providers/app_providers.dart';
import '../providers/socket_provider.dart';
import '../widgets/chat_bubble.dart';
import '../widgets/reputation_card.dart';
import '../widgets/vibe_indicator.dart';

class ChatMessage {
  final String id;
  final String text;
  final bool isSent;
  final DateTime timestamp;
  ChatMessage({required this.id, required this.text, required this.isSent, required this.timestamp});
}

class ChatScreen extends ConsumerStatefulWidget {
  final String sessionId;
  final Map<String, dynamic> partnerProfile;
  const ChatScreen({super.key, required this.sessionId, required this.partnerProfile});

  @override
  ConsumerState<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends ConsumerState<ChatScreen> {
  final _textController = TextEditingController();
  final _scrollController = ScrollController();
  final List<ChatMessage> _messages = [];
  StreamSubscription? _messageSub;
  StreamSubscription? _eventSub;
  bool _partnerTyping = false;
  Timer? _typingTimer;
  bool _isPartnerInfoExpanded = false;
  // Partner left state
  bool _partnerLeft = false;
  int _deleteCountdownSeconds = 300;
  Timer? _deleteTimer;
  int? _myRating;
  // Mutable partner profile (updated on report_result)
  late Map<String, dynamic> _partnerProfile;

  @override
  void initState() {
    super.initState();
    _partnerProfile = Map<String, dynamic>.from(widget.partnerProfile);
    _subscribeToSocket();
  }

  @override
  void dispose() {
    _textController.dispose();
    _scrollController.dispose();
    _messageSub?.cancel();
    _eventSub?.cancel();
    _typingTimer?.cancel();
    _deleteTimer?.cancel();
    super.dispose();
  }

  void _subscribeToSocket() {
    final socketService = ref.read(socketServiceProvider);

    _messageSub = socketService.messageStream.listen((data) {
      if (!mounted) return;
      final senderDeviceId = data['senderDeviceId'] as String?;
      ref.read(deviceIdProvider.future).then((myDeviceId) {
        if (!mounted) return;
        setState(() {
          _messages.add(ChatMessage(
            id: data['msgId'] ?? DateTime.now().toString(),
            text: data['text'] ?? '',
            isSent: senderDeviceId == myDeviceId,
            timestamp: DateTime.fromMillisecondsSinceEpoch(data['timestamp'] ?? DateTime.now().millisecondsSinceEpoch),
          ));
        });
        _scrollToBottom();
      });
    });

    _eventSub = socketService.eventStream.listen((event) {
      if (!mounted) return;
      final name = event['event'] as String;
      final data = event['data'] as Map<String, dynamic>;

      switch (name) {
        case 'partner_typing':
          setState(() => _partnerTyping = true);
          _typingTimer?.cancel();
          _typingTimer = Timer(const Duration(seconds: 3), () {
            if (mounted) setState(() => _partnerTyping = false);
          });
          break;
        case 'partner_left':
          final deleteAt = data['deleteAt'] as int?;
          final secondsLeft = deleteAt != null
              ? ((deleteAt - DateTime.now().millisecondsSinceEpoch) / 1000).round().clamp(0, 300)
              : 300;
          setState(() {
            _partnerLeft = true;
            _deleteCountdownSeconds = secondsLeft;
          });
          _startDeleteCountdown();
          break;
        case 'partner_disconnected':
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Partner lost connection...'), duration: Duration(seconds: 3)),
          );
          break;
        case 'partner_reconnected':
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Partner reconnected!'), duration: Duration(seconds: 2)),
          );
          break;
        case 'session_ended':
          context.go('/home');
          break;
        case 'report_result':
          // Change 4: update partner info card with fresh reports
          final updatedReports = data['updatedReports'];
          if (updatedReports != null && mounted) {
            setState(() {
              _partnerProfile = {
                ..._partnerProfile,
                'recentReports': updatedReports,
              };
            });
          }
          break;
        case 'banned':
          _showBanDialog(data);
          break;
      }
    });
  }

  void _startDeleteCountdown() {
    _deleteTimer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) { t.cancel(); return; }
      setState(() => _deleteCountdownSeconds--);
      if (_deleteCountdownSeconds <= 0) {
        t.cancel();
        context.go('/home');
      }
    });
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _sendMessage() async {
    final text = _textController.text.trim();
    if (text.isEmpty) return;
    _textController.clear();
    final deviceId = await ref.read(deviceIdProvider.future);
    ref.read(socketServiceProvider).emit('send_message', {
      'sessionId': widget.sessionId,
      'text': text,
      'senderDeviceId': deviceId,
    });
  }

  Future<void> _sendTyping() async {
    final deviceId = await ref.read(deviceIdProvider.future);
    ref.read(socketServiceProvider).emit('typing', {
      'sessionId': widget.sessionId,
      'deviceId': deviceId,
    });
  }

  void _showBanDialog(Map<String, dynamic> data) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        title: const Text('Account Banned'),
        content: Text(data['permanent'] == true
            ? 'You have been permanently banned.'
            : 'You have been temporarily banned for 24 hours.'),
        actions: [
          ElevatedButton(
            onPressed: () { Navigator.of(ctx).pop(); context.go('/home'); },
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  void _showMenuSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _ChatMenuSheet(
        onRate: () { Navigator.of(ctx).pop(); _showRatingSheet(); },
        onReport: () { Navigator.of(ctx).pop(); _showReportSheet(); },
        onBlock: () { Navigator.of(ctx).pop(); _blockPartner(); },
        onFindNext: () { Navigator.of(ctx).pop(); _findNext(); },
        onEndChat: () { Navigator.of(ctx).pop(); _endChat(); },
      ),
    );
  }

  void _showRatingSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _RatingSheet(
        currentRating: _myRating,
        onRate: (rating) async {
          Navigator.of(ctx).pop();
          setState(() => _myRating = rating);
          final deviceId = await ref.read(deviceIdProvider.future);
          ref.read(socketServiceProvider).emit('rate_partner', {
            'sessionId': widget.sessionId,
            'rating': rating,
            'raterDeviceId': deviceId,
          });
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('Rating saved: $rating ⭐')),
            );
          }
        },
      ),
    );
  }

  void _showReportSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _ReportSheet(
        onReport: (category) async {
          Navigator.of(ctx).pop();
          final deviceId = await ref.read(deviceIdProvider.future);
          ref.read(socketServiceProvider).emit('report_partner', {
            'sessionId': widget.sessionId,
            'category': category,
            'reporterDeviceId': deviceId,
          });
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Report submitted')),
            );
          }
        },
      ),
    );
  }

  Future<void> _blockPartner() async {
    final deviceId = await ref.read(deviceIdProvider.future);
    ref.read(socketServiceProvider).emit('block_partner', {
      'sessionId': widget.sessionId,
      'blockerDeviceId': deviceId,
    });
    _endChat();
  }

  Future<void> _findNext() async {
    final deviceId = await ref.read(deviceIdProvider.future);
    ref.read(socketServiceProvider).emit('find_next', {
      'sessionId': widget.sessionId,
      'deviceId': deviceId,
    });
    if (mounted) context.pushReplacement('/searching');
  }

  Future<void> _endChat() async {
    final deviceId = await ref.read(deviceIdProvider.future);
    ref.read(socketServiceProvider).emit('end_chat', {
      'sessionId': widget.sessionId,
      'deviceId': deviceId,
    });
    if (mounted) context.go('/home');
  }

  String get _countdownDisplay {
    final m = (_deleteCountdownSeconds ~/ 60).toString().padLeft(1, '0');
    final s = (_deleteCountdownSeconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    final isBot = _partnerProfile['isBot'] == true;
    final vibe = VibeIndicator.fromString(_partnerProfile['vibe'] as String?);
    final ratingAvg = _partnerProfile['ratingAvg'];
    final ratingCount = (_partnerProfile['ratingCount'] as int?) ?? 0;

    return Scaffold(
      backgroundColor: KindredTheme.background,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: _endChat,
        ),
        title: GestureDetector(
          onTap: () => setState(() => _isPartnerInfoExpanded = !_isPartnerInfoExpanded),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  VibeIndicator(vibe: vibe, size: 10, showLabel: false),
                  const SizedBox(width: 6),
                  // Fix 4: show TestBot name for bot sessions
                  Text(
                    isBot ? '🤖 TestBot' : 'Stranger',
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                  ),
                  if (!isBot) ...[
                    const SizedBox(width: 4),
                    Icon(
                      _isPartnerInfoExpanded ? Icons.expand_less : Icons.expand_more,
                      size: 16, color: KindredTheme.textSecondary,
                    ),
                  ],
                ],
              ),
              if (isBot)
                const Text(
                  'Developer Test Bot',
                  style: TextStyle(fontSize: 11, color: KindredTheme.textHint, fontStyle: FontStyle.italic),
                )
              else if (ratingCount >= 1)
                Row(
                  children: [
                    const Icon(Icons.star_rounded, color: Color(0xFFF39C12), size: 12),
                    const SizedBox(width: 2),
                    Text('$ratingAvg ($ratingCount)',
                        style: const TextStyle(fontSize: 11, color: KindredTheme.textSecondary)),
                  ],
                )
              else
                const Text('New User',
                    style: TextStyle(fontSize: 11, color: KindredTheme.textHint,
                        fontStyle: FontStyle.italic)),
            ],
          ),
        ),
        actions: const [],
      ),
      body: Column(
        children: [
          // Fix 4: Bot warning banner
          if (isBot)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              color: const Color(0xFFFFF3CD),
              child: const Row(
                children: [
                  Text('⚠️', style: TextStyle(fontSize: 16)),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'You are chatting with a test bot — not a real user',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: Color(0xFF856404),
                      ),
                    ),
                  ),
                ],
              ),
            ).animate().fadeIn(duration: 300.ms),

          // Partner info panel (not shown for bot)
          if (_isPartnerInfoExpanded && !isBot)
            PartnerInfoCard(partnerProfile: _partnerProfile)
                .animate().fadeIn(duration: 200.ms).slideY(begin: -0.1, end: 0),

          // Partner left banner
          if (_partnerLeft)
            _PartnerLeftBanner(
              countdown: _countdownDisplay,
              onRate: _showRatingSheet,
              onReport: _showReportSheet,
              onFindNext: _findNext,
            ).animate().fadeIn(duration: 300.ms),

          // Messages
          Expanded(
            child: ListView.builder(
              controller: _scrollController,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              // +1 for the sticky partner info card at the top (index 0)
              itemCount: 1 + _messages.length + (_partnerTyping ? 1 : 0),
              itemBuilder: (ctx, i) {
                // index 0 = pinned partner info card
                if (i == 0) {
                  if (isBot) return const SizedBox.shrink();
                  return _ChatPartnerInfoCard(partnerProfile: _partnerProfile);
                }
                final msgIndex = i - 1;
                if (_partnerTyping && msgIndex == _messages.length) {
                  return const Padding(
                    padding: EdgeInsets.only(bottom: 8),
                    child: _TypingIndicator(),
                  );
                }
                final msg = _messages[msgIndex];
                final showTime = msgIndex == _messages.length - 1 ||
                    (_messages[msgIndex + 1].timestamp.difference(msg.timestamp).inMinutes > 5);
                return Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: ChatBubble(
                    text: msg.text,
                    isSent: msg.isSent,
                    timestamp: msg.timestamp,
                    showTime: showTime,
                  ).animate().fadeIn(duration: 200.ms).slideY(begin: 0.1, end: 0),
                );
              },
            ),
          ),

          // Input area
          if (!_partnerLeft) _ChatInputBar(
            controller: _textController,
            onSend: _sendMessage,
            onTyping: _sendTyping,
            onMenuTap: _showMenuSheet,
          ),
        ],
      ),
    );
  }

  Map<String, dynamic> get partnerProfile => _partnerProfile;
}

// ─── Widgets ──────────────────────────────────────────────────────────────────

class _ChatInputBar extends StatelessWidget {
  final TextEditingController controller;
  final VoidCallback onSend;
  final VoidCallback onTyping;
  final VoidCallback onMenuTap;

  const _ChatInputBar({
    required this.controller,
    required this.onSend,
    required this.onTyping,
    required this.onMenuTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.fromLTRB(8, 8, 8, MediaQuery.of(context).padding.bottom + 8),
      decoration: const BoxDecoration(
        color: KindredTheme.background,
        border: Border(top: BorderSide(color: KindredTheme.divider)),
      ),
      child: Row(
        children: [
          IconButton(
            icon: const Icon(Icons.more_vert_rounded, color: KindredTheme.primary, size: 28),
            onPressed: onMenuTap,
          ),
          Expanded(
            child: TextField(
              controller: controller,
              onChanged: (_) => onTyping(),
              textCapitalization: TextCapitalization.sentences,
              maxLines: 4,
              minLines: 1,
              decoration: InputDecoration(
                hintText: 'Message...',
                filled: true,
                fillColor: KindredTheme.surface,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(22),
                  borderSide: BorderSide.none,
                ),
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              ),
              onSubmitted: (_) => onSend(),
            ),
          ),
          const SizedBox(width: 6),
          GestureDetector(
            onTap: onSend,
            child: Container(
              width: 44, height: 44,
              decoration: BoxDecoration(
                color: KindredTheme.primary,
                shape: BoxShape.circle,
                boxShadow: KindredTheme.buttonShadow,
              ),
              child: const Icon(Icons.send_rounded, color: Colors.white, size: 20),
            ),
          ),
        ],
      ),
    );
  }
}

class _TypingIndicator extends StatelessWidget {
  const _TypingIndicator();

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: KindredTheme.bubbleReceived,
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(18),
            topRight: Radius.circular(18),
            bottomLeft: Radius.circular(4),
            bottomRight: Radius.circular(18),
          ),
        ),
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _Dot(delay: 0),
            SizedBox(width: 4),
            _Dot(delay: 200),
            SizedBox(width: 4),
            _Dot(delay: 400),
          ],
        ),
      ),
    );
  }
}

class _Dot extends StatelessWidget {
  final int delay;
  const _Dot({required this.delay});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 8, height: 8,
      decoration: const BoxDecoration(
        color: KindredTheme.textSecondary,
        shape: BoxShape.circle,
      ),
    )
        .animate(onPlay: (c) => c.repeat(reverse: true))
        .moveY(
          begin: 0, end: -4,
          delay: Duration(milliseconds: delay),
          duration: const Duration(milliseconds: 400),
          curve: Curves.easeInOut,
        );
  }
}

class _PartnerLeftBanner extends StatelessWidget {
  final String countdown;
  final VoidCallback onRate;
  final VoidCallback onReport;
  final VoidCallback onFindNext;

  const _PartnerLeftBanner({
    required this.countdown,
    required this.onRate,
    required this.onReport,
    required this.onFindNext,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: KindredTheme.surface,
        border: const Border(bottom: BorderSide(color: KindredTheme.divider)),
      ),
      child: Column(
        children: [
          const Text(
            'Partner has left the conversation.',
            style: TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
          ),
          const SizedBox(height: 4),
          Text(
            'This chat will be deleted in $countdown',
            style: const TextStyle(color: KindredTheme.textSecondary, fontSize: 13),
          ),
          const SizedBox(height: 12),
          const Text(
            'How was your experience?',
            style: TextStyle(fontSize: 13, color: KindredTheme.textSecondary),
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              OutlinedButton(
                onPressed: onRate,
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(0, 36),
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                ),
                child: const Text('Rate'),
              ),
              const SizedBox(width: 8),
              OutlinedButton(
                onPressed: onReport,
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(0, 36),
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  foregroundColor: KindredTheme.error,
                  side: const BorderSide(color: KindredTheme.error),
                ),
                child: const Text('Report'),
              ),
              const SizedBox(width: 8),
              ElevatedButton(
                onPressed: onFindNext,
                style: ElevatedButton.styleFrom(
                  minimumSize: const Size(0, 36),
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                ),
                child: const Text('Find Next'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ChatMenuSheet extends StatelessWidget {
  final VoidCallback onRate;
  final VoidCallback onReport;
  final VoidCallback onBlock;
  final VoidCallback onFindNext;
  final VoidCallback onEndChat;

  const _ChatMenuSheet({
    required this.onRate,
    required this.onReport,
    required this.onBlock,
    required this.onFindNext,
    required this.onEndChat,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: KindredTheme.background,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            margin: const EdgeInsets.only(top: 12, bottom: 8),
            width: 40, height: 4,
            decoration: BoxDecoration(
              color: KindredTheme.divider,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          _MenuItem(icon: Icons.star_outline_rounded, label: 'Rate', color: const Color(0xFFF39C12), onTap: onRate),
          _MenuItem(icon: Icons.flag_outlined, label: 'Report', color: KindredTheme.error, onTap: onReport),
          _MenuItem(icon: Icons.block_rounded, label: 'Block', color: KindredTheme.textSecondary, onTap: onBlock),
          const Divider(height: 1, indent: 16, endIndent: 16),
          _MenuItem(icon: Icons.skip_next_rounded, label: 'Find Next Person', color: KindredTheme.primary, onTap: onFindNext),
          _MenuItem(icon: Icons.exit_to_app_rounded, label: 'End Chat', color: KindredTheme.textPrimary, onTap: onEndChat),
          SizedBox(height: MediaQuery.of(context).padding.bottom + 12),
        ],
      ),
    );
  }
}

class _MenuItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _MenuItem({required this.icon, required this.label, required this.color, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        child: Row(
          children: [
            Icon(icon, color: color, size: 22),
            const SizedBox(width: 14),
            Text(label, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500, color: color)),
          ],
        ),
      ),
    );
  }
}

// ─── Chat Partner Info Card (pinned at top of message list) ──────────────────

class _ChatPartnerInfoCard extends StatelessWidget {
  final Map<String, dynamic> partnerProfile;

  const _ChatPartnerInfoCard({required this.partnerProfile});

  @override
  Widget build(BuildContext context) {
    final ratingAvg = partnerProfile['ratingAvg'];
    final ratingCount = (partnerProfile['ratingCount'] as int?) ?? 0;
    final recentReports = (partnerProfile['recentReports'] as List?)
            ?.map((e) => Map<String, dynamic>.from(e as Map))
            .toList() ??
        [];
    final aboutTags = List<String>.from(partnerProfile['aboutTags'] ?? []);
    final interestTags = List<String>.from(partnerProfile['interestTags'] ?? []);
    final lookingForTags = List<String>.from(partnerProfile['lookingForTags'] ?? []);

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: KindredTheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: KindredTheme.divider),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          // Title row
          Row(
            children: [
              const Icon(Icons.info_outline_rounded, size: 14, color: KindredTheme.textHint),
              const SizedBox(width: 6),
              const Text(
                'About your match',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: KindredTheme.textHint,
                  letterSpacing: 0.5,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),

          // Rating row
          Row(
            children: [
              const Text('⭐ ', style: TextStyle(fontSize: 15)),
              if (ratingCount >= 1)
                Text(
                  '$ratingAvg ($ratingCount ${ratingCount == 1 ? 'rating' : 'ratings'})',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: KindredTheme.textPrimary,
                  ),
                )
              else
                const Text(
                  'New User',
                  style: TextStyle(
                    fontSize: 14,
                    fontStyle: FontStyle.italic,
                    color: KindredTheme.textHint,
                  ),
                ),
            ],
          ),

          // About section
          if (aboutTags.isNotEmpty) ...[
            const SizedBox(height: 10),
            const Text(
              'About:',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: KindredTheme.textSecondary,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              aboutTags.map((t) => '• $t').join('  '),
              style: const TextStyle(fontSize: 12, color: KindredTheme.textPrimary),
            ),
          ],

          // Interests section
          if (interestTags.isNotEmpty) ...[
            const SizedBox(height: 10),
            const Text(
              'Interests:',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: KindredTheme.textSecondary,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              interestTags.map((t) => '• $t').join('  '),
              style: const TextStyle(fontSize: 12, color: KindredTheme.textPrimary),
            ),
          ],

          // Looking For section
          if (lookingForTags.isNotEmpty) ...[
            const SizedBox(height: 10),
            const Text(
              'Looking For:',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: KindredTheme.textSecondary,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              lookingForTags.map((t) => '• $t').join('  '),
              style: const TextStyle(fontSize: 12, color: KindredTheme.textPrimary),
            ),
          ],

          // Reports section
          const SizedBox(height: 10),
          const Text(
            'Reported for:',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: KindredTheme.textSecondary,
            ),
          ),
          const SizedBox(height: 4),
          if (recentReports.isEmpty)
            const Text(
              'No recent reports',
              style: TextStyle(fontSize: 12, color: KindredTheme.textHint),
            )
          else
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: recentReports.map((r) {
                return Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Text(
                    '• ${r['category']} (${r['count']})',
                    style: const TextStyle(
                      fontSize: 12,
                      color: KindredTheme.vibeRed,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                );
              }).toList(),
            ),
        ],
      ),
    );
  }
}

class _RatingSheet extends StatefulWidget {
  final int? currentRating;
  final ValueChanged<int> onRate;

  const _RatingSheet({this.currentRating, required this.onRate});

  @override
  State<_RatingSheet> createState() => _RatingSheetState();
}

class _RatingSheetState extends State<_RatingSheet> {
  int _selected = 0;

  @override
  void initState() {
    super.initState();
    _selected = widget.currentRating ?? 0;
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.fromLTRB(20, 20, 20, MediaQuery.of(context).padding.bottom + 20),
      decoration: const BoxDecoration(
        color: KindredTheme.background,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 40, height: 4,
            decoration: BoxDecoration(
              color: KindredTheme.divider, borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 20),
          const Text('Rate this conversation',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          const Text('How was your experience?',
              style: TextStyle(color: KindredTheme.textSecondary)),
          const SizedBox(height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(5, (i) {
              final star = i + 1;
              return GestureDetector(
                onTap: () => setState(() => _selected = star),
                child: Icon(
                  star <= _selected ? Icons.star_rounded : Icons.star_outline_rounded,
                  color: const Color(0xFFF39C12),
                  size: 44,
                ).animate(target: star <= _selected ? 1 : 0)
                    .scale(begin: const Offset(0.9, 0.9), end: const Offset(1.1, 1.1)),
              );
            }),
          ),
          const SizedBox(height: 28),
          ElevatedButton(
            onPressed: _selected > 0 ? () => widget.onRate(_selected) : null,
            child: const Text('Submit Rating'),
          ),
        ],
      ),
    );
  }
}

class _ReportSheet extends StatefulWidget {
  final ValueChanged<String> onReport;
  const _ReportSheet({required this.onReport});

  @override
  State<_ReportSheet> createState() => _ReportSheetState();
}

class _ReportSheetState extends State<_ReportSheet> {
  String? _selected;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.fromLTRB(20, 20, 20, MediaQuery.of(context).padding.bottom + 20),
      decoration: const BoxDecoration(
        color: KindredTheme.background,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 40, height: 4,
              decoration: BoxDecoration(
                color: KindredTheme.divider, borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 20),
          const Center(
            child: Text('Report User',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
          ),
          const SizedBox(height: 20),
          ...kReportCategories.map((cat) {
            final isSelected = _selected == cat;
            return GestureDetector(
              onTap: () => setState(() => _selected = cat),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 150),
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: BoxDecoration(
                  color: isSelected ? KindredTheme.primaryLight : KindredTheme.surface,
                  borderRadius: KindredTheme.radiusMedium,
                  border: Border.all(
                    color: isSelected ? KindredTheme.primary : KindredTheme.divider,
                    width: 1.5,
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      isSelected ? Icons.radio_button_checked_rounded : Icons.radio_button_unchecked_rounded,
                      color: isSelected ? KindredTheme.primary : KindredTheme.textHint,
                      size: 20,
                    ),
                    const SizedBox(width: 12),
                    Text(cat,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w500,
                          color: isSelected ? KindredTheme.primary : KindredTheme.textPrimary,
                        )),
                  ],
                ),
              ),
            );
          }),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: _selected != null ? () => widget.onReport(_selected!) : null,
            style: ElevatedButton.styleFrom(backgroundColor: KindredTheme.error),
            child: const Text('Submit Report'),
          ),
        ],
      ),
    );
  }
}
