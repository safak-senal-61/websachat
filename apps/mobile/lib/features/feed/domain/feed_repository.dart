import 'post.dart';

abstract interface class FeedRepository {
  Future<List<Post>> fetchFeed();
}
