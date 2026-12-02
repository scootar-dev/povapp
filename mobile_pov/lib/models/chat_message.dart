enum ChatRole { assistant, user, system }

class ChatMessage {
  const ChatMessage({
    required this.id,
    required this.role,
    required this.text,
    required this.createdAt,
    this.isOffline = false,
  });

  final String id;
  final ChatRole role;
  final String text;
  final DateTime createdAt;
  final bool isOffline;

  bool get isUser => role == ChatRole.user;
  bool get isAssistant => role == ChatRole.assistant;

  factory ChatMessage.fromJson(Map<String, dynamic> json) {
    final rawRole = (json['role'] ?? 'assistant').toString();
    return ChatMessage(
      id: (json['id'] ?? '').toString(),
      role: switch (rawRole) {
        'user' => ChatRole.user,
        'system' => ChatRole.system,
        _ => ChatRole.assistant,
      },
      text: (json['content'] ?? json['text'] ?? '').toString(),
      createdAt:
          DateTime.tryParse((json['created_at'] ?? '').toString()) ??
              DateTime.now(),
      isOffline: json['is_offline'] == true,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'role': role.name,
        'content': text,
        'created_at': createdAt.toIso8601String(),
        'is_offline': isOffline,
      };
}
