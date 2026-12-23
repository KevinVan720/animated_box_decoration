import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';

import 'lerp_box_decoration.dart';

/// Several decorations that are shown at once, each with a share of the
/// opacity.
///
/// This is what a box looks like in the middle of a cross-fade. The shares add
/// up to 1, so a cross-fade between two opaque decorations stays opaque.
///
/// A mix can be interpolated with every other decoration, including another
/// mix. That way an animation that is interrupted continues from what it was
/// showing.
@immutable
class DecorationMix extends Decoration {
  /// Creates a mix of [parts].
  const DecorationMix(this.parts, {this.frame});

  /// The decorations, each with its share of the opacity.
  final List<(Decoration, double)> parts;

  /// The shape, corners, border and shadows of the box.
  ///
  /// If this is set, all [parts] are [BoxDecoration]s that only have a
  /// background. If it is null, each of them has a frame of its own.
  final BoxDecoration? frame;

  /// What is less visible than this can't be seen.
  static const double _minShare = 1 / 512;

  /// More than this take too long to paint.
  static const int _maxParts = 8;

  /// Interpolates between [a] and [b] by fading from one to the other.
  ///
  /// The frames of two boxes are interpolated instead. The result is a
  /// [BoxDecoration] if only one background remains.
  static Decoration lerp(Decoration a, Decoration b, double t) {
    final BoxDecoration? aFrame = _frameOf(a);
    final BoxDecoration? bFrame = _frameOf(b);
    final BoxDecoration? frame =
        aFrame == null || bFrame == null ? null : lerpFrame(aFrame, bFrame, t);

    final List<(Decoration, double)> parts = <(Decoration, double)>[];
    double total = 0.0;
    void add(Decoration part, double share) {
      if (share < _minShare) return;
      total += share;
      // If this can be interpolated with another part, they become one, so that
      // the mix doesn't grow each time an animation is interrupted.
      for (int i = 0; i < parts.length; i += 1) {
        final (Decoration other, double otherShare) = parts[i];
        final double sum = otherShare + share;
        final Decoration? merged = other == part
            ? part
            : frame == null
                ? null
                : lerpBackground(
                    other as BoxDecoration, part as BoxDecoration, share / sum);
        if (merged != null) {
          parts[i] = (merged, sum);
          return;
        }
      }
      parts.add((part, share));
    }

    // Curves can overshoot, but nothing can be more than opaque.
    final double opacity = clampDouble(t, 0.0, 1.0);
    for (final (Decoration part, double share) in _partsOf(a, frame != null)) {
      add(part, share * (1.0 - opacity));
    }
    for (final (Decoration part, double share) in _partsOf(b, frame != null)) {
      add(part, share * opacity);
    }

    // A target that changes in every frame can still add a part each time. The
    // least visible one between the first and the last then takes on the look of
    // the next, which is probably similar.
    while (parts.length > _maxParts) {
      int least = 1;
      for (int i = 2; i < parts.length - 1; i += 1) {
        if (parts[i].$2 < parts[least].$2) least = i;
      }
      final (_, double share) = parts.removeAt(least);
      final (Decoration next, double nextShare) = parts[least];
      parts[least] = (next, nextShare + share);
    }

    if (frame != null && parts.length == 1) {
      return addFrame(parts.single.$1 as BoxDecoration, frame);
    }
    return DecorationMix(
      <(Decoration, double)>[
        for (final (Decoration part, double share) in parts)
          (part, share / total),
      ],
      frame: frame,
    );
  }

  static BoxDecoration? _frameOf(Decoration decoration) {
    return switch (decoration) {
      DecorationMix() => decoration.frame,
      // A subclass can have more than a background and a frame.
      BoxDecoration() when decoration.runtimeType == BoxDecoration =>
        addFrame(const BoxDecoration(), decoration),
      _ => null,
    };
  }

  static List<(Decoration, double)> _partsOf(
      Decoration decoration, bool isFramed) {
    if (decoration is DecorationMix && isFramed == (decoration.frame != null)) {
      return decoration.parts;
    }
    if (decoration is BoxDecoration && isFramed) {
      return <(Decoration, double)>[
        (addFrame(decoration, const BoxDecoration()), 1.0),
      ];
    }
    return <(Decoration, double)>[(decoration, 1.0)];
  }

  @override
  Decoration lerpFrom(Decoration? a, double t) =>
      lerp(a ?? const BoxDecoration(), this, t);

  @override
  Decoration lerpTo(Decoration? b, double t) =>
      lerp(this, b ?? const BoxDecoration(), t);

  /// The decoration that has the shape of the box: its frame, or else the most
  /// visible part.
  Decoration get _outline {
    return frame ??
        parts
            .reduce((
              (Decoration, double) a,
              (Decoration, double) b,
            ) =>
                b.$2 > a.$2 ? b : a)
            .$1;
  }

  @override
  EdgeInsetsGeometry get padding {
    if (frame != null) return frame!.padding;
    return parts.fold(
        EdgeInsets.zero,
        (EdgeInsetsGeometry sum, (Decoration, double) part) =>
            sum.add(part.$1.padding * part.$2));
  }

