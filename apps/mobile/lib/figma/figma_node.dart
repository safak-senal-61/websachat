import 'dart:convert';

import 'package:flutter/services.dart';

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
      radii = (json['rr'] as List?)
          ?.map((e) => (e as num).toDouble())
          .toList(),
      sw = (json['sw'] as String?) ?? 'F',
      sh = (json['sh'] as String?) ?? 'H',
      grow = (json['ga'] as num?)?.toDouble() ?? 0,
      layout = json['lm'] as String?,
      padding = (json['pd'] as List?)?.map((e) => (e as num).toDouble()).toList(),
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
      ];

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

  FigmaNode._copy(FigmaNode o, this.children)
    : id = o.id,
      name = o.name,
      type = o.type,
      x = o.x,
      y = o.y,
      w = o.w,
      h = o.h,
      opacity = o.opacity,
      absolute = o.absolute,
      fills = o.fills,
      strokeColor = o.strokeColor,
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
      text = o.text,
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
      rh = o.rh;

  /// A copy of [node] without direct children named in [names].
  static FigmaNode copyWithout(FigmaNode node, Set<String> names) =>
      FigmaNode._copy(node, [
        for (final c in node.children)
          if (!names.contains(c.name)) c,
      ]);

  static Color _color(String argb) => Color(int.parse(argb, radix: 16));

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
  FigmaFill(Map<String, dynamic> json)
    : kind = json['k'] as String,
      color = json['c'] == null
          ? null
          : Color(int.parse(json['c'] as String, radix: 16)),
      imageRef = json['ref'] as String?,
      stops = [
        for (final s in (json['st'] as List? ?? const []))
          (
            (s[0] as num).toDouble(),
            Color(int.parse(s[1] as String, radix: 16)),
          ),
      ];

  /// s solid, i image, g vertical gradient.
  final String kind;
  final Color? color;
  final String? imageRef;
  final List<(double, Color)> stops;
}
