import 'dart:math';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/chat_message.dart';
import '../services/api_service.dart';
import 'chat_repository.dart';

abstract class ChatApi {
  Future<Map<String, dynamic>> getHistory({
    required String visitorId,
    int? conversationId,
  });

  Future<Map<String, dynamic>> sendMessage({
    required String visitorId,
    required String message,
    required String clientMessageId,
    int? conversationId,
  });

  Future<Map<String, dynamic>> reset({required String visitorId});
}

class DioChatApi implements ChatApi {
  DioChatApi([ApiService? api]) : _api = api ?? ApiService();

  final ApiService _api;

  @override
  Future<Map<String, dynamic>> getHistory({
    required String visitorId,
    int? conversationId,
  }) async {
    final response = await _api.getChatHistory(
      visitorId: visitorId,
      conversationId: conversationId,
    );
    return _unwrap(response.data);
  }

  @override
  Future<Map<String, dynamic>> sendMessage({
    required String visitorId,
    required String message,
    required String clientMessageId,
    int? conversationId,
  }) async {
    final response = await _api.sendChatMessage(
      visitorId: visitorId,
      message: message,
      clientMessageId: clientMessageId,
      conversationId: conversationId,
    );
    return _unwrap(response.data);
  }

  @override
  Future<Map<String, dynamic>> reset({required String visitorId}) async {
    final response = await _api.resetChat(visitorId: visitorId);
    return _unwrap(response.data);
  }

  Map<String, dynamic> _unwrap(dynamic body) {
    if (body is Map && body['data'] is Map) {
      return Map<String, dynamic>.from(body['data'] as Map);
    }
    throw const FormatException('Respons chat dari server tidak valid.');
  }
}

abstract class ChatIdentityStorage {
  Future<String> visitorId();

  Future<int?> conversationId();

  Future<void> saveConversationId(int conversationId);

  Future<void> clearConversationId();
}

class MobileChatIdentityStorage implements ChatIdentityStorage {
  const MobileChatIdentityStorage();

  static const _keyVisitorId = 'chat_visitor_id';
  static const _keyConversationId = 'chat_conversation_id';

  @override
  Future<String> visitorId() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getString(_keyVisitorId);
      if (saved != null && saved.isNotEmpty) return saved;

      final generated = _generateVisitorId();
      await prefs.setString(_keyVisitorId, generated);
      return generated;
    } catch (_) {
      return _generateVisitorId();
    }
  }

  @override
  Future<int?> conversationId() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getInt(_keyConversationId);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> saveConversationId(int conversationId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(_keyConversationId, conversationId);
    } catch (_) {}
  }

  @override
  Future<void> clearConversationId() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_keyConversationId);
    } catch (_) {}
  }

  String _generateVisitorId() {
    final random = Random.secure();
    final bytes = List<int>.generate(16, (_) => random.nextInt(256));
    bytes[6] = (bytes[6] & 0x0f) | 0x40;
    bytes[8] = (bytes[8] & 0x3f) | 0x80;
    final hex = bytes
        .map((byte) => byte.toRadixString(16).padLeft(2, '0'))
        .join();
    return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-'
        '${hex.substring(12, 16)}-${hex.substring(16, 20)}-'
        '${hex.substring(20)}';
  }
}

class ApiChatRepository implements ChatRepository {
  ApiChatRepository({ChatApi? api, ChatIdentityStorage? identity})
    : _api = api ?? DioChatApi(),
      _identity = identity ?? const MobileChatIdentityStorage();

  final ChatApi _api;
  final ChatIdentityStorage _identity;

  @override
  Future<List<ChatMessage>> load() async {
    final visitorId = await _identity.visitorId();
    final conversationId = await _identity.conversationId();
    final data = await _api.getHistory(
      visitorId: visitorId,
      conversationId: conversationId,
    );
    await _saveConversation(data);

    final rawMessages = data['messages'];
    if (rawMessages is! List) {
      throw const FormatException('Daftar pesan chat tidak valid.');
    }

    return rawMessages
        .whereType<Map>()
        .map((json) => ChatMessage.fromJson(Map<String, dynamic>.from(json)))
        .toList(growable: false);
  }

  @override
  Future<ChatReply> send(String text, {required String clientMessageId}) async {
    final visitorId = await _identity.visitorId();
    final conversationId = await _identity.conversationId();
    final data = await _api.sendMessage(
      visitorId: visitorId,
      message: text,
      clientMessageId: clientMessageId,
      conversationId: conversationId,
    );
    await _saveConversation(data);

    final userJson = data['user_message'];
    final assistantJson = data['assistant_message'];
    if (userJson is! Map || assistantJson is! Map) {
      throw const FormatException('Balasan chat dari server tidak valid.');
    }

    return ChatReply(
      userMessage: ChatMessage.fromJson(Map<String, dynamic>.from(userJson)),
      assistantMessage: ChatMessage.fromJson(
        Map<String, dynamic>.from(assistantJson),
      ),
      needsAdmin: data['needs_admin'] == true,
    );
  }

  @override
  Future<void> clear() async {
    final visitorId = await _identity.visitorId();
    await _api.reset(visitorId: visitorId);
    await _identity.clearConversationId();
  }

  Future<void> _saveConversation(Map<String, dynamic> data) async {
    final conversation = data['conversation'];
    final nestedId = conversation is Map ? conversation['id'] : null;
    final rawId = data['conversation_id'] ?? nestedId;
    final id = int.tryParse(rawId?.toString() ?? '');
    if (id != null) {
      await _identity.saveConversationId(id);
    }
  }
}
