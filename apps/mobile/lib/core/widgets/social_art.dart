import 'package:material_ui/material_ui.dart';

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

/// The supplied boards are 1536 × 1024. Scale the source rectangle into
/// the available space and share Flutter's decoded asset across tiles.
Widget art(Tile tile, double width, [double? height, bool transparent = true]) {
  final (sheet, x, y, w, h) = tile;
  return SizedBox(
    width: width,
    height: height ?? width * h / w,
    child: LayoutBuilder(
      builder: (_, box) {
        final sx = box.maxWidth / w, sy = box.maxHeight / h;
        final image = Image.asset(
          'assets/social/art$sheet.png',
          fit: BoxFit.fill,
          excludeFromSemantics: true,
          filterQuality: FilterQuality.medium,
        );
        return ClipRect(
          child: Stack(
            children: [
              Positioned(
                left: -x * sx,
                top: -y * sy,
                width: 1536 * sx,
                height: 1024 * sy,
                child: transparent
                    ? ColorFiltered(
                        colorFilter: const ColorFilter.matrix([
                          1,
                          0,
                          0,
                          0,
                          0,
                          0,
                          1,
                          0,
                          0,
                          0,
                          0,
                          0,
                          1,
                          0,
                          0,
                          2,
                          2,
                          1,
                          0,
                          -119,
                        ]),
                        child: image,
                      )
                    : image,
              ),
            ],
          ),
        );
      },
    ),
  );
}

class Cut extends CustomClipper<Path> {
  final bool flip;
  Cut([this.flip = false]);
  @override
  Path getClip(Size s) {
    final w = s.width, h = s.height;
    return Path()
      ..moveTo(0, 12)
      ..lineTo(11, 3)
      ..lineTo(w * .4, flip ? 0 : 4)
      ..lineTo(w * .46, flip ? 4 : 2)
      ..lineTo(w - 14, 0)
      ..lineTo(w, 10)
      ..lineTo(w - 2, h * .66)
      ..lineTo(w - 5, h * .7)
      ..lineTo(w, h * .74)
      ..lineTo(w - 3, h - 11)
      ..lineTo(w - 14, h)
      ..lineTo(w * .55, h - 3)
      ..lineTo(10, h)
      ..lineTo(1, h - 10)
      ..close();
  }

  @override
  bool shouldReclip(Cut old) => old.flip != flip;
}

Widget frame(Widget child, Color color, [bool flip = false]) => ClipPath(
  clipper: Cut(flip),
  child: ColoredBox(
    color: color,
    child: Padding(
      padding: const EdgeInsets.all(1.6),
      child: ClipPath(clipper: Cut(flip), child: child),
    ),
  ),
);
