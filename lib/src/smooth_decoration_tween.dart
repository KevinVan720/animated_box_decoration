import 'package:flutter/widgets.dart';

import 'decoration_mix.dart';
import 'lerp_box_decoration.dart';

/// An interpolation between two decorations that goes smoothly from any
/// background to any other.
///
/// Use it where you would use a [DecorationTween], for example in a
/// [DecoratedBoxTransition].
///
/// Two [BoxDecoration]s are interpolated like this:
///
///  * Colors turn into other colors and into gradients. The more opaque one
///    counts more, so a box that appears from `Colors.transparent` only fades.
///  * Gradients of the same kind turn into each other. Their color stops move,
///    and a [GradientRotation] rotates.
///  * All other backgrounds are cross-faded: images, gradients of different
///    kinds, and different blend modes. An opaque box stays opaque on the way.
///  * Borders, corners and shadows are interpolated like in
///    [BoxDecoration.lerp]. Shadows that appear or disappear also fade.
///  * The [BoxDecoration.shape] switches half way.
///
/// Gradients and decorations of your own are interpolated with their `lerpFrom`
/// and `lerpTo`, if they have them.
///
/// Everything else is interpolated with [Decoration.lerp], like in a
/// [DecorationTween]. That includes [ShapeDecoration].
///
/// See also:
///
///  * `SmoothAnimatedContainer`, which animates its decorations with this tween.
class SmoothDecorationTween extends DecorationTween {
  /// Creates a decoration tween.
  ///
  /// The [begin] and [end] properties may be null. If only one of them is null,
  /// the other one is scaled from or to nothing; if both are null, [lerp]
  /// returns an empty [BoxDecoration].
  SmoothDecorationTween({super.begin, super.end});

  /// Returns the decoration this tween has at the given animation clock value.
  ///
  /// Other tweens need a [begin] for 0.0 and an [end] for 1.0. This one does
  /// not.
  @override
  Decoration transform(double t) {
    if (t == 0.0 && begin != null) return begin!;
    if (t == 1.0 && end != null) return end!;
    return lerp(t);
  }

  /// Returns the decoration this tween has at the given animation clock value.
  @override
  Decoration lerp(double t) {
    final Decoration? begin = this.begin;
    final Decoration? end = this.end;
    final Decoration? result = begin is BoxDecoration && end is BoxDecoration
        ? lerpBoxDecoration(begin, end, t)
        : Decoration.lerp(begin, end, t);
    return result ?? const BoxDecoration();
  }

  /// Linearly interpolates between two [BoxDecoration]s.
  ///
  /// The result is a [BoxDecoration] if everything can be interpolated. If [a]
  /// and [b] have different images, for example, it is another decoration, which
  /// cross-fades their backgrounds.
  ///
  /// If both are null, returns null. If only one is null, the other one is
  /// scaled, like [BoxDecoration.lerp] does.
  Decoration? lerpBoxDecoration(BoxDecoration? a, BoxDecoration? b, double t) {
    if (a == null && b == null) {
      return null;
    }
    if (a == null) {
      return b!.scale(t);
    }
    if (b == null) {
      return a.scale(1.0 - t);
    }
    if (t == 0.0 || a == b) {
      return a;
    }
    if (t == 1.0) {
      return b;
    }
    if (a.runtimeType != BoxDecoration || b.runtimeType != BoxDecoration) {
      // A subclass can have its own idea of what is in between.
      final Decoration? own = b.lerpFrom(a, t) ?? a.lerpTo(b, t);
      if (own != null && own.runtimeType != BoxDecoration) return own;
    }
    final BoxDecoration? background = lerpBackground(a, b, t);
    return background == null
        ? DecorationMix.lerp(a, b, t)
        : addFrame(background, lerpFrame(a, b, t));
  }

  /// Linearly interpolates between two gradients, or between a gradient and a
  /// color.
  ///
  /// If one of the gradients is null, it is replaced by a gradient of the same
  /// type and geometry as the other one, whose colors are all `beginColor` (if
  /// `beginGradient` is null) or `endColor` (if `endGradient` is null). That works
  /// with a [LinearGradient], [RadialGradient] or [SweepGradient] that fills the
  /// whole box.
  ///
  /// Returns null if there is nothing in between, for example for two different
  /// kinds of gradients, or if both are null. [lerpBoxDecoration] cross-fades
  /// such gradients.
  Gradient? lerpGradient(double t, Gradient? beginGradient,
          Gradient? endGradient, Color beginColor, Color endColor) =>
      lerpGradients(beginGradient, endGradient, beginColor, endColor, t);
}
