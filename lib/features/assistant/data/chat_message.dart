import 'package:material_ui/material_ui.dart';

enum ChatRole { user, assistant }

/// Mensaje del asistente. Corresponde a la tabla `chat_messages`.
@immutable
class ChatMessage {
  const ChatMessage({
    required this.id,
    required this.role,
    required this.content,
    required this.createdAt,
  });

  final String id;
  final ChatRole role;
  final String content;
  final DateTime createdAt;

  bool get isUser => role == ChatRole.user;
}