  @override
  bool get isComplex =>
      frame?.isComplex ??
      parts.any(((Decoration, double) part) => part.$1.isComplex);

  @override
  bool debugAssertIsValid() {
    return (frame?.debugAssertIsValid() ?? true) &&
        parts
            .every(((Decoration, double) part) => part.$1.debugAssertIsValid());
  }

  @override
  Path getClipPath(Rect rect, TextDirection textDirection) =>
      _outline.getClipPath(rect, textDirection);

  @override
  bool hitTest(Size size, Offset position, {TextDirection? textDirection}) =>
      _outline.hitTest(size, position, textDirection: textDirection);

  @override
  BoxPainter createBoxPainter([VoidCallback? onChanged]) =>
      _DecorationMixPainter(this, onChanged);

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is DecorationMix &&
            other.frame == frame &&
            listEquals(other.parts, parts);
  }

  @override
  int get hashCode => Object.hash(frame, Object.hashAll(parts));

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties.add(
        DiagnosticsProperty<Decoration>('frame', frame, defaultValue: null));
    for (final (Decoration decoration, double share) in parts) {
      properties.add(DiagnosticsProperty<Decoration>(
          '${(share * 100).round()}%', decoration));
    }
  }
}

/// Paints a [DecorationMix] with the painters of its decorations.
class _DecorationMixPainter extends BoxPainter {
  _DecorationMixPainter(this._mix, super.onChanged) {
    final BoxDecoration? frame = _mix.frame;
    if (frame == null) {
      for (final (Decoration decoration, double share) in _mix.parts) {
        _parts.add((_createPainter(decoration), share));
      }
      return;
    }

    if (frame.boxShadow != null) {
      _behind.add(_createPainter(BoxDecoration(
        boxShadow: frame.boxShadow,
        borderRadius: frame.borderRadius,
        shape: frame.shape,
      )));
    }
    final BoxDecoration outline = BoxDecoration(
      border: frame.border,
      borderRadius: frame.borderRadius,
      shape: frame.shape,
    );
    final List<(BoxDecoration, double)> blended = <(BoxDecoration, double)>[];
    // How much is still visible of what is behind the box.
    double visible = 1.0;
    for (final (Decoration decoration, double share) in _mix.parts) {
      BoxDecoration background = decoration as BoxDecoration;
      if (_isBlended(background)) {
        blended.add((background, share));
        background = BoxDecoration(image: background.image);
      } else {
        visible -= _opacityOf(background) * share;
      }
      final DecorationImage? image = background.image;
      if (outline.border != null ||
          image != null &&
              (background.color != null || background.gradient != null)) {
        _parts.add((_createPainter(addFrame(background, outline)), share));
      } else if (image != null) {
        _parts.add((_ImagePainter(image, outline, share, onChanged!), null));
      } else {
        _parts.add((
          _createPainter(addFrame(
              _fade(background, share, blendMode: BlendMode.plus), outline)),
          null,
        ));
      }
    }

    // These blend with what is behind the box, so they can't be painted into the
    // layer of the others. They are painted before it, and have to be stronger
    // than their share because it covers them.
    final BoxDecoration shape =
        BoxDecoration(borderRadius: frame.borderRadius, shape: frame.shape);
    for (final (BoxDecoration background, double share) in blended) {
      final double opacity = math.min(1.0, share / visible);
      _behind.add(_createPainter(addFrame(_fade(background, opacity), shape)));
    }
  }

  final DecorationMix _mix;

  /// Painted before everything else, and right onto the canvas.
  final List<BoxPainter> _behind = <BoxPainter>[];

  /// Painted into one layer, where they are added up. If there is an opacity,
  /// the painter needs a layer of its own for that, which costs time.
  final List<(BoxPainter, double?)> _parts = <(BoxPainter, double?)>[];

  BoxPainter _createPainter(Decoration decoration) {
    final VoidCallback? onChanged = this.onChanged;
    return onChanged == null
        ? decoration.createBoxPainter()
        : decoration.createBoxPainter(onChanged);
  }

  static bool _isBlended(BoxDecoration background) {
    return switch (background.backgroundBlendMode) {
      null || BlendMode.srcOver || BlendMode.src => false,
      _ => true,
    };
  }

  /// How much [background] hides of what is behind it, on average.
  static double _opacityOf(BoxDecoration background) {
    if (background.image != null) return 1.0;
    final List<Color>? colors = background.gradient?.colors;
    final double? opacity = background.color?.a;
    if (colors == null) return opacity ?? 0.0;
    return colors.fold(0.0, (double sum, Color color) => sum + color.a) /
        colors.length *
        (opacity ?? 1.0);
  }

