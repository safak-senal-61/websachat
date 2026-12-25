import 'dart:convert';

import 'package:flutter/services.dart';

import 'figma_palette.dart';

/// A node of the exported Figma design (see `assets/figma/sNN.json`).
class FigmaNode {
  FigmaNode(Map<String, dynamic> json)
    : id = json['id'] as String,
      name = json['n'] as String,
      type = json['t'] as String,
      x = (json['x'] as num?)?.toDouble() ?? 0,
      y = (json['y'] as num?)?.toDouble() ?? 0,
      w = (json['w'] as num).toDouble(),
      h = (json['h'] as num).toDouble(),
      opacity = (json['op'] as num?)?.toDouble() ?? 1,
      absolute = json['abs'] == 1,
      fills = [
        for (final f in (json['fl'] as List? ?? const []))
          FigmaFill(f as Map<String, dynamic>),
      ],
      strokeColor = json['sk'] == null
          ? null
          : _color((json['sk'] as Map)['c'] as String),
      strokeWidth = ((json['sk'] as Map?)?['w'] as num?)?.toDouble() ?? 0,
      radius = (json['r'] as num?)?.toDouble() ?? 0,
      radii = (json['rr'] as List?)?.map((e) => (e as num).toDouble()).toList(),
      sw = (json['sw'] as String?) ?? 'F',
      sh = (json['sh'] as String?) ?? 'H',
      grow = (json['ga'] as num?)?.toDouble() ?? 0,
      layout = json['lm'] as String?,
      padding = (json['pd'] as List?)
          ?.map((e) => (e as num).toDouble())
          .toList(),
      spacing = (json['sp'] as num?)?.toDouble() ?? 0,
      primary = (json['pa'] as String?) ?? 'MIN',
      counter = (json['ca'] as String?) ?? 'MIN',
      clip = json['cl'] == 1,
      text = json['s'] as String?,
      fontFamily = json['ff'] as String?,
      fontWeight = (json['fw'] as num?)?.toInt() ?? 400,
      fontSize = (json['fs'] as num?)?.toDouble() ?? 14,
      lineHeight = (json['lh'] as num?)?.toDouble() ?? 0,
      letterSpacing = (json['ls'] as num?)?.toDouble() ?? 0,
      textColor = json['c'] == null ? null : _color(json['c'] as String),
      autoResize = (json['ar'] as String?) ?? '',
      textAlign = (json['ta'] as num?)?.toInt() ?? 0,
      upper = json['tc'] == 'UPPER',
      dx = (json['dx'] as num?)?.toDouble() ?? 0,
      dy = (json['dy'] as num?)?.toDouble() ?? 0,
      rw = (json['rw'] as num?)?.toDouble() ?? 0,
      rh = (json['rh'] as num?)?.toDouble() ?? 0,
      children = [
        for (final c in (json['ch'] as List? ?? const []))
          FigmaNode(c as Map<String, dynamic>),
      ],
      tap = null,
      avatarSeed = null,
      imageUrl = null,
      imageFit = null,
      avatarUrl = null,
      revealIndex = null;

  final String id;
  final String name;

  /// F frame, R rectangle, E ellipse, T text, V vector.
  final String type;
  final double x, y, w, h, opacity;
  final bool absolute;
  final List<FigmaFill> fills;
  final Color? strokeColor;
  final double strokeWidth;
  final double radius;
  final List<double>? radii;

  /// Horizontal / vertical sizing: F fill, X fixed, H hug.
  final String sw, sh;
  final double grow;

  /// H, V or null (absolute positioned children).
  final String? layout;
  final List<double>? padding;
  final double spacing;
  final String primary, counter;
  final bool clip;
  final String? text;
  final String? fontFamily;
  final int fontWeight;
  final double fontSize, lineHeight, letterSpacing;
  final Color? textColor;
  final String autoResize;
  final int textAlign;
  final bool upper;
  final double dx, dy, rw, rh;
  final List<FigmaNode> children;

  /// All text below this node, joined with `|`.
  late final String label = type == 'T'
      ? (text ?? '')
      : children.map((c) => c.label).where((t) => t.isNotEmpty).join('|');

  String get svgAsset => 'assets/figma/svg/${id.replaceAll(':', '_')}.svg';

  FigmaNode._copy(
    FigmaNode o, {
    required this.children,
    String? text,
    VoidCallback? tap,
    this.avatarSeed,
    String? imageUrl,
    String? imageFit,
    String? avatarUrl,
    double? opacity,
    List<FigmaFill>? fills,
    Color? strokeColor,
    this.revealIndex,
  }) : id = o.id,
       name = o.name,
       type = o.type,
       x = o.x,
       y = o.y,
       w = o.w,
       h = o.h,
       opacity = opacity ?? o.opacity,
       absolute = o.absolute,
       fills = fills ?? o.fills,
       strokeColor = strokeColor ?? o.strokeColor,
       strokeWidth = o.strokeWidth,
       radius = o.radius,
       radii = o.radii,
       sw = o.sw,
       sh = o.sh,
       grow = o.grow,
       layout = o.layout,
       padding = o.padding,
       spacing = o.spacing,
       primary = o.primary,
       counter = o.counter,
       clip = o.clip,
       text = text ?? o.text,
       fontFamily = o.fontFamily,
       fontWeight = o.fontWeight,
       fontSize = o.fontSize,
       lineHeight = o.lineHeight,
       letterSpacing = o.letterSpacing,
       textColor = o.textColor,
       autoResize = o.autoResize,
       textAlign = o.textAlign,
       upper = o.upper,
       dx = o.dx,
       dy = o.dy,
       rw = o.rw,
       rh = o.rh,
       tap = tap ?? o.tap,
       imageUrl = imageUrl ?? o.imageUrl,
       imageFit = imageFit ?? o.imageFit,
       avatarUrl = avatarUrl ?? o.avatarUrl;

