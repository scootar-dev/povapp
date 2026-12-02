import 'package:flutter_test/flutter_test.dart';
import 'package:pov_customer/data/api_chat_repository.dart';

class _FakeChatApi implements ChatApi {
  Map<String, dynamic>? historyResponse;
  Map<String, dynamic>? sendResponse;
  Map<String, dynamic>? resetResponse;

  String? lastVisitorId;
  int? lastConversationId;
  String? lastMessage;
  String? lastClientMessageId;
  bool resetCalled = false;

  @override
  Future<Map<String, dynamic>> getHistory({
    required String visitorId,
    int? conversationId,
  }) async {
    lastVisitorId = visitorId;
    lastConversationId = conversationId;
    return historyResponse ?? <String, dynamic>{};
  }

  @override
  Future<Map<String, dynamic>> sendMessage({
    required String visitorId,
    required String message,
    required String clientMessageId,
    int? conversationId,
  }) async {
    lastVisitorId = visitorId;
    lastConversationId = conversationId;
    lastMessage = message;
    lastClientMessageId = clientMessageId;
    return sendResponse ?? <String, dynamic>{};
  }

  @override
  Future<Map<String, dynamic>> reset({required String visitorId}) async {
    lastVisitorId = visitorId;
    resetCalled = true;
    return resetResponse ?? <String, dynamic>{};
  }
}

class _MemoryIdentity implements ChatIdentityStorage {
  String visitor = '00000000-0000-4000-8000-000000000001';
  int? conversation;

  @override
  Future<String> visitorId() async => visitor;

  @override
  Future<int?> conversationId() async => conversation;

  @override
  Future<void> saveConversationId(int conversationId) async {
    conversation = conversationId;
  }

  @override
  Future<void> clearConversationId() async {
    conversation = null;
  }
}

void main() {
  test('load memparsing pesan dan menyimpan conversation_id', () async {
    final api = _FakeChatApi()
      ..historyResponse = {
        'conversation': {'id': 7},
        'messages': [
          {
            'id': '1',
            'role': 'assistant',
            'content': 'Halo',
            'created_at': '2026-12-02T10:00:00+00:00',
          },
          {
            'id': '2',
            'role': 'user',
            'content': 'cara cetak',
            'created_at': '2026-12-02T10:01:00+00:00',
          },
        ],
      };
    final identity = _MemoryIdentity();

    final messages = await ApiChatRepository(
      api: api,
      identity: identity,
    ).load();

    expect(messages, hasLength(2));
    expect(messages.first.text, 'Halo');
    expect(messages.last.isUser, isTrue);
    expect(identity.conversation, 7);
    expect(api.lastConversationId, isNull);
  });

  test('send mengirim conversation_id dan memparsing balasan', () async {
    final api = _FakeChatApi()
      ..sendResponse = {
        'conversation_id': 9,
        'needs_admin': false,
        'user_message': {
          'id': '10',
          'role': 'user',
          'content': 'cara cetak',
          'created_at': '2026-12-02T10:01:00+00:00',
        },
        'assistant_message': {
          'id': '11',
          'role': 'assistant',
          'content': 'Tekan cetak foto',
          'created_at': '2026-12-02T10:01:01+00:00',
        },
      };
    final identity = _MemoryIdentity()..conversation = 9;

    final reply = await ApiChatRepository(
      api: api,
      identity: identity,
    ).send('cara cetak', clientMessageId: 'local-1');

    expect(reply.userMessage.text, 'cara cetak');
    expect(reply.assistantMessage.text, 'Tekan cetak foto');
    expect(reply.needsAdmin, isFalse);
    expect(api.lastConversationId, 9);
    expect(api.lastClientMessageId, 'local-1');
    expect(identity.conversation, 9);
  });

  test(
    'clear mereset percakapan dan menghapus conversation_id lokal',
    () async {
      final api = _FakeChatApi();
      final identity = _MemoryIdentity()..conversation = 9;

      await ApiChatRepository(api: api, identity: identity).clear();

      expect(api.resetCalled, isTrue);
      expect(api.lastVisitorId, identity.visitor);
      expect(identity.conversation, isNull);
    },
  );
}
