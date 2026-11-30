import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/models/chat_model.dart';
import '../../../data/repositories/auth_repository.dart';
import '../../../data/repositories/chat_repository.dart';

/// Provides a stream of all chat threads for the currently authenticated user
final userChatThreadsProvider =
    StreamProvider.autoDispose<List<ChatThreadModel>>((ref) {
      final user = ref.watch(authRepositoryProvider).currentUser;
      if (user == null) return const Stream.empty();

      final repo = ref.watch(chatRepositoryProvider);
      return repo.getUserThreads(user.uid);
    });

/// Provides a stream of messages for a specific chat thread
final chatMessagesProvider = StreamProvider.family
    .autoDispose<List<ChatMessageModel>, String>((ref, threadId) {
      final repo = ref.watch(chatRepositoryProvider);
      return repo.getMessages(threadId);
    });

/// Provides a real-time stream of the thread document itself
final threadDetailsProvider = StreamProvider.family
    .autoDispose<ChatThreadModel?, String>((ref, threadId) {
      final repo = ref.watch(chatRepositoryProvider);
      return repo.getThreadStream(threadId);
    });

