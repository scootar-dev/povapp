import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/api_chat_repository.dart';
import '../data/chat_repository.dart';
import '../data/faq_repository.dart';
import '../models/chat_message.dart';
import '../services/faq_matcher.dart';

class ChatState {
  const ChatState({
    this.messages = const <ChatMessage>[],
    this.loading = false,
    this.typing = false,
    this.offline = false,
    this.needsAdmin = false,
    this.error,
  });

  final List<ChatMessage> messages;
  final bool loading;
  final bool typing;
  final bool offline;
  final bool needsAdmin;
  final String? error;

  ChatState copyWith({
    List<ChatMessage>? messages,
    bool? loading,
    bool? typing,
    bool? offline,
    bool? needsAdmin,
    String? error,
    bool clearError = false,
  }) {
    return ChatState(
      messages: messages ?? this.messages,
      loading: loading ?? this.loading,
      typing: typing ?? this.typing,
      offline: offline ?? this.offline,
      needsAdmin: needsAdmin ?? this.needsAdmin,
      error: clearError ? null : error ?? this.error,
    );
  }
}

class ChatNotifier extends StateNotifier<ChatState> {
  ChatNotifier(this._repository) : super(const ChatState());

  final ChatRepository _repository;
  int _sequence = 0;

  Future<void> load() async {
    state = state.copyWith(loading: true, clearError: true);
    try {
      final messages = await _repository.load();
      state = state.copyWith(
        messages: messages,
        loading: false,
        offline: false,
      );
    } catch (_) {
      final welcome = ChatMessage(
        id: 'offline-welcome',
        role: ChatRole.assistant,
        text: FaqRepository.greeting,
        createdAt: DateTime.now(),
        isOffline: true,
      );
      state = state.copyWith(
        messages: <ChatMessage>[welcome],
        loading: false,
        offline: true,
        error: 'Tidak dapat memuat riwayat chat. Mode offline aktif.',
      );
    }
  }

  Future<void> send(String raw) async {
    final text = raw.trim();
    if (text.isEmpty || state.typing) return;

    final clientMessageId =
        'local-${DateTime.now().microsecondsSinceEpoch}-${_sequence++}';
    final optimisticMessage = ChatMessage(
      id: clientMessageId,
      role: ChatRole.user,
      text: text,
      createdAt: DateTime.now(),
    );
    state = state.copyWith(
      messages: <ChatMessage>[...state.messages, optimisticMessage],
      typing: true,
      needsAdmin: false,
      clearError: true,
    );

    try {
      final reply = await _repository.send(
        text,
        clientMessageId: clientMessageId,
      );
      final messages =
          state.messages
              .where((message) => message.id != clientMessageId)
              .toList()
            ..add(reply.userMessage)
            ..add(reply.assistantMessage);
      state = state.copyWith(
        messages: messages,
        typing: false,
        offline: reply.assistantMessage.isOffline,
        needsAdmin: reply.needsAdmin,
        clearError: true,
      );
    } catch (_) {
      final answer = FaqMatcher.answer(text);
      final assistantMessage = ChatMessage(
        id: 'offline-${_sequence++}',
        role: ChatRole.assistant,
        text: answer,
        createdAt: DateTime.now(),
        isOffline: true,
      );
      state = state.copyWith(
        messages: <ChatMessage>[...state.messages, assistantMessage],
        typing: false,
        offline: true,
        needsAdmin: answer == FaqRepository.fallback,
        error: 'Koneksi ke server terputus. Jawaban ini dari mode offline.',
      );
    }
  }

  Future<void> clear() async {
    state = state.copyWith(loading: true, clearError: true);
    try {
      await _repository.clear();
      final messages = await _repository.load();
      state = state.copyWith(
        messages: messages,
        loading: false,
        typing: false,
        offline: false,
        needsAdmin: false,
        clearError: true,
      );
    } catch (_) {
      state = state.copyWith(
        loading: false,
        offline: true,
        error: 'Tidak dapat menghapus riwayat chat.',
      );
    }
  }
}

final chatRepositoryProvider = Provider<ChatRepository>(
  (ref) => ApiChatRepository(),
);

final chatStateProvider = StateNotifierProvider<ChatNotifier, ChatState>(
  (ref) => ChatNotifier(ref.watch(chatRepositoryProvider)),
);
