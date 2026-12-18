import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../data/in_memory_feed_repository.dart';
import '../data/api_feed_repository.dart';
import '../../../core/network/api_client.dart';
import '../../../core/auth/session_controller.dart';
import '../../social/data/social_repository.dart';
import '../domain/feed_repository.dart';
import '../domain/post.dart';

final feedRepositoryProvider = Provider<FeedRepository>((ref) {
  return ref.watch(socialBackendEnabledProvider)
      ? ApiFeedRepository(ref.watch(apiClientProvider))
      : const InMemoryFeedRepository();
});

final feedControllerProvider = AsyncNotifierProvider<FeedController, FeedState>(
  FeedController.new,
);

@immutable
class FeedState {
  const FeedState({required this.posts});

  final List<Post> posts;

  FeedState copyWith({List<Post>? posts}) {
    return FeedState(posts: posts ?? this.posts);
  }
}

class FeedController extends AsyncNotifier<FeedState> {
  @override
  Future<FeedState> build() async {
    ref.watch(sessionControllerProvider.select((s) => s?.userId));
    final repository = ref.watch(feedRepositoryProvider);
    final social = ref.watch(socialRepositoryProvider);
    final posts = [
      ...await social.localPosts(),
      ...await repository.fetchFeed(),
    ];
    return FeedState(posts: posts);
  }

  void toggleLike(String postId) {
    _updatePost(postId, (post) {
      return post.copyWith(
        isLiked: !post.isLiked,
        likeCount: post.isLiked ? post.likeCount - 1 : post.likeCount + 1,
      );
    });
  }

  void toggleSaved(String postId) {
    _updatePost(postId, (post) => post.copyWith(isSaved: !post.isSaved));
  }

  void addComment(String postId, String text) {
    final body = text.trim();
    if (body.isEmpty) {
      return;
    }
    _updatePost(postId, (post) {
      final comment = Comment(
        id: 'local-${DateTime.now().microsecondsSinceEpoch}',
        authorName: 'Sen',
        text: body,
        timeLabel: 'şimdi',
      );
      return post.copyWith(comments: [...post.comments, comment]);
    });
  }

  Future<void> refresh() async {
    final posts = [
      ...await ref.read(socialRepositoryProvider).localPosts(),
      ...await ref.read(feedRepositoryProvider).fetchFeed(),
    ];
    state = AsyncData(FeedState(posts: posts));
  }

  void _updatePost(String postId, Post Function(Post post) update) {
    final current = state.value;
    if (current == null) {
      return;
    }
    final posts = current.posts
        .map((post) {
          return post.id == postId ? update(post) : post;
        })
        .toList(growable: false);
    state = AsyncData(current.copyWith(posts: posts));
  }
}
