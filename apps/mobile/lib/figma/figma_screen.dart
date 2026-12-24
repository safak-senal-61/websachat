import 'package:material_ui/material_ui.dart';

import '../core/theme/app_colors.dart';
import 'figma_node.dart';
import 'figma_view.dart';

final figmaBackground = WebsachatColors.dark.background;

/// Renders one exported design screen (`assets/figma/<asset>.json`) with a
/// fixed app bar, a scrolling body and a fixed bottom bar.
class FigmaScreen extends StatefulWidget {
  const FigmaScreen(
    this.asset, {
    this.hooks = const FigmaHooks(),
    this.footer,
    this.notice,
    this.showBottomBar = true,
    this.showBrand = false,
    this.stickKey,
    super.key,
  });

  final String asset;
  final FigmaHooks hooks;

  /// Extra content shown under the scrolling body (links, actions).
  final Widget? footer;

  /// Soft inline message shown above the screen content.
  final Widget? notice;

  /// Shell tabs hide the exported bottom bar in favour of the app navigation.
  final bool showBottomBar;

  /// Branding is limited to settings screens.
  final bool showBrand;

  /// When this value changes the body scrolls to its end (chat).
  final Object? stickKey;

  @override
  State<FigmaScreen> createState() => _FigmaScreenState();
}

class _FigmaScreenState extends State<FigmaScreen> {
  late Future<FigmaNode> _future = FigmaNode.load(widget.asset);
  final _scroll = ScrollController();

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(FigmaScreen old) {
    super.didUpdateWidget(old);
    if (old.asset != widget.asset) _future = FigmaNode.load(widget.asset);
    if (old.stickKey != widget.stickKey && widget.stickKey != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_scroll.hasClients) {
          _scroll.jumpTo(_scroll.position.maxScrollExtent);
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: figmaBackground,
      body: FutureBuilder<FigmaNode>(
        future: _future,
        builder: (context, snapshot) {
          final root = snapshot.data;
          if (root == null) return const SizedBox.shrink();
          return _layout(context, root);
        },
      ),
    );
  }

  Widget _layout(BuildContext context, FigmaNode root) {
    final hooks = widget.hooks;
    final barBuilder = FigmaBuilder(
      FigmaHooks(
        onLabel: hooks.onLabel,
        onName: hooks.onName,
        onId: hooks.onId,
        inputs: hooks.inputs,
        textOverrides: hooks.textOverrides,
        replace: hooks.replace,
        lists: hooks.lists,
        textById: hooks.textById,
        inputsById: hooks.inputsById,
        hideIds: hooks.hideIds,
        dimIds: hooks.dimIds,
        restyle: hooks.restyle,
        showBrand: widget.showBrand,
      ),
    );
    final builder = FigmaBuilder(
      FigmaHooks(
        onLabel: hooks.onLabel,
        onName: hooks.onName,
        onId: hooks.onId,
        inputs: hooks.inputs,
        textOverrides: hooks.textOverrides,
        replace: hooks.replace,
        lists: hooks.lists,
        textById: hooks.textById,
        inputsById: hooks.inputsById,
        hideIds: hooks.hideIds,
        dimIds: hooks.dimIds,
        restyle: hooks.restyle,
        showBrand: widget.showBrand,
      ),
    );
    FigmaNode? top, body, bottom;
    for (final c in root.children) {
      switch (c.name) {
        case 'Üst çubuk':
          top = c;
        case 'Ekran içeriği':
          body = c;
        case 'Alt çubuk':
          bottom = c;
      }
    }
    // The status bar and home indicator belong to the phone, not the app.
    FigmaNode strip(FigmaNode n) => FigmaNode.copyWithout(n, const {
      'Durum çubuğu',
      'Ana ekran göstergesi',
    });
    final topWidget = top == null ? null : barBuilder.build(strip(top));
    final bodyWidget = body == null ? null : builder.build(body);
    final bottomWidget = bottom == null || !widget.showBottomBar
        ? null
        : barBuilder.build(strip(bottom));
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520),
        child: Column(
          children: [
            if (topWidget != null)
              SafeArea(bottom: false, child: topWidget)
            else
              SafeArea(bottom: false, child: const SizedBox.shrink()),
            Expanded(
              child: SingleChildScrollView(
                controller: _scroll,
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [?widget.notice, ?bodyWidget, ?widget.footer],
                ),
              ),
            ),
            if (bottomWidget != null) SafeArea(top: false, child: bottomWidget),
          ],
        ),
      ),
    );
  }
}
