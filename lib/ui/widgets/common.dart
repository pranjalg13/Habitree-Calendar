import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import '../theme.dart';
import 'icons.dart';

enum ButtonKind { main, line, quiet }

class HbButton extends StatelessWidget {
  const HbButton(
    this.label, {
    super.key,
    required this.onPressed,
    this.kind = ButtonKind.main,
    this.icon,
    this.busy = false,
  });
  final String label;
  final VoidCallback? onPressed;
  final ButtonKind kind;
  final String? icon;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final c = context.hb;
    final main = kind == ButtonKind.main;
    final color = switch (kind) {
      ButtonKind.main => c.onPrimary,
      ButtonKind.line => c.ink,
      ButtonKind.quiet => c.primary,
    };
    final style = ButtonStyle(
      minimumSize: WidgetStatePropertyAll(Size.fromHeight(main ? 54 : 48)),
      padding: const WidgetStatePropertyAll(EdgeInsets.symmetric(horizontal: 24, vertical: 6)),
      backgroundColor: WidgetStateProperty.resolveWith(
        (s) => !main
            ? Colors.transparent
            : s.contains(WidgetState.disabled)
            ? c.edge
            : c.primary,
      ),
      foregroundColor: WidgetStatePropertyAll(color),
      elevation: const WidgetStatePropertyAll(0),
      shape: const WidgetStatePropertyAll(StadiumBorder()),
      side: WidgetStatePropertyAll(
        kind == ButtonKind.line ? BorderSide(color: c.edge, width: 1.5) : BorderSide.none,
      ),
      textStyle: WidgetStatePropertyAll(display(main ? 18 : 17)),
    );
    return TextButton(
      style: style,
      onPressed: busy ? null : onPressed,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (busy)
            Padding(
              padding: const EdgeInsets.only(right: 10),
              child: SizedBox.square(
                dimension: 20,
                child: CircularProgressIndicator(strokeWidth: 2.5, color: color),
              ),
            )
          else if (icon != null)
            Padding(
              padding: const EdgeInsets.only(right: 10),
              child: HbIcon(icon!, size: 22, color: color, stroke: 2.4),
            ),
          Flexible(child: Text(label, textAlign: TextAlign.center)),
        ],
      ),
    );
  }
}

/// A square 48 pixel button that holds one icon.
class HbIconButton extends StatelessWidget {
  const HbIconButton(
    this.icon, {
    super.key,
    required this.label,
    required this.onPressed,
    this.stroke = 2,
  });
  final String icon;
  final String label;
  final VoidCallback? onPressed;
  final double stroke;

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: label,
    onPressed: onPressed,
    constraints: const BoxConstraints.tightFor(width: 48, height: 48),
    icon: HbIcon(
      icon,
      stroke: stroke,
      color: onPressed == null ? context.hb.line : context.hb.ink,
    ),
  );
}

/// Title with a back arrow, for pages opened from another page.
class PageHeader extends StatelessWidget {
  const PageHeader(this.title, {super.key});
  final String title;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(12, 10, 12, 6),
    child: Row(
      children: [
        HbIconButton(
          'back',
          label: L10n.of(context).back,
          onPressed: () => Navigator.maybePop(context),
        ),
        const SizedBox(width: 4),
        Expanded(
          child: Semantics(header: true, child: Text(title, style: display(24))),
        ),
      ],
    ),
  );
}

/// Large title of a tab.
class TabTitle extends StatelessWidget {
  const TabTitle(this.title, {super.key});
  final String title;

  @override
  Widget build(BuildContext context) => Semantics(
    header: true,
    child: Text(title, style: display(28, weight: 700)),
  );
}

class SectionTitle extends StatelessWidget {
  const SectionTitle(this.title, {super.key, this.size = 19, this.color});
  final String title;
  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) => Semantics(
    header: true,
    child: Text(title, style: display(size, height: 1.3, color: color)),
  );
}

/// Fills the screen, keeps [bottom] at the foot, and scrolls when the text is large or
/// the screen is short. Content stays a comfortable width on tablets.
class FillScroll extends StatelessWidget {
  const FillScroll({
    super.key,
    required this.children,
    this.bottom = const [],
    this.padding = EdgeInsets.zero,
  });
  final List<Widget> children;
  final List<Widget> bottom;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) => SingleChildScrollView(
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: box.maxHeight),
        child: Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: 600, minHeight: box.maxHeight),
            child: Padding(
              padding: padding,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children),
                  if (bottom.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: bottom,
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

void showNote(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}

/// Waits for a change to be saved, and says so if it was not.
Future<bool> saved(BuildContext context, Future<void> work) async {
  try {
    await work;
    return true;
  } catch (e) {
    debugPrint('Save failed: $e');
    if (context.mounted) showNote(context, L10n.of(context).saveFailed);
    return false;
  }
}

void open(BuildContext context, Widget page) =>
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));
