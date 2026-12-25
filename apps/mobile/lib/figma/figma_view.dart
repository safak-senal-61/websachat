import '../core/motion/motion_system.dart';
import '../core/widgets/pressable.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../core/widgets/wordmark.dart';
import 'figma_node.dart';
import '../core/media/media_image.dart';
import '../core/theme/app_colors.dart';
import 'figma_palette.dart';

/// A text input that replaces a placeholder text of the design.
class FigmaInput {
  const FigmaInput(
    this.controller, {
    this.obscure = false,
    this.keyboard,
    this.maxLines = 1,
    this.onSubmit,
  });

  final TextEditingController controller;
  final bool obscure;
  final TextInputType? keyboard;
  final int maxLines;
  final VoidCallback? onSubmit;
}

/// One data row of a [FigmaList].
class FigmaItem {
  const FigmaItem({
    this.texts = const [],
    this.seed,
    this.onTap,
    this.taps = const {},
    this.variant = 0,
    this.dim = false,
    this.dropMedia = false,
    this.imageUrls = const [],
    this.imageFit,
    this.avatarUrl,
  });

  /// Replacement texts in depth-first order; null keeps the template text.
  final List<String?> texts;
  final String? seed;
  final VoidCallback? onTap;

  /// Handlers for inner frames by frame name.
  final Map<String, VoidCallback> taps;

  /// Index into [FigmaList.templates].
  final int variant;
  final bool dim;
  final bool dropMedia;

  /// Remote image URLs for image-filled rectangles in template order.
  final List<String> imageUrls;

  /// Box fit for remote images: `cover` or `contain`.
  final String? imageFit;

  /// Remote avatar image for portrait nodes.
  final String? avatarUrl;
}

/// Replaces the children `[from, to)` of a container with one clone of a
/// template child per item.
class FigmaList {
  const FigmaList({
    required this.templates,
    required this.items,
    this.from = 0,
    int? to,
    this.empty,
    this.scroll = false,
    this.extras = const [],
  }) : to = to ?? from + 1;

  /// Templates from other screens, addressed after the container's own
  /// children (index `children.length + n`).
  final List<FigmaNode> extras;

  /// Indexes (in the original container) of the template children.
  final List<int> templates;
  final int from;
  final int to;
  final List<FigmaItem> items;
  final String? empty;

  /// Scrolls a horizontal row sideways when it overflows.
  final bool scroll;

  FigmaNode apply(FigmaNode container) {
    final kids = container.children;
    final built = <FigmaNode>[];
    for (var i = 0; i < items.length; i++) {
      final item = items[i];
      final at = templates[item.variant.clamp(0, templates.length - 1)];
      final tpl = at < kids.length ? kids[at] : extras[at - kids.length];
      var node = tpl.instantiate(
        texts: item.texts,
        seed: item.seed,
        onTap: item.onTap,
        taps: item.taps,
        dropMedia: item.dropMedia,
        imageUrls: item.imageUrls,
        imageFit: item.imageFit,
        avatarUrl: item.avatarUrl,
      );
      if (item.dim) node = node.dimmed();
      // Repeated rows enter with a short staggered reveal.
      built.add(node.revealed(i));
    }
    if (built.isEmpty && empty != null) built.add(FigmaNode.note(empty!));
    return container.withChildren([
      ...kids.sublist(0, from),
      ...built,
      ...kids.sublist(to.clamp(from, kids.length)),
    ]);
  }
}

/// Interaction points attached to a design by label or node id.
class FigmaHooks {
  const FigmaHooks({
    this.onLabel = const {},
    this.onId = const {},
    this.onName = const {},
    this.inputs = const {},
    this.textOverrides = const {},
    this.replace = const {},
    this.lists = const {},
    this.textById = const {},
    this.inputsById = const {},
    this.hideIds = const {},
    this.dimIds = const {},
    this.restyle = const {},
    this.showBrand = false,
  });

  /// Selected (true) or unselected (false) look for option tiles by id.
  final Map<String, bool> restyle;

  /// Shows the app wordmark/logo in design nodes that contain branding.
  final bool showBrand;

  /// Nodes that are not drawn.
  final Set<String> hideIds;

  /// Nodes drawn faded (unselected options).
  final Set<String> dimIds;

  /// Data lists by container node id.
  final Map<String, List<FigmaList>> lists;

