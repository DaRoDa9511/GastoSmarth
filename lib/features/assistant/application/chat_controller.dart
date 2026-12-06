import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../../core/config/env.dart';
import '../../../core/utils/errors.dart';
import '../../auth/application/auth_controller.dart';
import '../../categories/application/categories_controller.dart';
import '../../expenses/application/expenses_controller.dart';
import '../data/assistant_repository.dart';
import '../data/chat_message.dart';

import 'package:gastosmart/core/l10n/strings.dart';

final assistantRepositoryProvider = Provider<AssistantRepository>(
  (ref) => Env.useMockData
      ? MockAssistantRepository()
      : SupabaseAssistantRepository(),
);

class ChatState {
  const ChatState({
    this.messages = const [],
    this.isTyping = false,
    this.isLoading = false,
  });
  final List<ChatMessage> messages;
  final bool isTyping;

  /// Cargando la conversación guardada.
  final bool isLoading;

  ChatState copyWith({
    List<ChatMessage>? messages,
    bool? isTyping,
    bool? isLoading,
  }) => ChatState(
    messages: messages ?? this.messages,
    isTyping: isTyping ?? this.isTyping,
    isLoading: isLoading ?? this.isLoading,
  );
}

final chatControllerProvider = NotifierProvider<ChatController, ChatState>(
  ChatController.new,
);

class ChatController extends Notifier<ChatState> {
  static const _uuid = Uuid();

  @override
  ChatState build() {
    // Al cambiar de usuario se reinicia la conversación y se carga la suya.
    final userId = ref.watch(authControllerProvider.select((s) => s.value?.id));
    if (userId == null) return const ChatState();
    Future.microtask(_loadHistory);
    return const ChatState(isLoading: true);
  }

  Future<void> _loadHistory() async {
    List<ChatMessage> saved;
    try {
      saved = await ref.read(assistantRepositoryProvider).loadHistory();
    } catch (_) {
      saved = const []; // Sin historial no se bloquea el chat.
    }
    if (!ref.mounted) return;
    // Si el usuario ya escribió mientras cargaba, esos mensajes van al final.
    state = state.copyWith(
      messages: [...saved, ...state.messages],
      isLoading: false,
    );
  }

  Future<void> send(String text) async {
    final content = text.trim();
    if (content.isEmpty || state.isTyping) return;

    final history = state.messages;
    state = state.copyWith(
      messages: [...state.messages, _msg(ChatRole.user, content)],
      isTyping: true,
    );

    String answer;
    try {
      answer = await ref
          .read(assistantRepositoryProvider)
          .reply(
            content,
            AssistantContext(
              expenses: ref.read(expensesControllerProvider).value ?? const [],
              categories: ref.read(categoriesByIdProvider),
              currency: ref.read(currencyProvider),
              now: DateTime.now(),
              history: history,
            ),
          );
    } catch (e) {
      answer = friendlyError(e, fallback: S.current.assistantError);
    }
    if (!ref.mounted) return;

    state = state.copyWith(
      messages: [...state.messages, _msg(ChatRole.assistant, answer)],
      isTyping: false,
    );
  }

  /// Nueva conversación: se limpia la pantalla y lo guardado.
  Future<void> clear() async {
    state = const ChatState();
    try {
      await ref.read(assistantRepositoryProvider).clearHistory();
    } catch (_) {
      // Si falla, la conversación vieja reaparece la próxima vez; no es grave.
    }
  }

  ChatMessage _msg(ChatRole role, String content) => ChatMessage(
    id: _uuid.v4(),
    role: role,
    content: content,
    createdAt: DateTime.now(),
  );
}