  /// Tap attached to this node by a data list.
  final VoidCallback? tap;

  /// When set, the node renders as an initials avatar instead of its image.
  final String? avatarSeed;

  /// Remote image used instead of the exported Figma image fill.
  final String? imageUrl;

  /// Box fit for [imageUrl]: `cover` (default) or `contain`.
  final String? imageFit;

  /// Remote avatar image used instead of initials for a portrait node.
  final String? avatarUrl;

  /// Position inside a data list. The renderer uses it to stagger the
  /// entrance animation of repeated rows.
  final int? revealIndex;

  bool get hasImage => fills.any((f) => f.kind == 'i');

  /// A copy of [node] without direct children named in [names].
  static FigmaNode copyWithout(FigmaNode node, Set<String> names) =>
      FigmaNode._copy(
        node,
        children: [
          for (final c in node.children)
            if (!names.contains(c.name)) c,
        ],
      );

  /// Same node with the fill and border of another selection state.
  FigmaNode restyled(Color fill, Color stroke) => FigmaNode._copy(
    this,
    children: children,
    fills: [FigmaFill.solid(fill)],
    strokeColor: stroke,
  );

  FigmaNode dimmed() =>
      FigmaNode._copy(this, children: children, opacity: 0.45);

  FigmaNode withChildren(List<FigmaNode> list) =>
      FigmaNode._copy(this, children: list);

  /// Same node marked as the [index]-th item of a data list.
  FigmaNode revealed(int index) =>
      FigmaNode._copy(this, children: children, revealIndex: index);

  /// A plain text node, for empty states.
  factory FigmaNode.note(String value) => FigmaNode({
    'id': 'note',
    'n': 'note',
    't': 'T',
    'w': 300,
    'h': 20,
    'sw': 'F',
    'sh': 'H',
    's': value,
    'ff': 'Inter',
    'fw': 400,
    'fs': 14,
    'lh': 20,
    'c': 'FFBFB7CF',
    'ar': 'HEIGHT',
    'ta': 1,
  });

  /// A data-bound clone: texts are replaced in depth-first order (null keeps
  /// the original), portraits become initials of [seed], frames named in
  /// [taps] and the root get tap handlers.
  FigmaNode instantiate({
    List<String?> texts = const [],
    String? seed,
    VoidCallback? onTap,
    Map<String, VoidCallback> taps = const {},
    bool dropMedia = false,
    List<String> imageUrls = const [],
    String? imageFit,
    String? avatarUrl,
  }) {
    var index = 0;
    var imageIndex = 0;
    FigmaNode walk(FigmaNode n, bool root) {
      if (n.type == 'T') {
        final value = index < texts.length ? texts[index] : null;
        index++;
        return FigmaNode._copy(
          n,
          children: const [],
          text: value,
          tap: taps[n.name],
        );
      }
      final portrait = seed != null && n.name.contains('portre');
      final isImage = n.type == 'R' && n.hasImage && !n.name.contains('portre');
      final imageUrl = isImage && imageIndex < imageUrls.length
          ? imageUrls[imageIndex++]
          : null;
      final kids = <FigmaNode>[];
      if (!portrait) {
        for (final c in n.children) {
          if (dropMedia &&
              c.type == 'R' &&
              c.hasImage &&
              !c.name.contains('portre')) {
            continue;
          }
          kids.add(walk(c, false));
        }
      }
      return FigmaNode._copy(
        n,
        children: kids,
        tap: root ? onTap : taps[n.name],
        avatarSeed: portrait ? seed : null,
        imageUrl: imageUrl,
        imageFit: imageFit,
        avatarUrl: portrait ? avatarUrl : null,
      );
    }

    return walk(this, true);
  }

  static Color _color(String argb) => FigmaPalette.parse(argb);

  static final _cache = <String, Future<FigmaNode>>{};

  /// Loads and caches a screen such as `s05`.
  static Future<FigmaNode> load(String screen) => _cache.putIfAbsent(
    screen,
    () async => FigmaNode(
      jsonDecode(await rootBundle.loadString('assets/figma/$screen.json'))
          as Map<String, dynamic>,
    ),
  );
}

class FigmaFill {
  FigmaFill.solid(Color value)
    : kind = 's',
      color = value,
      imageRef = null,
      stops = const [];

  FigmaFill(Map<String, dynamic> json)
    : kind = json['k'] as String,
      color = json['c'] == null
          ? null
          : FigmaPalette.parse(json['c'] as String),
      imageRef = json['ref'] as String?,
      stops = [
        for (final s in (json['st'] as List? ?? const []))
          (
            (s[0] as num).toDouble(),
            FigmaPalette.parse(s[1] as String),
          ),
      ];

  /// s solid, i image, g vertical gradient.
  final String kind;
  final Color? color;
  final String? imageRef;
  final List<(double, Color)> stops;
}