  /// Replacement strings by text node id.
  final Map<String, String> textById;

  /// Text inputs by text node id.
  final Map<String, FigmaInput> inputsById;

  /// Tap handlers by the joined text of a frame (`a|b`). The outermost
  /// matching frame that is no taller than 140 logical pixels gets the tap.
  final Map<String, VoidCallback> onLabel;

  /// Tap handlers by frame name (every frame with that name).
  final Map<String, VoidCallback> onName;

  /// Tap handlers by Figma node id.
  final Map<String, VoidCallback> onId;

  /// Text inputs by placeholder text.
  final Map<String, FigmaInput> inputs;

  /// Replacement strings by original text.
  final Map<String, String> textOverrides;

  /// Replaces whole nodes by id.
  final Map<String, Widget Function(FigmaNode node)> replace;
}

/// Builds Flutter widgets from an exported Figma node tree.
class FigmaBuilder {
  FigmaBuilder(this.hooks);

  final FigmaHooks hooks;
  final _usedLabels = <String>{};
  FigmaNode? _scrollNode;

  Widget build(FigmaNode source, {String? parentLayout}) {
    if (hooks.hideIds.contains(source.id)) return const SizedBox.shrink();
    final lists = hooks.lists[source.id];
    var node = source;
    var scroll = false;
    if (lists != null) {
      final ordered = [...lists]..sort((a, b) => b.from.compareTo(a.from));
      for (final l in ordered) {
        node = l.apply(node);
        scroll = scroll || l.scroll;
      }
    }
    final style = hooks.restyle[source.id];
    if (style != null) {
      node = style
          ? node.restyled(FigmaPalette.map(const Color(0xFF293025)), FigmaPalette.map(const Color(0xFF829348)))
          : node.restyled(FigmaPalette.map(const Color(0xFF211E2D)), FigmaPalette.map(const Color(0xFF3B344A)));
    }
    final custom = hooks.replace[node.id];
    final outer = _scrollNode;
    if (scroll) _scrollNode = node;
    Widget child = custom != null ? custom(node) : _content(node);
    _scrollNode = outer;
    if (scroll) {
      child = SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: child,
      );
    }
    child = _tap(node, child);
    if (hooks.dimIds.contains(source.id)) {
      child = Opacity(opacity: 0.4, child: child);
    }
    if (node.opacity < 1) child = Opacity(opacity: node.opacity, child: child);
    if (node.revealIndex != null) {
      child = StaggeredReveal(
        index: node.revealIndex!,
        offset: const Offset(0, 0.06),
        child: child,
      );
    }
    return child;
  }

  Widget _tap(FigmaNode node, Widget child) {
    VoidCallback? handler = node.tap ?? hooks.onId[node.id];
    if (handler == null && node.type == 'F') handler = hooks.onName[node.name];
    if (handler == null &&
        node.type == 'F' &&
        node.h <= 400 &&
        !_usedLabels.contains(node.label)) {
      var found = hooks.onLabel[node.label];
      if (found == null) {
        for (final e in hooks.onLabel.entries) {
          if (e.key.endsWith('*') &&
              node.label.startsWith(e.key.substring(0, e.key.length - 1))) {
            found = e.value;
            break;
          }
        }
      }
      if (found != null) {
        _usedLabels.add(node.label);
        handler = found;
      }
    }
    if (handler == null) return child;
    // Büyük kartlar neredeyse hiç küçülmez; küçük düğmeler belirgin basılır.
    final big = node.w * node.h > 60000;
    return Pressable(
      onTap: handler,
      pressedScale: big ? 0.985 : 0.93,
      haptic: !big,
      child: child,
    );
  }

  Widget _content(FigmaNode n) {
    // Branding belongs only on settings; keep generated screen data untouched
    // but do not repeat the logo across every exported surface.
    if (n.name == 'Yankı imzası') {
      if (!hooks.showBrand) return const SizedBox.shrink();
      return Wordmark(fontSize: (n.h * .8).clamp(14, 24).toDouble());
    }
    if (n.name == 'Yankı işareti' || n.name == 'Alt imza') {
      if (!hooks.showBrand) return const SizedBox.shrink();
      return Image.asset(
        'assets/images/websachat_logo.webp',
        width: n.w,
        height: n.h,
        fit: BoxFit.contain,
        semanticLabel: 'Websachat logosu',
      );
    }
    if (n.avatarSeed != null || n.avatarUrl != null) return _avatar(n);
    switch (n.type) {
      case 'T':
        return _text(n);
      case 'V':
        return _vector(n);
      default:
        return _box(n);
    }
  }

  // ---- vectors -----------------------------------------------------------

  Widget _vector(FigmaNode n) {
    return SizedBox(
      width: n.w,
      height: n.h,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
            left: n.dx,
            top: n.dy,
            width: n.rw == 0 ? n.w : n.rw,
            height: n.rh == 0 ? n.h : n.rh,
            child: SvgPicture.asset(n.svgAsset, fit: BoxFit.fill),
          ),
        ],
      ),
    );
  }

  // ---- text --------------------------------------------------------------

  TextStyle _style(FigmaNode n, {Color? color}) => TextStyle(
    fontFamily: n.fontFamily,
    fontWeight: FontWeight.values[(n.fontWeight ~/ 100 - 1).clamp(0, 8)],
    fontSize: n.fontSize,
    height: n.lineHeight == 0 ? null : n.lineHeight / n.fontSize,
    letterSpacing: n.letterSpacing,
    color: color ?? n.textColor,
    leadingDistribution: TextLeadingDistribution.even,
    decoration: TextDecoration.none,
  );

  Widget _avatar(FigmaNode n) {
    final avatarUrl = n.avatarUrl;
    if (avatarUrl != null && avatarUrl.isNotEmpty) {
      return ClipOval(
        child: mediaImage(
          avatarUrl,
          width: n.w,
          height: n.h,
          fit: BoxFit.cover,
          gaplessPlayback: true,
          errorBuilder: (_, _, _) => _avatarFallback(n),
        ),
      );
    }
    return _avatarFallback(n);
  }

  Widget _avatarFallback(FigmaNode n) {
    final seed = (n.avatarSeed ?? '').trim();
    final initial = seed.isEmpty ? '?' : seed.characters.first.toUpperCase();
    const palette = FigmaPalette.avatarTones;
    final color = palette[seed.codeUnits.fold<int>(0, (a, b) => a + b) % 5];
    return Container(
      width: n.w,
      height: n.h,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      child: Text(
        initial,
        style: TextStyle(
          color: WebsachatColors.dark.background,
          fontFamily: 'Inter',
          fontWeight: FontWeight.w700,
          fontSize: (n.h * 0.4).clamp(10, 28).toDouble(),
          decoration: TextDecoration.none,
        ),
      ),
    );
  }

  Widget _text(FigmaNode n) {
    final input = hooks.inputsById[n.id] ?? hooks.inputs[n.text];
    if (input != null) return _input(n, input);
    var value =
        hooks.textById[n.id] ?? hooks.textOverrides[n.text] ?? n.text ?? '';
    if (n.upper) value = value.toUpperCase();
    final wraps = n.autoResize == 'HEIGHT' || n.autoResize == 'NONE';
    final text = Text(
      value,
      style: _style(n),
      softWrap: wraps,
      overflow: TextOverflow.visible,
      textAlign: const [
        TextAlign.left,
        TextAlign.center,
        TextAlign.right,
      ][n.textAlign],
    );
    if (n.autoResize == 'NONE') {
      return SizedBox(width: n.w, height: n.h, child: text);
    }
    return text;
  }

  Widget _input(FigmaNode n, FigmaInput input) {
    final hint = _style(n);
    final field = TextField(
      controller: input.controller,
      obscureText: input.obscure,
      keyboardType: input.keyboard,
      maxLines: input.obscure ? 1 : input.maxLines,
      minLines: 1,
      cursorColor: WebsachatColors.dark.accent,
      style: hint.copyWith(color: WebsachatColors.dark.textPrimary),
      onSubmitted: (_) => input.onSubmit?.call(),
      decoration: InputDecoration.collapsed(
        hintText: hooks.textOverrides[n.text] ?? n.text,
        hintStyle: hint,
      ),
    );
    return LayoutBuilder(
      builder: (_, c) => c.maxWidth.isFinite
          ? field
          : SizedBox(width: n.w < 200 ? 200 : n.w, child: field),
    );
  }

  // ---- boxes -------------------------------------------------------------

  BorderRadius? _radius(FigmaNode n) {
    if (n.type == 'E') return null;
    final r = n.radii;
    if (r != null && r.length == 4) {
      return BorderRadius.only(
        topLeft: Radius.circular(r[0]),
        topRight: Radius.circular(r[1]),
        bottomRight: Radius.circular(r[2]),
        bottomLeft: Radius.circular(r[3]),
      );
    }
    return n.radius > 0 ? BorderRadius.circular(n.radius) : null;
  }

  BoxDecoration _fillDecoration(FigmaNode n, FigmaFill fill) {
    final shape = n.type == 'E' ? BoxShape.circle : BoxShape.rectangle;
    final radius = shape == BoxShape.circle ? null : _radius(n);
    switch (fill.kind) {
      case 's':
        return BoxDecoration(
          color: fill.color,
          shape: shape,
          borderRadius: radius,
        );
      case 'i':
        return BoxDecoration(
          shape: shape,
          borderRadius: radius,
          image: DecorationImage(
            image: n.imageUrl == null
                ? AssetImage('assets/figma/img/${fill.imageRef}.jpg')
                : mediaImageProvider(n.imageUrl!),
            fit: n.imageFit == 'contain' ? BoxFit.contain : BoxFit.cover,
          ),
        );
      default:
        return BoxDecoration(
          shape: shape,
          borderRadius: radius,
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [for (final s in fill.stops) s.$2],
            stops: [for (final s in fill.stops) s.$1],
          ),
        );
    }
  }

  Widget _box(FigmaNode n) {
    final radius = _radius(n);
    final isCircle = n.type == 'E';
    final border = n.strokeColor == null
        ? null
        : BoxDecoration(
            shape: isCircle ? BoxShape.circle : BoxShape.rectangle,
            borderRadius: isCircle ? null : radius,
            border: Border.all(color: n.strokeColor!, width: n.strokeWidth),
          );

    Widget? inner = _inner(n);
    final padding = n.padding;
    if (inner != null && padding != null) {
      inner = Padding(
        padding: EdgeInsets.fromLTRB(
          padding[3],
          padding[0],
          padding[1],
          padding[2],
        ),
        child: inner,
      );
    }
    final fills = n.fills;
    Widget? imageLayer(FigmaFill f) {
      if (f.kind != 'i' || n.imageUrl == null) return null;
      return mediaImage(
        n.imageUrl!,
        fit: n.imageFit == 'contain' ? BoxFit.contain : BoxFit.cover,
        gaplessPlayback: true,
        errorBuilder: (_, _, _) => const SizedBox.shrink(),
      );
    }

    BoxDecoration? decoration;
    Widget? layers;
    if (fills.length == 1) {
      final img = imageLayer(fills.first);
      if (img != null) {
        layers = Stack(
          fit: StackFit.passthrough,
          children: [
            Positioned.fill(child: img),
            ?inner,
          ],
        );
        inner = null;
      } else {
        decoration = _fillDecoration(n, fills.first);
      }
    } else if (fills.length > 1) {
      layers = Stack(
        fit: StackFit.passthrough,
        children: [
          for (final f in fills)
            Positioned.fill(
              child: imageLayer(f) ?? DecoratedBox(decoration: _fillDecoration(n, f)),
            ),
          ?inner,
        ],
      );
      inner = null;
    }

    Widget content = layers ?? inner ?? const SizedBox.shrink();

    final clips = n.clip || radius != null || isCircle;
    Widget box = Container(
      decoration: decoration ?? (clips ? const BoxDecoration() : null),
      foregroundDecoration: border,
      clipBehavior: clips ? Clip.antiAlias : Clip.none,
      child: n.type == 'F' || layers != null ? content : null,
    );
    if (n.type != 'F') {
      return SizedBox(width: n.w, height: n.h, child: box);
    }
    return box;
  }

  Widget? _inner(FigmaNode n) {
    if (n.type != 'F' || n.children.isEmpty) return null;
    if (n.layout == null) {
      return Stack(
        clipBehavior: Clip.hardEdge,
        children: [
          for (final c in n.children)
            Positioned(
              left: c.x,
              top: c.y,
              width:
                  c.type == 'F' ||
                      c.type == 'R' ||
                      c.type == 'E' ||
                      c.type == 'V'
                  ? c.w
                  : null,
              height:
                  c.type == 'F' ||
                      c.type == 'R' ||
                      c.type == 'E' ||
                      c.type == 'V'
                  ? c.h
                  : null,
              child: build(c),
            ),
        ],
      );
    }
    final horizontal = n.layout == 'H';
    final flowing = [
      for (final c in n.children)
        if (!c.absolute) c,
    ];
    final overlay = [
      for (final c in n.children)
        if (c.absolute) c,
    ];

    final kids = <Widget>[for (final c in flowing) _place(n, c, build(c))];
    // A hug-width column with fill children: children match the widest one.
    final stretchCol =
        !horizontal && n.sw == 'H' && flowing.any((c) => c.sw == 'F');
    final main = switch (n.primary) {
      'CENTER' => MainAxisAlignment.center,
      'MAX' => MainAxisAlignment.end,
      'SPACE_BETWEEN' => MainAxisAlignment.spaceBetween,
      _ => MainAxisAlignment.start,
    };
    final cross = stretchCol
        ? CrossAxisAlignment.stretch
        : n.counter == 'CENTER'
        ? CrossAxisAlignment.center
        : n.counter == 'MAX'
        ? CrossAxisAlignment.end
        : CrossAxisAlignment.start;
    final fillsMain = horizontal ? n.sw != 'H' : n.sh != 'H';
    Widget flex = horizontal
        ? Row(
            mainAxisSize: fillsMain ? MainAxisSize.max : MainAxisSize.min,
            mainAxisAlignment: main,
            crossAxisAlignment: cross,
            spacing: n.spacing,
            children: kids,
          )
        : Column(
            mainAxisSize: fillsMain ? MainAxisSize.max : MainAxisSize.min,
            mainAxisAlignment: main,
            crossAxisAlignment: cross,
            spacing: n.spacing,
            children: kids,
          );
    if (overlay.isEmpty) return flex;
    return Stack(
      clipBehavior: Clip.hardEdge,
      children: [
        flex,
        for (final c in overlay)
          Positioned(
            left: c.x,
            top: c.y,
            width: c.w,
            height: c.h,
            child: build(c),
          ),
      ],
    );
  }

  /// Applies the child's sizing rules inside its auto-layout parent.
  Widget _place(FigmaNode parent, FigmaNode c, Widget child) {
    final inRow = parent.layout == 'H';
    final hugParent = parent.sw == 'H';
    final textLike = c.type == 'T';
    final fixedW =
        c.sw == 'X' && !(textLike && c.autoResize == 'WIDTH_AND_HEIGHT');
    if (inRow) {
      if (c.sw == 'F' && (hugParent || identical(parent, _scrollNode))) {
        return _fixH(c, child);
      }
      if (c.sw == 'F') {
        return Expanded(
          flex: c.grow > 0 ? c.grow.round() : 1,
          child: _fixH(c, child),
        );
      }
      if (c.sw == 'X' && c.type != 'T') {
        return SizedBox(width: c.w, child: _fixH(c, child));
      }
      if (textLike && c.sw == 'X' && c.autoResize == 'HEIGHT') {
        return SizedBox(width: c.w, child: child);
      }
      return _fixH(c, child);
    }
    // Column
    if (hugParent) {
      final centered = parent.counter == 'CENTER';
      final stretched = parent.children.any((k) => k.sw == 'F');
      if (c.sw == 'F') return _fixH(c, child);
      if (stretched) {
        return Align(
          alignment: centered ? Alignment.topCenter : Alignment.topLeft,
          child: c.sw == 'X' && c.type != 'T'
              ? SizedBox(width: c.w, child: _fixH(c, child))
              : _fixH(c, child),
        );
      }
    }
    if (c.sw == 'F') {
      return LayoutBuilder(
        builder: (context, box) => SizedBox(
          width: box.maxWidth.isFinite ? box.maxWidth : null,
          child: _fixH(c, child),
        ),
      );
    }
    if (fixedW && c.type != 'T') {
      return SizedBox(width: c.w, child: _fixH(c, child));
    }
    if (textLike && c.sw == 'X' && c.autoResize == 'HEIGHT') {
      return SizedBox(width: c.w, child: child);
    }
    return _fixH(c, child);
  }

  Widget _fixH(FigmaNode c, Widget child) {
    if (c.type == 'T' || c.type == 'V') return child;
    if (c.sh == 'X') return SizedBox(height: c.h, child: child);
    return child;
  }
}
