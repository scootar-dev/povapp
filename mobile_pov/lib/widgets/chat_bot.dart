import 'package:flutter/material.dart';

import '../screens/chat_screen.dart';

class ChatBotHost extends StatefulWidget {
  final GlobalKey<NavigatorState> navigatorKey;
  final Widget child;

  const ChatBotHost({
    super.key,
    required this.navigatorKey,
    required this.child,
  });

  @override
  State<ChatBotHost> createState() => _ChatBotHostState();
}

class _ChatBotHostState extends State<ChatBotHost> {
  OverlayEntry? _entry;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _attach());
  }

  @override
  void didUpdateWidget(covariant ChatBotHost oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.navigatorKey != widget.navigatorKey) {
      _detach();
      WidgetsBinding.instance.addPostFrameCallback((_) => _attach());
    }
  }

  @override
  void dispose() {
    _detach();
    super.dispose();
  }

  void _detach() {
    _entry?.remove();
    _entry = null;
  }

  void _attach() {
    if (!mounted) return;
    final overlay = widget.navigatorKey.currentState?.overlay;
    if (overlay == null || _entry != null) return;
    _entry = OverlayEntry(
      builder: (context) {
        final bottom = MediaQuery.of(context).padding.bottom + 16;
        return Positioned(
          right: 16,
          bottom: bottom,
          child: FloatingActionButton(
            onPressed: _open,
            tooltip: 'Bantuan POV Studio',
            backgroundColor: const Color(0xFF6A1FB8),
            foregroundColor: Colors.white,
            child: const Icon(Icons.chat_bubble_outline),
          ),
        );
      },
    );
    overlay.insert(_entry!);
  }

  void _open() {
    final navigator = widget.navigatorKey.currentState;
    if (navigator == null) return;
    _detach();
    navigator
        .push(
          MaterialPageRoute<void>(
            builder: (_) => const ChatScreen(),
          ),
        )
        .whenComplete(_attach);
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
