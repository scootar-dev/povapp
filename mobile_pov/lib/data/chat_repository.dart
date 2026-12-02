import '../models/chat_message.dart';
import '../services/faq_matcher.dart';
import 'faq_repository.dart';

class ChatReply {
  const ChatReply({
    required this.userMessage,
    required this.assistantMessage,
    required this.needsAdmin,
  });

  final ChatMessage userMessage;
  final ChatMessage assistantMessage;
  final bool needsAdmin;
}

abstract class ChatRepository {
  Future<List<ChatMessage>> load();

  Future<ChatReply> send(String text, {required String clientMessageId});

  Future<void> clear();
}

class OfflineChatRepository implements ChatRepository {
  final List<ChatMessage> _messages = <ChatMessage>[];
  int _sequence = 0;

  OfflineChatRepository() {
    _resetMessages();
  }

  void _resetMessages() {
    _messages
      ..clear()
      ..add(
        ChatMessage(
          id: 'welcome',
          role: ChatRole.assistant,
          text: FaqRepository.greeting,
          createdAt: DateTime.now(),
        ),
      );
  }

  @override
  Future<List<ChatMessage>> load() async =>
      List<ChatMessage>.unmodifiable(_messages);

  @override
  Future<ChatReply> send(String text, {required String clientMessageId}) async {
    await Future<void>.delayed(const Duration(milliseconds: 450));
    final now = DateTime.now();
    final userMessage = ChatMessage(
      id: clientMessageId,
      role: ChatRole.user,
      text: text,
      createdAt: now,
    );
    final answer = FaqMatcher.answer(text);
    final assistantMessage = ChatMessage(
      id: 'assistant-${_sequence++}',
      role: ChatRole.assistant,
      text: answer,
      createdAt: now,
    );
    _messages.add(userMessage);
    _messages.add(assistantMessage);
    return ChatReply(
      userMessage: userMessage,
      assistantMessage: assistantMessage,
      needsAdmin: answer == FaqRepository.fallback,
    );
  }

  @override
  Future<void> clear() async {
    _sequence = 0;
    _resetMessages();
  }
}
