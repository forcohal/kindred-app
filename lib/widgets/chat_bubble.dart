import 'package:flutter/material.dart';
import '../core/theme.dart';

class ChatBubble extends StatelessWidget {
  final String text;
  final bool isSent;
  final DateTime timestamp;
  final bool showTime;

  const ChatBubble({
    super.key,
    required this.text,
    required this.isSent,
    required this.timestamp,
    this.showTime = false,
  });

  @override
  Widget build(BuildContext context) {
    final time =
        '${timestamp.hour.toString().padLeft(2, '0')}:${timestamp.minute.toString().padLeft(2, '0')}';

    return Align(
      alignment: isSent ? Alignment.centerRight : Alignment.centerLeft,
      child: Column(
        crossAxisAlignment:
            isSent ? CrossAxisAlignment.end : CrossAxisAlignment.start,
        children: [
          Container(
            constraints: BoxConstraints(
              maxWidth: MediaQuery.of(context).size.width * 0.72,
            ),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: isSent ? KindredTheme.bubbleSent : KindredTheme.bubbleReceived,
              borderRadius: BorderRadius.only(
                topLeft: const Radius.circular(18),
                topRight: const Radius.circular(18),
                bottomLeft: Radius.circular(isSent ? 18 : 4),
                bottomRight: Radius.circular(isSent ? 4 : 18),
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.04),
                  blurRadius: 4,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Text(
              text,
              style: TextStyle(
                fontSize: 15,
                color: isSent ? Colors.white : KindredTheme.textPrimary,
                height: 1.4,
              ),
            ),
          ),
          if (showTime)
            Padding(
              padding: const EdgeInsets.only(top: 2, left: 4, right: 4),
              child: Text(
                time,
                style: const TextStyle(
                  fontSize: 10,
                  color: KindredTheme.textHint,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
