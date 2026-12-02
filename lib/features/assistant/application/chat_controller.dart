import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../auth/application/auth_controller.dart';
import '../../categories/application/categories_controller.dart';
import '../../expenses/application/expenses_controller.dart';
import '../data/assistant_repository.dart';
import '../data/chat_message.dart';

final assistantRepositoryProvider = Provider<AssistantRepository>(
  (ref) => MockAssistantRepository(),
);

class ChatState {
  const ChatState({this.messages = const [], this.isTyping = false});
  final List<ChatMessage> messages;
  final bool isTyping;

  ChatState copyWith({List<ChatMessage>? messages, bool? isTyping}) =>
      ChatState(
        messages: messages ?? this.messages,
        isTyping: isTyping ?? this.isTyping,
      );
}

final chatControllerProvider =
    NotifierProvider<ChatController, ChatState>(ChatController.new);

class ChatController extends Notifier<ChatState> {
  static const _uuid = Uuid();

  @override
  ChatState build() {
    // Al cambiar de usuario se reinicia la conversación.
    ref.watch(authControllerProvider.select((s) => s.value?.id));
    return const ChatState();
  }

  Future<void> send(String text) async {
    final content = text.trim();
    if (content.isEmpty || state.isTyping) return;

    state = state.copyWith(
      messages: [...state.messages, _msg(ChatRole.user, content)],
      isTyping: true,
    );

    String answer;
    try {
      answer = await ref.read(assistantRepositoryProvider).reply(
            content,
            AssistantContext(
              expenses: ref.read(expensesControllerProvider).value ?? const [],
              categories: ref.read(categoriesByIdProvider),
              currency: ref.read(currencyProvider),
              now: DateTime.now(),
            ),
          );
    } catch (_) {
      answer = 'Tuve un problema para responder. Intenta de nuevo en un momento.';
    }
    if (!ref.mounted) return;

    state = state.copyWith(
      messages: [...state.messages, _msg(ChatRole.assistant, answer)],
      isTyping: false,
    );
  }

  void clear() => state = const ChatState();

  ChatMessage _msg(ChatRole role, String content) => ChatMessage(
        id: _uuid.v4(),
        role: role,
        content: content,
        createdAt: DateTime.now(),
      );
}
