import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';

/// Interpolates between two colors, where the more opaque one counts more.
///
/// [Color.lerp] also mixes in a color that nobody can see. So a white box that
/// appears from `Colors.transparent`, which is black, is gray on the way.
Color? lerpColor(Color? a, Color? b, double t) {
  final Color? color = Color.lerp(a, b, t);
  if (a == null || b == null || a.a == b.a) return color;
  final double opacity = a.a * (1.0 - t) + b.a * t;
  if (opacity <= 0.0) return color;
  return Color.lerp(a, b, b.a * t / opacity)!.withValues(alpha: color!.a);
}

/// Interpolates between the shapes, corners, borders and shadows of [a] and
/// [b].
///
/// This is like [BoxDecoration.lerp], but also works for a circle and a rounded
/// rectangle, and for a [t] that is not between 0 and 1. Some curves have that,
/// for example `Curves.elasticOut`.
BoxDecoration lerpFrame(BoxDecoration a, BoxDecoration b, double t) {
  final BoxShape shape = t < 0.5 ? a.shape : b.shape;
  return BoxDecoration(
    border: BoxBorder.lerp(a.border, b.border, t),
    // A circle can't have corners.
    borderRadius: shape == BoxShape.circle
        ? null
        : BorderRadiusGeometry.lerp(a.borderRadius, b.borderRadius, t),
    boxShadow: _lerpShadows(a.boxShadow, b.boxShadow, t),
    shape: shape,
  );
}

/// Interpolates between the colors and gradients of [a] and [b].
///
/// Returns null if there is nothing in between, for example if the images, the
/// blend modes or the kinds of gradients are different.
BoxDecoration? lerpBackground(BoxDecoration a, BoxDecoration b, double t) {
  if (a.image != b.image || _blendModeOf(a) != _blendModeOf(b)) return null;
  final Gradient? aGradient = _paintedGradient(a);
  final Gradient? bGradient = _paintedGradient(b);
  final Color? aColor = a.color;
  final Color? bColor = b.color;
  Gradient? gradient;
  Color? color;
  if (aGradient != null || bGradient != null) {
    gradient = lerpGradients(aGradient, bGradient, aColor, bColor, t);
    if (gradient == null) return null;
  } else {
    if (!_canLerpColors(<Color?>[aColor, bColor])) return null;
    color = lerpColor(aColor, bColor, t);
  }
  return BoxDecoration(
    color: color,
    gradient: gradient,
    image: a.image,
    backgroundBlendMode: a.backgroundBlendMode,
  );
}

/// A box with the background of [background], and everything else from [frame].
BoxDecoration addFrame(BoxDecoration background, BoxDecoration frame) {
  return BoxDecoration(
    color: background.color,
    gradient: background.gradient,
    image: background.image,
    backgroundBlendMode: background.backgroundBlendMode,
    border: frame.border,
    borderRadius: frame.borderRadius,
    boxShadow: frame.boxShadow,
    shape: frame.shape,
  );
}

/// How the color or gradient of [decoration] is blended with what is behind it.
BlendMode _blendModeOf(BoxDecoration decoration) =>
    decoration.backgroundBlendMode ?? BlendMode.srcOver;

/// The gradient of [decoration] as it is painted: a [BoxDecoration] paints its
/// gradient with the opacity of its color, if it has one.
Gradient? _paintedGradient(BoxDecoration decoration) {
  final Gradient? gradient = decoration.gradient;
  final Color? color = decoration.color;
  if (gradient == null || color == null || color.a == 1.0) return gradient;
  return _scale(gradient, color.a);
}

/// Interpolates between two gradients, or between a gradient and a color.
///
/// If there is neither a gradient nor a color on one side, the other gradient
/// is scaled. Returns null if there is nothing in between, or if both gradients
/// are null.
Gradient? lerpGradients(
    Gradient? a, Gradient? b, Color? aColor, Color? bColor, double t) {
  if (a == null && b != null) {
    if (aColor == null) return _scale(b, t);
    a = _fill(b, aColor);
  } else if (b == null && a != null) {
    if (bColor == null) return _scale(a, 1.0 - t);
    b = _fill(a, bColor);
  }
  if (a == null || b == null) return null;
  if (!_isBuiltIn(a) || !_isBuiltIn(b)) {
    // Other classes know best what is in between. Gradient.lerp would also ask
    // them, but it doesn't tell if there is nothing.
    // ignore: invalid_use_of_protected_member
    return b.lerpFrom(a, t) ?? a.lerpTo(b, t);
  }

  if (a.runtimeType != b.runtimeType ||
      _tileModeOf(a) != _tileModeOf(b) ||
      !_canLerpColors(<Color?>[...a.colors, ...b.colors])) {
    return null;
  }
  GradientTransform? transform = a.transform;
  if (transform != b.transform) {
    final GradientTransform? other = b.transform;
    if (transform is! GradientRotation? || other is! GradientRotation?) {
      return null;
    }
    // Flutter switches from one to the other half way.
    transform = GradientRotation(
        lerpDouble(transform?.radians ?? 0.0, other?.radians ?? 0.0, t)!);
  }
  final Gradient result = Gradient.lerp(a, b, t)!;
  if (a.colors.length != b.colors.length) {
    // Flutter blurs hard edges between two colors here, and they would be back
    // all of a sudden at the end.
    if (_hasHardEdge(a) || _hasHardEdge(b)) return null;
    // Both of them, with a color at each stop that one of them has.
    final List<Color> begin = Gradient.lerp(a, b, 0.0)!.colors;
    final List<Color> end = Gradient.lerp(a, b, 1.0)!.colors;
    return _copyGradient(
      result,
      colors: <Color>[
        for (int i = 0; i < begin.length; i += 1)
          lerpColor(begin[i], end[i], t)!,
      ],
      transform: transform,
    );
  }
  final List<double> aStops = _stopsOf(a);
  final List<double> bStops = _stopsOf(b);
  return _copyGradient(
    result,
    colors: <Color>[
      for (int i = 0; i < a.colors.length; i += 1)
        lerpColor(a.colors[i], b.colors[i], t)!,
    ],
    stops: <double>[
      for (int i = 0; i < a.colors.length; i += 1)
        // They have to stay in order, also if t is not between 0 and 1.
        lerpDouble(aStops[i], bStops[i], clampDouble(t, 0.0, 1.0))!,
    ],
    transform: transform,
  );
}

