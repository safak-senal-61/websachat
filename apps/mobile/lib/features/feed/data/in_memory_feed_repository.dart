import '../domain/feed_repository.dart';
import '../domain/post.dart';

/// Preview-only data used until the feed API is connected.
/// It must not be presented as live user content.
class InMemoryFeedRepository implements FeedRepository {
  const InMemoryFeedRepository();

  @override
  Future<List<Post>> fetchFeed() async => _previewPosts;

  static const _previewPosts = <Post>[
    Post(
      id: 'post-1',
      author: PostAuthor(
        id: 'author-1',
        displayName: 'Elif Kaya',
        handle: '@elifkaya',
      ),
      caption:
          'Sabahın ilk ışığı her şeyi yeniden ölçekliyor. '
          'Bir saat erken kalkmanın karşılığı bu.',
      mediaAsset: 'assets/images/post_paper.jpg',
      mediaAlt: 'Dağların üzerinde sis ve gün doğumu',
      timeLabel: '12 dk',
      likeCount: 1284,
      comments: [
        Comment(
          id: 'comment-1',
          authorName: 'Defne Aksoy',
          text: 'Bu ışık gerçekten başka.',
          timeLabel: '8 dk',
        ),
        Comment(
          id: 'comment-2',
          authorName: 'Ege Yalçın',
          text: 'Nerede çektin?',
          timeLabel: '4 dk',
        ),
      ],
    ),
    Post(
      id: 'post-2',
      author: PostAuthor(
        id: 'author-2',
        displayName: 'Mert Aydın',
        handle: '@mertaydin',
      ),
      caption:
          'Sisin içinde kaybolmak değil, yavaşlamak. '
          'Yol görünmese de adım aynı.',
      mediaAsset: 'assets/images/post_coast.jpg',
      mediaAlt: 'Sisli bir yamaçta çam ağaçları',
      timeLabel: '1 sa',
      likeCount: 872,
      comments: [
        Comment(
          id: 'comment-3',
          authorName: 'Selin Arslan',
          text: 'Sisin bu hali çok sakin.',
          timeLabel: '42 dk',
        ),
        Comment(
          id: 'comment-4',
          authorName: 'Can Erdem',
          text: 'Sabah yürüyüşü gibi.',
          timeLabel: '31 dk',
        ),
      ],
    ),
    Post(
      id: 'post-3',
      author: PostAuthor(
        id: 'author-3',
        displayName: 'Nazlı Demir',
        handle: '@nazlidemir',
      ),
      caption:
          'Denizin sesi şehirden daha net. '
          'Bugün telefonu çantada bıraktım.',
      mediaAsset: 'assets/images/post_studio.jpg',
      mediaAlt: 'Denize uzanan ahşap bir iskele',
      timeLabel: '3 sa',
      likeCount: 2106,
      isLiked: true,
      comments: [
        Comment(
          id: 'comment-5',
          authorName: 'Deniz Koç',
          text: 'Bu iskeleyi tanıdım.',
          timeLabel: '2 sa',
        ),
        Comment(
          id: 'comment-6',
          authorName: 'Ada Yılmaz',
          text: 'Deniz sesi iyi gelir.',
          timeLabel: '1 sa',
        ),
      ],
    ),
  ];
}
