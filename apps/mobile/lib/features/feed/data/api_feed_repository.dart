import '../../../core/network/api_client.dart';
import '../domain/feed_repository.dart';
import '../domain/post.dart';

/// The feed endpoint returns a JSON array (FeedPostDto), not an envelope.
class ApiFeedRepository implements FeedRepository {
  ApiFeedRepository(this.api);
  final ApiClient api;
  @override
  Future<List<Post>> fetchFeed() async =>
      (await api.getList('/v1/feed')).map((item) {
        final json = item as Map<String, dynamic>;
        final author = json['author'] as Map<String, dynamic>;
        return Post(
          id: json['id'] as String,
          author: PostAuthor(
            id: author['id'] as String,
            displayName: author['display_name'] as String,
            handle: '@${author['handle']}',
          ),
          caption: json['caption'] as String? ?? '',
          mediaAsset: '',
          mediaAlt: '',
          timeLabel: _date(json['created_at'] as String),
          likeCount: (json['like_count'] as num).toInt(),
          remoteCommentCount: (json['comment_count'] as num).toInt(),
          comments: const [],
        );
      }).toList();
  String _date(String raw) {
    final date = DateTime.parse(raw).toLocal();
    return '${date.day}.${date.month}.${date.year}';
  }
}