/// Where the colors of [gradient] are, from 0 to 1.
List<double> _stopsOf(Gradient gradient) =>
    gradient.stops ??
    <double>[
      for (int i = 0; i < gradient.colors.length; i += 1)
        i / (gradient.colors.length - 1),
    ];

/// Whether two colors of [gradient] are at the same place, next to each other.
bool _hasHardEdge(Gradient gradient) {
  final List<double> stops = _stopsOf(gradient);
  return stops.toSet().length < stops.length;
}

/// Whether this is a gradient of Flutter, and not a subclass of one.
bool _isBuiltIn(Gradient gradient) => const <Type>{
      LinearGradient,
      RadialGradient,
      SweepGradient,
    }.contains(gradient.runtimeType);

/// Whether [colors] are all in the same color space. In debug mode, some
/// versions of Flutter don't interpolate between two of them.
bool _canLerpColors(Iterable<Color?> colors) =>
    colors.nonNulls.map((Color color) => color.colorSpace).toSet().length < 2;

TileMode? _tileModeOf(Gradient gradient) {
  return switch (gradient) {
    LinearGradient() => gradient.tileMode,
    RadialGradient() => gradient.tileMode,
    SweepGradient() => gradient.tileMode,
    _ => null,
  };
}

/// A gradient like [gradient] that has the same [color] everywhere.
///
/// It is null if that would leave a part of the box empty, or if this is not one
/// of the gradients of Flutter.
Gradient? _fill(Gradient gradient, Color color) {
  if (!_isBuiltIn(gradient) ||
      _tileModeOf(gradient) == TileMode.decal ||
      gradient is RadialGradient && gradient.focal != null) {
    return null;
  }
  return _copyGradient(gradient,
      colors: List<Color>.filled(gradient.colors.length, color));
}

/// Like [Gradient.scale], which loses the transform in some versions of Flutter.
Gradient _scale(Gradient gradient, double factor) {
  final Gradient scaled = gradient.scale(factor);
  if (!_isBuiltIn(scaled)) return scaled;
  return _copyGradient(scaled, transform: gradient.transform);
}

/// A copy of [gradient], which is one of the gradients of Flutter, with
/// everything that is not null.
Gradient _copyGradient(Gradient gradient,
    {List<Color>? colors, List<double>? stops, GradientTransform? transform}) {
  colors ??= gradient.colors;
  stops ??= gradient.stops;
  transform ??= gradient.transform;
  return switch (gradient) {
    LinearGradient() => LinearGradient(
        begin: gradient.begin,
        end: gradient.end,
        colors: colors,
        stops: stops,
        tileMode: gradient.tileMode,
        transform: transform,
      ),
    RadialGradient() => RadialGradient(
        center: gradient.center,
        radius: gradient.radius,
        colors: colors,
        stops: stops,
        tileMode: gradient.tileMode,
        focal: gradient.focal,
        focalRadius: gradient.focalRadius,
        transform: transform,
      ),
    SweepGradient() => SweepGradient(
        center: gradient.center,
        startAngle: gradient.startAngle,
        endAngle: gradient.endAngle,
        colors: colors,
        stops: stops,
        tileMode: gradient.tileMode,
        transform: transform,
      ),
    _ => gradient,
  };
}

List<BoxShadow>? _lerpShadows(
    List<BoxShadow>? a, List<BoxShadow>? b, double t) {
  if (a == null && b == null) return null;
  a ??= const <BoxShadow>[];
  b ??= const <BoxShadow>[];
  return <BoxShadow>[
    for (int i = 0; i < math.max(a.length, b.length); i += 1)
      _lerpShadow(
        i < a.length ? a[i] : _transparent(b[i]),
        i < b.length ? b[i] : _transparent(a[i]),
        t,
      ),
  ];
}

/// What [shadow] appears from and disappears to.
///
/// In [BoxShadow.lerpList] it has its full color right away, which is visible
/// under a translucent box.
BoxShadow _transparent(BoxShadow shadow) {
  return BoxShadow(
    color: shadow.color.withValues(alpha: 0.0),
    blurStyle: shadow.blurStyle,
  );
}

BoxShadow _lerpShadow(BoxShadow a, BoxShadow b, double t) {
  return BoxShadow(
    color: lerpColor(a.color, b.color, t)!,
    offset: Offset.lerp(a.offset, b.offset, t)!,
    // It can't be negative, which happens if t is not between 0 and 1.
    blurRadius: math.max(0.0, lerpDouble(a.blurRadius, b.blurRadius, t)!),
    spreadRadius: lerpDouble(a.spreadRadius, b.spreadRadius, t)!,
    blurStyle: a.blurStyle == BlurStyle.normal ? b.blurStyle : a.blurStyle,
  );
}
