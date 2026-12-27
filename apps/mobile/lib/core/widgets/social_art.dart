import 'package:material_ui/material_ui.dart';

import 'glossy_icon.dart';

const pink = Color(0xffff397e),
    gold = Color(0xffffc54b),
    mint = Color(0xff53f3c0),
    violet = Color(0xffa786ff);
typedef Tile = (int, double, double, double, double);
const cat = (2, 256.0, 73.0, 158.0, 131.0);
const people = <Tile>[
  (2, 868, 697, 62, 63),
  (2, 935, 697, 61, 63),
  (3, 651, 589, 47, 47),
  (3, 651, 464, 47, 47),
  (2, 1063, 697, 61, 63),
  (2, 999, 697, 60, 63),
  (3, 262, 593, 51, 51),
  (3, 402, 500, 51, 51),
];
const nav = <Tile>[
  (2, 66, 914, 51, 47),
  (2, 1171, 351, 49, 49),
  (2, 241, 877, 123, 124),
  (2, 1242, 422, 47, 46),
  (2, 1175, 420, 44, 48),
];
const camp = (3, 654.0, 105.0, 159.0, 149.0);
const covers = <Tile>[
  (2, 288, 316, 218, 218),
  (3, 11, 53, 204, 212),
  (2, 889, 322, 181, 211),
  (3, 1029, 63, 196, 152),
  camp,
  (3, 661, 876, 84, 99),
];
const gifts = <Tile>[
  (4, 482, 680, 98, 112),
  (4, 593, 690, 116, 103),
  (4, 724, 680, 111, 115),
  (4, 848, 680, 127, 117),
];
const bell = (2, 1311.0, 617.0, 44.0, 46.0),
    heart = (2, 1374.0, 352.0, 50.0, 47.0);

/// High-resolution independent illustrations and resolution-independent icons.
Widget art(Tile tile, double width, [double? height, bool transparent = true]) {
  String? file;
  if (tile == cat) file = 'logo';
  if (tile == camp) file = 'chat';
  if (covers.contains(tile)) {
    file = [
      'music',
      'chat',
      'party',
      'party',
      'chat',
      'music',
    ][covers.indexOf(tile)];
  }
  if (gifts.contains(tile)) file = 'gift';
  if (people.contains(tile)) {
    file = people.indexOf(tile).isEven ? 'avatar_boy' : 'avatar_girl';
  }
  if (file != null) {
    return SizedBox(
      width: width,
      height: height ?? width * tile.$5 / tile.$4,
      child: Image.asset(
        'assets/social/hd/$file.png',
        fit: BoxFit.contain,
        excludeFromSemantics: true,
        filterQuality: FilterQuality.high,
      ),
    );
  }
  final icon = tile == bell
      ? Icons.notifications_rounded
      : tile == heart
      ? Icons.favorite_rounded
      : tile == nav[0]
      ? Icons.home_rounded
      : tile == nav[1]
      ? Icons.explore_rounded
      : tile == nav[2]
      ? Icons.add_circle_rounded
      : tile == nav[3]
      ? Icons.chat_bubble_rounded
      : tile == nav[4]
      ? Icons.person_rounded
      : tile.$1 == 4
      ? Icons.auto_awesome_rounded
      : Icons.send_rounded;
  return SizedBox(
    width: width,
    height: height ?? width,
    child: Center(
      child: GlossyIcon(
        icon,
        size: width,
        color: icon == Icons.favorite_rounded
            ? pink
            : icon == Icons.notifications_rounded
            ? gold
            : violet,
      ),
    ),
  );
}

Widget frame(Widget child, Color color, [bool flip = false]) => Container(
  decoration: BoxDecoration(
    color: Colors.white,
    borderRadius: BorderRadius.circular(26),
    border: Border.all(color: color.withValues(alpha: .24)),
    boxShadow: [
      BoxShadow(
        color: color.withValues(alpha: .08),
        blurRadius: 18,
        offset: const Offset(0, 6),
      ),
    ],
  ),
  clipBehavior: Clip.antiAlias,
  child: child,
);
