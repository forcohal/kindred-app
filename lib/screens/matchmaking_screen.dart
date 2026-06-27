import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../core/theme.dart';
import '../providers/app_providers.dart';
import '../providers/socket_provider.dart';

class MatchmakingScreen extends ConsumerStatefulWidget {
  const MatchmakingScreen({super.key});

  @override
  ConsumerState<MatchmakingScreen> createState() => _MatchmakingScreenState();
}

class _MatchmakingScreenState extends ConsumerState<MatchmakingScreen>
    with TickerProviderStateMixin {
  late AnimationController _pulseController;
  StreamSubscription? _eventSub;

  String _message = 'Looking for someone...';
  bool _showNoOne = false;
  int _onlineCount = 0; // Fix 3

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);

    WidgetsBinding.instance.addPostFrameCallback((_) => _startSearch());
  }

  @override
  void dispose() {
    _pulseController.dispose();
    _eventSub?.cancel();
    super.dispose();
  }

  Future<void> _startSearch() async {
    final socketService = ref.read(socketServiceProvider);
    socketService.connect();

    final deviceId = await ref.read(deviceIdProvider.future);
    final profile = ref.read(userProfileProvider);

    // Listen to events
    _eventSub = socketService.eventStream.listen((event) {
      if (!mounted) return;
      final name = event['event'] as String;
      final data = event['data'] as Map<String, dynamic>;

      if (name == 'match_found') {
        _pulseController.stop();
        context.pushReplacement('/chat', extra: {
          'sessionId': data['sessionId'],
          'partnerProfile': data['partnerProfile'],
        });
      } else if (name == 'wait_message') {
        final type = data['type'] as String?;
        setState(() {
          if (type == '30s') {
            _message =
                "People are already engaged with each other rn, don't worry you'll find your person soon 🌙";
          } else if (type == '2min') {
            _showNoOne = true;
          }
        });
      } else if (name == 'queue_timeout') {
        setState(() {
          _showNoOne = true;
        });
      } else if (name == 'banned') {
        _showBanDialog(data);
      } else if (name == 'online_count') {
        // Fix 3: update live counter
        setState(() => _onlineCount = (data['count'] as int?) ?? 0);
      }
    });

    socketService.emit('join_queue', {
      'deviceId': deviceId,
      'profile': profile.toJson(),
    });
  }

  void _showBanDialog(Map<String, dynamic> data) {
    final permanent = data['permanent'] == true;
    final String msg = permanent
        ? 'You have been permanently banned for violating community guidelines.'
        : 'You have been temporarily banned. Try again after 24 hours.';

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        title: const Text('Account Banned'),
        content: Text(msg),
        actions: [
          ElevatedButton(
            onPressed: () {
              Navigator.of(ctx).pop();
              context.go('/home');
            },
            child: const Text('Go Back'),
          ),
        ],
      ),
    );
  }

  void _cancelSearch() {
    final socketService = ref.read(socketServiceProvider);
    ref.read(deviceIdProvider.future).then((deviceId) {
      socketService.emit('leave_queue', {'deviceId': deviceId});
    });
    context.go('/home');
  }

  void _keepTrying() {
    setState(() {
      _showNoOne = false;
      _message = 'Looking for someone...';
    });
    _startSearch();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: KindredTheme.background,
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: const Text('Finding Match'),
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: _showNoOne ? _buildNoOneUI() : _buildSearchingUI(),
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
          child: OutlinedButton(
            onPressed: _cancelSearch,
            child: const Text('Cancel Search'),
          ),
        ),
      ),
    );
  }

  Widget _buildSearchingUI() {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        // Animated pulse circles
        SizedBox(
          width: 160,
          height: 160,
          child: AnimatedBuilder(
            animation: _pulseController,
            builder: (context, child) {
              return Stack(
                alignment: Alignment.center,
                children: [
                  Container(
                    width: 160 * _pulseController.value,
                    height: 160 * _pulseController.value,
                    decoration: BoxDecoration(
                      color: KindredTheme.primary.withValues(alpha: 0.05),
                      shape: BoxShape.circle,
                    ),
                  ),
                  Container(
                    width: 120 * _pulseController.value,
                    height: 120 * _pulseController.value,
                    decoration: BoxDecoration(
                      color: KindredTheme.primary.withValues(alpha: 0.1),
                      shape: BoxShape.circle,
                    ),
                  ),
                  Container(
                    width: 80,
                    height: 80,
                    decoration: BoxDecoration(
                      color: KindredTheme.primary,
                      shape: BoxShape.circle,
                      boxShadow: KindredTheme.buttonShadow,
                    ),
                    child: const Icon(
                      Icons.people_alt_rounded,
                      color: Colors.white,
                      size: 36,
                    ),
                  ),
                ],
              );
            },
          ),
        ),
        const SizedBox(height: 40),
        Text(
          _message,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 16,
            color: KindredTheme.textSecondary,
            height: 1.6,
          ),
        ).animate(key: ValueKey(_message)).fadeIn(duration: 400.ms),
        const SizedBox(height: 16),
        const SizedBox(
          width: 24,
          height: 24,
          child: CircularProgressIndicator(
            strokeWidth: 2.5,
            color: KindredTheme.primary,
          ),
        ),
        // Bug 3 fix: Always show online counter (never hide it)
        const SizedBox(height: 24),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          decoration: BoxDecoration(
            color: KindredTheme.primaryLight,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: KindredTheme.primary.withValues(alpha: 0.3)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 7,
                height: 7,
                decoration: const BoxDecoration(
                  color: Color(0xFF22C55E),
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 6),
              Text(
                '$_onlineCount ${_onlineCount == 1 ? 'person' : 'people'} online right now',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: KindredTheme.primary,
                ),
              ),
            ],
          ),
        ).animate().fadeIn(duration: 400.ms),
      ],
    );
  }

  Widget _buildNoOneUI() {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const Text('😔', style: TextStyle(fontSize: 64))
            .animate()
            .fadeIn(duration: 400.ms)
            .scale(begin: const Offset(0.7, 0.7)),
        const SizedBox(height: 24),
        const Text(
          'No one available\nright now',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w700,
            color: KindredTheme.textPrimary,
          ),
        )
            .animate(delay: 200.ms)
            .fadeIn(duration: 400.ms),
        const SizedBox(height: 12),
        const Text(
          'The community is quiet right now.\nTry again soon!',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 15,
            color: KindredTheme.textSecondary,
            height: 1.6,
          ),
        )
            .animate(delay: 300.ms)
            .fadeIn(duration: 400.ms),
        const SizedBox(height: 36),
        ElevatedButton(
          onPressed: _keepTrying,
          child: const Text('Keep Trying'),
        )
            .animate(delay: 400.ms)
            .fadeIn(duration: 400.ms),
        const SizedBox(height: 12),
        OutlinedButton(
          onPressed: _cancelSearch,
          child: const Text('Try Later'),
        )
            .animate(delay: 500.ms)
            .fadeIn(duration: 400.ms),
      ],
    );
  }
}
