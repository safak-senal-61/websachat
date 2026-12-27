import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:websachat/core/app/app_api.dart';
import 'package:websachat/core/theme/theme_controller.dart';
import 'package:websachat/social_ui/pages.dart';
import 'package:websachat/core/widgets/premium_button.dart';

const _user = {
  'id': 'u1',
  'handle': 'aras',
  'name': 'Aras Demir',
  'bio': 'Merhaba',
  'level': 3,
  'online': true,
};
final _room = {
  'id': 'r1',
  'kind': 'voice',
  'title': 'Gece Odası',
  'description': '',
  'category': 'Müzik',
  'capacity': 8,
  'chat_open': true,
  'is_public': true,
  'channel': 'voice.7e0b0a2c-3b0b-4b1f-9a5f-0b6c3b0b0a2c',
  'status': 'open',
  'xp': 40,
  'level': 2,
  'owner': _user,
  'listeners': 5,
};
final _post = {
  'id': 'p1',
  'body': 'Selam dünya',
  'created_at': '2026-01-01T10:00:00Z',
  'author': _user,
  'likes': 3,
  'comments': 1,
  'liked': false,
};

class FakeApi implements AppApi {
  final calls = <String>[];

  @override
  Future<dynamic> call(
    String fn, [
    Map<String, dynamic> args = const {},
  ]) async {
    calls.add(fn);
    switch (fn) {
      case 'me':
      case 'profile_get':
        return {
          ..._user,
          'coins': 100,
          'posts': 2,
          'followers': 4,
          'following': 5,
          'interests': ['Müzik'],
          'rooms': [
            {'id': 'r1', 'title': 'Gece Odası', 'level': 2},
          ],
        };
      case 'rooms':
        return args['kind'] == 'live'
            ? [
                {
                  ..._room,
                  'id': 'r2',
                  'kind': 'live',
                  'title': 'Mikrofon Açık',
                  'category': 'Sohbet',
                  'listeners': 3,
                },
              ]
            : [_room];
      case 'feed':
      case 'posts_by':
        return [_post];
      case 'post_get':
        return {
          ..._post,
          'comment_list': [
            {
              'id': 'c1',
              'body': 'Güzel',
              'created_at': '2026-01-01T10:00:00Z',
              'author': _user,
            },
          ],
        };
      case 'room_poll':
        return {
          'room': _room,
          'members': [
            {'user': _user, 'role': 'host', 'hand': false},
          ],
          'messages': [],
        };
      case 'room_level':
        return {
          'room': _room,
          'level': 2,
          'xp': 40,
          'next': 100,
          'minutes': 5,
          'gift_sent': false,
        };
      case 'dm_list':
        return [
          {
            'conversation_id': 'c1',
            'peer': _user,
            'last': 'Selam',
            'last_at': '2026-01-01T10:00:00Z',
            'unread': 2,
          },
        ];
      case 'dm_thread':
        return {
          'peer': _user,
          'messages': [
            {
              'id': 'm1',
              'body': 'Selam',
              'created_at': '2026-01-01T10:00:00Z',
              'mine': false,
            },
          ],
        };
      case 'notifications':
        return {
          'unread': 1,
          'items': [
            {
              'kind': 'like',
              'body': 'Aras gönderini beğendi.',
              'ref': 'p1',
              'created_at': '2026-01-01T10:00:00Z',
              'read': false,
            },
          ],
        };
      case 'friends':
        return {
          'friends': [
            {..._user, 'name': 'Mira', 'id': 'mira'},
            {..._user, 'name': 'Deniz', 'id': 'deniz'},
            {..._user, 'name': 'Arda', 'id': 'arda'},
          ],
          'requests': [],
          'sent': [],
          'suggestions': [],
        };
      case 'wallet':
        return {
          'coins': 100,
          'can_claim': true,
          'items': [
            {
              'id': 1,
              'delta': 50,
              'reason': 'Günlük jeton',
              'created_at': '2026-01-01T10:00:00Z',
            },
          ],
        };
      case 'people':
      case 'blocks':
        return [_user];
      case 'match_candidates':
        return [
          {
            ..._user,
            'interests': ['Müzik', 'Oyun'],
            'followed': false,
          },
        ];
    }
    return {'ok': true};
  }

  @override
  Future<Map<String, dynamic>> object(
    String fn, [
    Map<String, dynamic> args = const {},
  ]) async {
    final r = await call(fn, args);
    return r is Map<String, dynamic> ? r : {};
  }

  @override
  Future<List<dynamic>> list(
    String fn, [
    Map<String, dynamic> args = const {},
  ]) async {
    final r = await call(fn, args);
    return r is List ? r : [];
  }
}

Future<void> settle(WidgetTester t) async {
  await t.pump();
  await t.runAsync(
    () => Future<void>.delayed(const Duration(milliseconds: 300)),
  );
  await t.pump(const Duration(milliseconds: 300));
  await t.pump(const Duration(milliseconds: 300));
}

void main() {
  testWidgets('every screen renders with live data and reacts to taps', (
    tester,
  ) async {
    final old = FlutterError.onError;
    FlutterError.onError = (d) {
      if (!d.toString().contains('overflowed')) old!(d);
    };
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final api = FakeApi();
    final ids = [
      for (var i = 1; i <= 30; i++) 's${i.toString().padLeft(2, '0')}',
    ];
    final router = GoRouter(
      initialLocation: '/s06',
      routes: [
        for (final id in ids)
          GoRoute(
            path: '/$id',
            builder: (_, state) => DesignPage(
              id,
              params: const {'id': 'r1', 'c': 'c1', 'u': 'u1', 'to': 'u1'},
            ),
          ),
        GoRoute(path: '/rooms', builder: (_, _) => const SizedBox()),
      ],
    );
    tester.view.physicalSize = const Size(780, 1688);
    tester.view.devicePixelRatio = 2;
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          appApiProvider.overrideWithValue(api),
        ],
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await settle(tester);
    expect(find.text('Gece Odası'), findsWidgets);
    for (final id in ids) {
      router.go('/$id');
      await settle(tester);
    }
    router.go('/s25');
    await settle(tester);
    // Profil ekrani premium buton ailesini kullanmali; aksi halde tasarim
    // sistemi canli ekrana baglanmamis demektir.
    expect(find.byType(PremiumButton), findsWidgets);

    router.go('/s16');
    await settle(tester);
    expect(find.text('Selam dünya'), findsOneWidget);
    router.go('/s19');
    await settle(tester);
    expect(find.text('Selam'), findsWidgets);
    router.go('/s28');
    await settle(tester);
    expect(find.text('Günlük ücretsiz jeton'), findsOneWidget);
    await tester.tap(find.text('Günlük ücretsiz jeton'));
    await settle(tester);
    expect(api.calls, contains('coin_daily'));
    router.go('/s02');
    await settle(tester);
    await tester.enterText(find.byType(TextField).first, 'a@b.co');
    expect(find.text('a@b.co'), findsOneWidget);
  });
}
