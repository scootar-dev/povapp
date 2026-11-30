import 'package:flutter/material.dart';

import '../data/faq_repository.dart';
import '../services/faq_matcher.dart';

class ChatMessage {
  final bool isBot;
  final String text;

  const ChatMessage(this.isBot, this.text);
}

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
    final overlay = widget.navigatorKey.currentState?.overlay;
    if (overlay == null || _entry != null) return;
    _entry = OverlayEntry(
      builder: (context) {
        final bottom = MediaQuery.of(context).padding.bottom + 16;
        return Positioned(
          right: 16,
          bottom: bottom,
          child: FloatingActionButton(
            onPressed: () => _open(context),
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

  void _open(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const ChatBotPanel(),
    );
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

class ChatBotPanel extends StatefulWidget {
  const ChatBotPanel({super.key});

  @override
  State<ChatBotPanel> createState() => _ChatBotPanelState();
}

class _ChatBotPanelState extends State<ChatBotPanel> {
  final _messages = <ChatMessage>[
    const ChatMessage(true, FaqRepository.greeting),
  ];
  final _controller = TextEditingController();
  final _scrollController = ScrollController();

  @override
  void dispose() {
    _controller.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollController.hasClients) return;
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOut,
      );
    });
  }

  void _send([String? preset]) {
    final text = (preset ?? _controller.text).trim();
    if (text.isEmpty) return;
    setState(() {
      _messages.add(ChatMessage(false, text));
      _messages.add(ChatMessage(true, FaqMatcher.answer(text)));
    });
    _controller.clear();
    _scrollToBottom();
  }

  void _reset() {
    setState(() {
      _messages.clear();
      _messages.add(const ChatMessage(true, FaqRepository.greeting));
    });
    _scrollToBottom();
  }

  @override
  Widget build(BuildContext context) {
    final inbox = MediaQuery.of(context).viewInsets.bottom;
    return Padding(
      padding: EdgeInsets.only(bottom: inbox),
      child: Container(
        height: MediaQuery.of(context).size.height * 0.75,
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: SafeArea(
          top: false,
          child: Column(
            children: [
              Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(top: 10),
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              Row(
                children: [
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 16),
                    child: Icon(Icons.smart_toy, color: Color(0xFF6A1FB8)),
                  ),
                  const Expanded(
                    child: Text(
                      'Asisten POV Studio',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Hapus percakapan',
                    icon: const Icon(Icons.refresh),
                    onPressed: _reset,
                  ),
                  IconButton(
                    tooltip: 'Tutup',
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
              const Divider(height: 1),
              Expanded(
                child: ListView.builder(
                  controller: _scrollController,
                  padding: const EdgeInsets.all(12),
                  itemCount: _messages.length,
                  itemBuilder: (context, index) {
                    final message = _messages[index];
                    final alignment = message.isBot
                        ? Alignment.centerLeft
                        : Alignment.centerRight;
                    final color = message.isBot
                        ? Colors.grey.shade100
                        : const Color(0xFF6A1FB8);
                    final foreground =
                        message.isBot ? Colors.black87 : Colors.white;
                    return Align(
                      alignment: alignment,
                      child: Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        constraints: BoxConstraints(
                          maxWidth: MediaQuery.of(context).size.width * 0.78,
                        ),
                        decoration: BoxDecoration(
                          color: color,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Text(
                          message.text,
                          style: TextStyle(color: foreground, fontSize: 13),
                        ),
                      ),
                    );
                  },
                ),
              ),
              SizedBox(
                height: 42,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  children: FaqRepository.quickPrompts
                      .map(
                        (prompt) => Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ActionChip(
                            label: Text(
                              prompt,
                              style: const TextStyle(fontSize: 11),
                            ),
                            onPressed: () => _send(prompt),
                          ),
                        ),
                      )
                      .toList(),
                ),
              ),
              const SizedBox(height: 8),
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _controller,
                        minLines: 1,
                        maxLines: 3,
                        decoration: const InputDecoration(
                          hintText: 'Tanya sesuatu...',
                          border: OutlineInputBorder(),
                          isDense: true,
                        ),
                        onSubmitted: (_) => _send(),
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton.filled(
                      tooltip: 'Kirim',
                      icon: const Icon(Icons.send),
                      onPressed: () => _send(),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
