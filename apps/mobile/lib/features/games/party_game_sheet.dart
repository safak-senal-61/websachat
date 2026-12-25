import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'game_controller.dart';
import 'game_models.dart';

Future<void> showPartyGameSheet(
  BuildContext context, {
  required String myName,
  required List<String> playerNames,
  required List<String> roomUserIds,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => _PartyGameSheet(
      myName: myName,
      playerNames: playerNames,
      roomUserIds: roomUserIds,
    ),
  );
}

class _PartyGameSheet extends ConsumerWidget {
  const _PartyGameSheet({
    required this.myName,
    required this.playerNames,
    required this.roomUserIds,
  });

  final String myName;
  final List<String> playerNames;
  final List<String> roomUserIds;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final gameState = ref.watch(partyGameProvider);
    final ctrl = ref.read(partyGameProvider.notifier);
    final colors = Theme.of(context).colorScheme;
    final active = gameState.activeGame;

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(LucideIcons.gamepad2, color: colors.primary),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  active == null ? 'Parti Oyunları' : active.title,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
              if (active != null)
                TextButton(
                  onPressed: () => ctrl.closeGame(roomUserIds),
                  child: const Text('Kapat'),
                ),
            ],
          ),
          const SizedBox(height: 12),
          if (active == null) ...[
            for (final kind in PartyGameKind.values)
              Card(
                margin: const EdgeInsets.only(bottom: 10),
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: colors.primaryContainer,
                    child: Icon(
                      switch (kind) {
                        PartyGameKind.spy => LucideIcons.eye,
                        PartyGameKind.truthOrDare => LucideIcons.dices,
                        PartyGameKind.trivia => LucideIcons.zap,
                      },
                      color: colors.primary,
                    ),
                  ),
                  title: Text(kind.title),
                  subtitle: Text(kind.subtitle),
                  trailing: const Icon(LucideIcons.play),
                  onTap: () => ctrl.startGame(
                    game: kind,
                    playerNames: playerNames,
                    roomUserIds: roomUserIds,
                  ),
                ),
              ),
          ] else if (active == PartyGameKind.spy) ...[
            _SpyCard(
              state: gameState,
              myName: myName,
              onReveal: ctrl.revealSpy,
              onNext: () => ctrl.startGame(
                game: PartyGameKind.spy,
                playerNames: playerNames,
                roomUserIds: roomUserIds,
              ),
            ),
          ] else if (active == PartyGameKind.truthOrDare) ...[
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Tur ${gameState.round} · ${gameState.selectedPlayer ?? myName}',
                      style: Theme.of(context).textTheme.labelLarge,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      gameState.prompt,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: colors.primary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      gameState.secondaryPrompt,
                      style: Theme.of(context).textTheme.bodyLarge,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: () => ctrl.startGame(
                game: PartyGameKind.truthOrDare,
                playerNames: playerNames,
                roomUserIds: roomUserIds,
              ),
              icon: const Icon(LucideIcons.refreshCw),
              label: const Text('Çarkı tekrar çevir'),
            ),
          ] else if (active == PartyGameKind.trivia) ...[
            _TriviaCard(
              state: gameState,
              questions: ctrl.triviaQuestions,
              myName: myName,
              onAnswer: (idx) => ctrl.answerTrivia(idx, myName),
              onNext: () => ctrl.startGame(
                game: PartyGameKind.trivia,
                playerNames: playerNames,
                roomUserIds: roomUserIds,
              ),
            ),
          ],
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            alignment: WrapAlignment.center,
            children: [
              for (final emoji in const ['🔥', '❤️', '👏', '😂', '🎉'])
                ActionChip(
                  label: Text(emoji, style: const TextStyle(fontSize: 18)),
                  onPressed: () {
                    ctrl.sendReaction(
                      emoji: emoji,
                      senderName: myName,
                      roomUserIds: roomUserIds,
                    );
                    Navigator.pop(context);
                  },
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SpyCard extends StatelessWidget {
  const _SpyCard({
    required this.state,
    required this.myName,
    required this.onReveal,
    required this.onNext,
  });

  final PartyGameState state;
  final String myName;
  final VoidCallback onReveal;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    final isSpy = state.spyPlayerId == myName;
    final word = isSpy ? state.secondaryPrompt : state.prompt;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Tur ${state.round} · Senin kelimen:'),
                const SizedBox(height: 8),
                Text(
                  word,
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (state.revealed) ...[
                  const SizedBox(height: 12),
                  Text('Casus: ${state.spyPlayerId ?? '-'} (${state.secondaryPrompt})'),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: state.revealed ? null : onReveal,
                child: const Text('Casusu Açıkla'),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: FilledButton(
                onPressed: onNext,
                child: const Text('Yeni Tur'),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _TriviaCard extends StatelessWidget {
  const _TriviaCard({
    required this.state,
    required this.questions,
    required this.myName,
    required this.onAnswer,
    required this.onNext,
  });

  final PartyGameState state;
  final List<TriviaQuestion> questions;
  final String myName;
  final ValueChanged<int> onAnswer;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    final q = questions[state.triviaIndex % questions.length];
    final score = state.scores[myName] ?? 0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Tur ${state.round} · Puanın: $score',
          style: Theme.of(context).textTheme.labelLarge,
        ),
        const SizedBox(height: 8),
        Text(q.question, style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 12),
        for (var i = 0; i < q.options.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: OutlinedButton(
              onPressed: state.selectedAnswer == null ? () => onAnswer(i) : null,
              style: OutlinedButton.styleFrom(
                backgroundColor: state.selectedAnswer == null
                    ? null
                    : (i == q.correctIndex
                          ? Colors.green.withValues(alpha: 0.18)
                          : (i == state.selectedAnswer
                                ? Colors.red.withValues(alpha: 0.18)
                                : null)),
              ),
              child: Text(q.options[i]),
            ),
          ),
        if (state.selectedAnswer != null)
          FilledButton(
            onPressed: onNext,
            child: const Text('Sonraki Soru'),
          ),
      ],
    );
  }
}
