import 'package:material_ui/material_ui.dart';
import 'package:prism_ui/prism_ui.dart' as pui;

enum PrismGlassVariant { regular, pill, tinted, menu }

class PrismGlassSurface extends StatelessWidget {
  final Widget child;
  final PrismGlassVariant variant;
  final Color? tintColor;
  final BorderRadius? borderRadius;
  final bool elevated;
  final bool pressed;

  const PrismGlassSurface({
    super.key,
    required this.child,
    this.variant = PrismGlassVariant.regular,
    this.tintColor,
    this.borderRadius,
    this.elevated = true,
    this.pressed = false,
  });

  @override
  Widget build(BuildContext context) {
    final glassOn = pui.LiquidGlassScope.of(context);
    final puiScheme = pui.Theme.of(context).colorScheme;
    final matScheme = Theme.of(context).colorScheme;
    final shadows = elevated ? pui.dockShadows(puiScheme) : const <BoxShadow>[];

    if (glassOn) {
      final style = switch (variant) {
        PrismGlassVariant.regular => pui.LiquidGlassStyle.regular(puiScheme),
        PrismGlassVariant.pill => pui.LiquidGlassStyle.pill(puiScheme),
        PrismGlassVariant.tinted => pui.LiquidGlassStyle.tinted(
            puiScheme,
            tintColor ?? matScheme.primary,
          ),
        PrismGlassVariant.menu => pui.LiquidGlassStyle.menu(puiScheme),
      };

      return pui.LiquidGlass(
        style: style,
        borderRadius: borderRadius,
        shadows: shadows,
        pressed: pressed,
        child: child,
      );
    }

    final shape = RoundedSuperellipseBorder(
      borderRadius: borderRadius ?? pui.AppRadius.full,
      side: variant == PrismGlassVariant.tinted
          ? BorderSide.none
          : BorderSide(
              color: matScheme.outline.withValues(alpha: 0.9),
              width: 0.8,
            ),
    );

    final bgColor = switch (variant) {
      PrismGlassVariant.tinted => tintColor ?? matScheme.primary,
      _ => matScheme.surface.withValues(alpha: 0.96),
    };

    return DecoratedBox(
      decoration: ShapeDecoration(
        color: bgColor,
        shape: shape,
        shadows: shadows,
      ),
      child: ClipPath(
        clipper: ShapeBorderClipper(shape: shape),
        child: child,
      ),
    );
  }
}
