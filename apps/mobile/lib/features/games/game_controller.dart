import 'dart:async';
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../realtime/realtime_client.dart';
import 'game_models.dart';

final partyGameProvider =
    NotifierProvider<PartyGameController, PartyGameState>(
  PartyGameController.new,
);

class PartyGameController extends Notifier<PartyGameState> {
  final _rng = Random();
  StreamSubscription<RealtimeMessage>? _sub;

  static const _spyPairs = <SpyWordPair>[
    SpyWordPair('Kahve', 'Çay'),
    SpyWordPair('Deniz', 'Okyanus'),
    SpyWordPair('Gitar', 'Keman'),
    SpyWordPair('İstanbul', 'İzmir'),
    SpyWordPair('Sinema', 'Tiyatro'),
    SpyWordPair('Pizzacı', 'Fırın'),
  ];

  static const _truths = <String>[
    'Bu odada ilk kimin sesini beğendin?',
    'En son ne zaman sabaha kadar sohbet ettin?',
    'Telefonunda en çok kullandığın uygulama hangisi?',
    'Hayatında yaptığın en spontane plan neydi?',
  ];

  static const _dares = <String>[
    'En sevdiğin şarkının nakaratını 5 saniye söyle!',
    'Sohbet kutusuna sadece emojilerle bir cümle yaz.',
    'Sıradaki konuşmacıya övgü dolu bir cümle kur.',
    '3 saniye boyunca spiker gibi odayı sun!',
  ];

  static const _trivia = <TriviaQuestion>[
    TriviaQuestion(
      question: 'Güneş sistemindeki en büyük gezegen hangisidir?',
      options: ['Mars', 'Jüpiter', 'Satürn', 'Neptün'],
      correctIndex: 1,
    ),
    TriviaQuestion(
      question: 'Türkiye’nin yüzölçümü en büyük ili hangisidir?',
      options: ['Ankara', 'Konya', 'Erzurum', 'Sivas'],
      correctIndex: 1,
    ),
    TriviaQuestion(
      question: 'Ses dalgaları en hızlı hangi ortamda yayılır?',
      options: ['Hava', 'Su', 'Katı (Çelik)', 'Boşluk'],
      correctIndex: 2,
    ),
    TriviaQuestion(
      question: 'Bir satranç tahtasında toplam kaç kare vardır?',
      options: ['48', '56', '64', '72'],
      correctIndex: 2,
    ),
  ];

  List<TriviaQuestion> get triviaQuestions => _trivia;

  @override
  PartyGameState build() {
    final rt = ref.watch(realtimeClientProvider);
    _sub?.cancel();
    _sub = rt.messages.listen(_onRealtimeMessage);
    ref.onDispose(() => _sub?.cancel());
    return const PartyGameState();
  }

  void _onRealtimeMessage(RealtimeMessage msg) {
    final payload = msg.payload;
    if (payload is! Map) return;
    final kind = payload['kind']?.toString();
    if (kind == 'room_reaction') {
      final emoji = payload['emoji']?.toString() ?? '❤️';
      final sender = payload['sender']?.toString() ?? 'Katılımcı';
      _appendReaction(emoji, sender);
    } else if (kind == 'game_sync') {
      final gameName = payload['game']?.toString();
      final game = PartyGameKind.values
          .where((g) => g.name == gameName)
          .firstOrNull;
      if (game == null) {
        state = state.copyWith(clearGame: true);
        return;
      }
      state = state.copyWith(
        activeGame: game,
        round: (payload['round'] as num?)?.toInt() ?? state.round,
        prompt: payload['prompt']?.toString() ?? '',
        secondaryPrompt: payload['secondary']?.toString() ?? '',
        selectedPlayer: payload['player']?.toString(),
        spyPlayerId: payload['spy']?.toString(),
        triviaIndex: (payload['trivia_index'] as num?)?.toInt() ?? 0,
        revealed: payload['revealed'] == true,
        clearAnswer: true,
      );
    }
  }

  void sendReaction({
    required String emoji,
    required String senderName,
    required List<String> roomUserIds,
  }) {
    _appendReaction(emoji, senderName);
    ref.read(realtimeClientProvider).broadcast(roomUserIds, {
      'kind': 'room_reaction',
      'emoji': emoji,
      'sender': senderName,
    });
  }

  void _appendReaction(String emoji, String senderName) {
    final next = [
      ...state.recentReactions,
      RoomReaction(
        id: '${DateTime.now().microsecondsSinceEpoch}',
        emoji: emoji,
        senderName: senderName,
      ),
    ];
    state = state.copyWith(
      recentReactions: next.length > 6 ? next.sublist(next.length - 6) : next,
    );
  }

  void startGame({
    required PartyGameKind game,
    required List<String> playerNames,
    required List<String> roomUserIds,
  }) {
    final names = playerNames.isEmpty ? ['Sen'] : playerNames;
    final round = state.activeGame == game ? state.round + 1 : 1;
    switch (game) {
      case PartyGameKind.spy:
        final pair = _spyPairs[_rng.nextInt(_spyPairs.length)];
        final spy = names[_rng.nextInt(names.length)];
        state = state.copyWith(
          activeGame: game,
          round: round,
          prompt: pair.civilian,
          secondaryPrompt: pair.spy,
          spyPlayerId: spy,
          revealed: false,
          clearAnswer: true,
        );
      case PartyGameKind.truthOrDare:
        final player = names[_rng.nextInt(names.length)];
        final isTruth = _rng.nextBool();
        final list = isTruth ? _truths : _dares;
        final text = list[_rng.nextInt(list.length)];
        state = state.copyWith(
          activeGame: game,
          round: round,
          selectedPlayer: player,
          prompt: isTruth ? 'DOĞRULUK' : 'CESARET',
          secondaryPrompt: text,
          revealed: true,
          clearAnswer: true,
        );
      case PartyGameKind.trivia:
        final idx = (round - 1) % _trivia.length;
        state = state.copyWith(
          activeGame: game,
          round: round,
          triviaIndex: idx,
          prompt: _trivia[idx].question,
          secondaryPrompt: '',
          revealed: false,
          clearAnswer: true,
        );
    }

    ref.read(realtimeClientProvider).broadcast(roomUserIds, {
      'kind': 'game_sync',
      'game': game.name,
      'round': state.round,
      'prompt': state.prompt,
      'secondary': state.secondaryPrompt,
      'player': state.selectedPlayer,
      'spy': state.spyPlayerId,
      'trivia_index': state.triviaIndex,
      'revealed': state.revealed,
    });
  }

  void answerTrivia(int optionIndex, String playerName) {
    if (state.selectedAnswer != null) return;
    final q = _trivia[state.triviaIndex % _trivia.length];
    final correct = optionIndex == q.correctIndex;
    final nextScores = Map<String, int>.from(state.scores);
    if (correct) {
      nextScores[playerName] = (nextScores[playerName] ?? 0) + 10;
    }
    state = state.copyWith(
      selectedAnswer: optionIndex,
      revealed: true,
      scores: nextScores,
    );
  }

  void revealSpy() => state = state.copyWith(revealed: true);

  void closeGame(List<String> roomUserIds) {
    state = state.copyWith(clearGame: true, clearAnswer: true);
    ref.read(realtimeClientProvider).broadcast(roomUserIds, {
      'kind': 'game_sync',
      'game': null,
    });
  }
}
