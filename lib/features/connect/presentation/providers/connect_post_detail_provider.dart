import 'package:flutter_pecha/core/config/locale/locale_notifier.dart';
import 'package:flutter_pecha/features/auth/presentation/providers/state_providers.dart';
import 'package:flutter_pecha/features/connect/domain/entities/connect_post.dart';
import 'package:flutter_pecha/features/connect/presentation/providers/connect_providers.dart';
import 'package:flutter_pecha/features/group_chat/domain/prayer_translation_language.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// One post loaded by id, for a post screen opened without the post itself
/// (a push notification carries only the id).
///
/// Errors are the repository's `Failure`, so the screen can tell a deleted
/// post (`NotFoundFailure`) from a request that can be retried.
///
/// Reloads when the content language changes (the caption is translated) or
/// when the reader signs in or out (`liked_by_me` belongs to the reader).
final connectPostDetailProvider = FutureProvider.autoDispose
    .family<ConnectPost, String>((ref, postId) async {
      final language = prayerTranslationLanguage(
        ref.watch(contentLanguageProvider),
      );
      ref.watch(
        authProvider.select((auth) => auth.isLoggedIn && !auth.isGuest),
      );

      final result = await ref
          .watch(connectRepositoryProvider)
          .getPost(postId: postId, translationLanguage: language);

      return result.fold((failure) => throw failure, (post) => post);
    });
