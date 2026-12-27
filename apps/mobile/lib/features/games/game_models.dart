import 'package:flutter/foundation.dart';

enum PartyGameKind {
  spy(
    'Kim Casus?',
    'Herkese aynı kelime gider, casusa farklı kelime! Sesli tartışıp casusu bul.',
  ),
  truthOrDare(
    'Doğruluk mu Cesaret mi',
    'Çarkı çevir, seçilen oyuncuya soru veya görev gelsin.',
  ),
  trivia(
    'Hızlı Bilgi Yarışması',
    '10 saniyede doğru cevabı seç, puanları topla.',
  );

  const PartyGameKind(this.title, this.subtitle);
  final String title;
  final String subtitle;
}

@immutable
class SpyWordPair {
  const SpyWordPair(this.civilian, this.spy);
  final String civilian;
  final String spy;
}

@immutable
class TriviaQuestion {
  const TriviaQuestion({
    required this.question,
    required this.options,
    required this.correctIndex,
  });

  final String question;
  final List<String> options;
  final int correctIndex;
}

@immutable
class RoomReaction {
  const RoomReaction({
    required this.id,
    required this.emoji,
    required this.senderName,
  });

  final String id;
  final String emoji;
  final String senderName;
}

@immutable
class PartyGameState {
  const PartyGameState({
    this.activeGame,
    this.round = 1,
    this.prompt = '',
    this.secondaryPrompt = '',
    this.selectedPlayer,
    this.spyPlayerId,
    this.triviaIndex = 0,
    this.selectedAnswer,
    this.revealed = false,
    this.scores = const {},
    this.recentReactions = const [],
  });

  final PartyGameKind? activeGame;
  final int round;
  final String prompt;
  final String secondaryPrompt;
  final String? selectedPlayer;
  final String? spyPlayerId;
  final int triviaIndex;
  final int? selectedAnswer;
  final bool revealed;
  final Map<String, int> scores;
  final List<RoomReaction> recentReactions;

  PartyGameState copyWith({
    PartyGameKind? activeGame,
    bool clearGame = false,
    int? round,
    String? prompt,
    String? secondaryPrompt,
    String? selectedPlayer,
    String? spyPlayerId,
    int? triviaIndex,
    int? selectedAnswer,
    bool clearAnswer = false,
    bool? revealed,
    Map<String, int>? scores,
    List<RoomReaction>? recentReactions,
  }) => PartyGameState(
    activeGame: clearGame ? null : (activeGame ?? this.activeGame),
    round: round ?? this.round,
    prompt: prompt ?? this.prompt,
    secondaryPrompt: secondaryPrompt ?? this.secondaryPrompt,
    selectedPlayer: selectedPlayer ?? this.selectedPlayer,
    spyPlayerId: spyPlayerId ?? this.spyPlayerId,
    triviaIndex: triviaIndex ?? this.triviaIndex,
    selectedAnswer: clearAnswer
        ? null
        : (selectedAnswer ?? this.selectedAnswer),
    revealed: revealed ?? this.revealed,
    scores: scores ?? this.scores,
    recentReactions: recentReactions ?? this.recentReactions,
  );
}