  /// The color or gradient of [background] with less [opacity].
  ///
  /// Most blend modes leave what is behind the box as it is where the color is
  /// transparent. The others would erase it, so they need something else.
  static BoxDecoration _fade(BoxDecoration background, double opacity,
      {BlendMode? blendMode}) {
    blendMode ??= background.backgroundBlendMode;
    Color? color = background.color;
    Gradient? gradient = background.gradient;
    switch (blendMode) {
      case BlendMode.modulate || BlendMode.dstIn:
        // These change nothing where the color is white.
        final BoxDecoration white = BoxDecoration(
            color: const Color(0xFFFFFFFF), backgroundBlendMode: blendMode);
        final BoxDecoration target = BoxDecoration(
            color: color, gradient: gradient, backgroundBlendMode: blendMode);
        return lerpBackground(white, target, opacity) ?? target;
      case BlendMode.clear:
        // This erases everything, no matter the color.
        color = const Color(0xFF000000);
        gradient = null;
        blendMode = BlendMode.dstOut;
      // The rest looks the same as before if the color is opaque.
      case BlendMode.srcIn:
        blendMode = BlendMode.srcATop;
      case BlendMode.srcOut:
        blendMode = BlendMode.xor;
      case BlendMode.dstATop:
        blendMode = BlendMode.dstOver;
      default:
    }
    if (color == null && gradient == null) return const BoxDecoration();
    return BoxDecoration(
      // A gradient is painted with the opacity of the color.
      color: (color ?? const Color(0xFF000000))
          .withValues(alpha: (color?.a ?? 1.0) * opacity),
      gradient: gradient,
      backgroundBlendMode: blendMode,
    );
  }

  /// The area that the parts paint to, or null if there is no telling.
  Rect? _paintBounds(Rect rect, TextDirection? textDirection) {
    // One pixel more for smooth edges.
    double x = 1.0;
    double y = 1.0;
    final BoxBorder? border = _mix.frame?.border;
    final List<BorderSide> sides;
    switch (border) {
      case null when _mix.frame != null:
        sides = const <BorderSide>[];
      case Border(:final top, :final right, :final bottom, :final left)
          when border.runtimeType == Border:
        sides = <BorderSide>[top, right, bottom, left];
      case BorderDirectional(
            :final top,
            :final start,
            :final end,
            :final bottom
          )
          when border.runtimeType == BorderDirectional:
        sides = <BorderSide>[top, start, end, bottom];
      default:
        return null;
    }
    for (final BorderSide side in sides) {
      x = math.max(x, side.strokeOutset + 1.0);
      y = math.max(y, side.strokeOutset + 1.0);
    }
    for (final (Decoration part, _) in _mix.parts) {
      final DecorationImage? image = (part as BoxDecoration).image;
      if (image == null) continue;
      if (image.runtimeType != DecorationImage) return null;
      // An alignment outside of the box also moves the image there.
      final Alignment alignment =
          image.alignment.resolve(textDirection ?? TextDirection.ltr);
      x = math.max(x, (alignment.x.abs() - 1.0) * rect.width / 2.0 + 1.0);
      y = math.max(y, (alignment.y.abs() - 1.0) * rect.height / 2.0 + 1.0);
    }
    return Rect.fromLTRB(
        rect.left - x, rect.top - y, rect.right + x, rect.bottom + y);
  }

  @override
  void paint(Canvas canvas, Offset offset, ImageConfiguration configuration) {
    for (final BoxPainter painter in _behind) {
      painter.paint(canvas, offset, configuration);
    }
    final Rect? bounds =
        _paintBounds(offset & configuration.size!, configuration.textDirection);
    canvas.saveLayer(bounds, Paint());
    for (final (BoxPainter painter, double? opacity) in _parts) {
      if (opacity != null) {
        canvas.saveLayer(
          bounds,
          Paint()
            ..color = Color.fromRGBO(0, 0, 0, opacity)
            ..blendMode = BlendMode.plus,
        );
      }
      painter.paint(canvas, offset, configuration);
      if (opacity != null) canvas.restore();
    }
    canvas.restore();
  }

  @override
  void dispose() {
    for (final BoxPainter painter in _behind) {
      painter.dispose();
    }
    for (final (BoxPainter painter, _) in _parts) {
      painter.dispose();
    }
    super.dispose();
  }
}

/// Paints an image with an [_opacity], and adds it to what is already there.
///
/// The painter of a [BoxDecoration] can't do that.
class _ImagePainter extends BoxPainter {
  _ImagePainter(DecorationImage image, this._outline, this._opacity,
      VoidCallback onChanged)
      : _painter = image.createPainter(onChanged),
        super(onChanged);

  final DecorationImagePainter _painter;
  final BoxDecoration _outline;
  final double _opacity;

  @override
  void paint(Canvas canvas, Offset offset, ImageConfiguration configuration) {
    final Rect rect = offset & configuration.size!;
    final bool isRectangle =
        _outline.shape == BoxShape.rectangle && _outline.borderRadius == null;
    _painter.paint(
      canvas,
      rect,
      isRectangle
          ? null
          : _outline.getClipPath(
              rect, configuration.textDirection ?? TextDirection.ltr),
      configuration,
      blend: _opacity,
      blendMode: BlendMode.plus,
    );
  }

  @override
  void dispose() {
    _painter.dispose();
    super.dispose();
  }
}
