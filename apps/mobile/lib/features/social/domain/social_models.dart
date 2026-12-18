class SocialProfile {
  const SocialProfile({
    required this.name,
    required this.handle,
    required this.bio,
  });
  factory SocialProfile.fromJson(Map<String, dynamic> json) => SocialProfile(
    name: json['display_name'] as String,
    handle: json['handle'] as String,
    bio: json['bio'] as String? ?? '',
  );
  final String name;
  final String handle;
  final String bio;
  Map<String, dynamic> toJson() => {
    'display_name': name,
    'handle': handle,
    'bio': bio,
  };
}

class ChatMessage {
  const ChatMessage({
    required this.id,
    required this.text,
    required this.isMine,
  });
  factory ChatMessage.fromJson(Map<String, dynamic> json) => ChatMessage(
    id: json['id'] as String,
    text: json['text'] as String,
    isMine: json['is_mine'] as bool,
  );
  final String id;
  final String text;
  final bool isMine;
  Map<String, dynamic> toJson() => {'id': id, 'text': text, 'is_mine': isMine};
}

class Conversation {
  const Conversation({
    required this.id,
    required this.name,
    required this.messages,
    this.unread = 0,
  });
  factory Conversation.fromJson(Map<String, dynamic> json) => Conversation(
    id: json['id'] as String,
    name: json['name'] as String,
    unread: (json['unread_count'] as num?)?.toInt() ?? 0,
    messages: (json['messages'] as List? ?? [])
        .map((e) => ChatMessage.fromJson(e as Map<String, dynamic>))
        .toList(),
  );
  final String id;
  final String name;
  final List<ChatMessage> messages;
  final int unread;
  Conversation copyWith({List<ChatMessage>? messages, int? unread}) =>
      Conversation(
        id: id,
        name: name,
        messages: messages ?? this.messages,
        unread: unread ?? this.unread,
      );
  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'unread_count': unread,
    'messages': messages.map((m) => m.toJson()).toList(),
  };
}
