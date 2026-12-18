import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:websachat/core/theme/theme_controller.dart';
import 'package:websachat/features/feed/presentation/feed_controller.dart';

void main() {
  group('FeedController', () {
    late ProviderContainer container;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      final preferences = await SharedPreferences.getInstance();
      container = ProviderContainer(
        overrides: [sharedPreferencesProvider.overrideWithValue(preferences)],
      );
      addTearDown(container.dispose);
    });

    test('loads the preview feed', () async {
      final state = await container.read(feedControllerProvider.future);

      expect(state.posts, hasLength(3));
      expect(state.posts.first.author.displayName, 'Elif Kaya');
    });

    test('toggles a like and updates its count', () async {
      await container.read(feedControllerProvider.future);

      container.read(feedControllerProvider.notifier).toggleLike('post-1');
      final liked = container
          .read(feedControllerProvider)
          .value!
          .posts
          .firstWhere((post) => post.id == 'post-1');

      expect(liked.isLiked, isTrue);
      expect(liked.likeCount, 1285);

      container.read(feedControllerProvider.notifier).toggleLike('post-1');
      final unliked = container
          .read(feedControllerProvider)
          .value!
          .posts
          .firstWhere((post) => post.id == 'post-1');

      expect(unliked.isLiked, isFalse);
      expect(unliked.likeCount, 1284);
    });

    test('adds a trimmed comment', () async {
      await container.read(feedControllerProvider.future);

      container
          .read(feedControllerProvider.notifier)
          .addComment('post-1', '  Bu gerçekten iyi.  ');

      final post = container
          .read(feedControllerProvider)
          .value!
          .posts
          .firstWhere((post) => post.id == 'post-1');

      expect(post.comments, hasLength(3));
      expect(post.comments.last.text, 'Bu gerçekten iyi.');
      expect(post.comments.last.authorName, 'Sen');
    });

    test('ignores an empty comment', () async {
      await container.read(feedControllerProvider.future);

      container
          .read(feedControllerProvider.notifier)
          .addComment('post-1', '   ');

      final post = container
          .read(feedControllerProvider)
          .value!
          .posts
          .firstWhere((post) => post.id == 'post-1');

      expect(post.comments, hasLength(2));
    });
  });
}
