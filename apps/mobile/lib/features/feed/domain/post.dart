import 'package:material_ui/material_ui.dart';

@immutable
class PostAuthor {
  const PostAuthor({
    required this.id,
    required this.displayName,
    required this.handle,
  });

  final String id;
  final String displayName;
  final String handle;
}

@immutable
class Comment {
  const Comment({
    required this.id,
    required this.authorName,
    required this.text,
    required this.timeLabel,
  });

  final String id;
  final String authorName;
  final String text;
  final String timeLabel;
}

@immutable
class Post {
  const Post({
    required this.id,
    required this.author,
    required this.caption,
    required this.mediaAsset,
    required this.mediaAlt,
    required this.timeLabel,
    required this.likeCount,
    required this.comments,
    this.mediaAspectRatio = 0.82,
    this.isLiked = false,
    this.isSaved = false,
    this.remoteCommentCount,
  });

  final String id;
  final PostAuthor author;
  final String caption;
  final String mediaAsset;
  final String mediaAlt;
  final String timeLabel;
  final int likeCount;
  final List<Comment> comments;
  final double mediaAspectRatio;
  final bool isLiked;
  final bool isSaved;
  final int? remoteCommentCount;

  int get commentCount => remoteCommentCount ?? comments.length;

  Post copyWith({
    int? likeCount,
    List<Comment>? comments,
    bool? isLiked,
    bool? isSaved,
  }) {
    return Post(
      id: id,
      author: author,
      caption: caption,
      mediaAsset: mediaAsset,
      mediaAlt: mediaAlt,
      timeLabel: timeLabel,
      likeCount: likeCount ?? this.likeCount,
      comments: comments ?? this.comments,
      mediaAspectRatio: mediaAspectRatio,
      isLiked: isLiked ?? this.isLiked,
      isSaved: isSaved ?? this.isSaved,
      remoteCommentCount: remoteCommentCount,
    );
  }
}
