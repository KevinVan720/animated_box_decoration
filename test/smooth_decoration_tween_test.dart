import 'dart:ui' as ui;

import 'package:animated_box_decoration/animated_box_decoration.dart';
import 'package:animated_box_decoration/src/decoration_mix.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'test_utils.dart';

const Color kBlue = Color(0xFF2196F3);
const Color kRed = Color(0xFFF44336);
const Color kTranslucentGreen = Color(0x804CAF50);

const LinearGradient kLinear3 = LinearGradient(
  colors: <Color>[Color(0xFF000000), Color(0xFF04619F), Color(0xFF358F74)],
  stops: <double>[0.1, 0.5, 0.9],
);
const LinearGradient kLinear4 = LinearGradient(
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
  colors: <Color>[
    Color(0xFFF6EA41),
    Color(0xFFEEBD89),
    Color(0xFFD13ABD),
    Color(0xFFAEBAF8),
  ],
);
const RadialGradient kRadial = RadialGradient(
  center: Alignment(0.2, -0.3),
  radius: 0.8,
  colors: <Color>[Color(0xFFFFEB3B), Color(0xFF9C27B0)],
);
const RadialGradient kRadial3 = RadialGradient(
  colors: <Color>[Color(0xFF00BCD4), Color(0xFFE91E63), Color(0xFF3F51B5)],
  stops: <double>[0.0, 0.4, 1.0],
);
const SweepGradient kSweep = SweepGradient(
  center: Alignment(0.13, 0.1),
  startAngle: 0.5,
  endAngle: 6.0,
  colors: <Color>[
    Color(0xFFF6EA41),
    Color(0xFFD13ABD),
    Color(0xFFB60F46),
    Color(0xFFF6EA41),
  ],
);
const SweepGradient kSweep2 = SweepGradient(
  colors: <Color>[Color(0xFF8BC34A), Color(0xFF795548)],
);

/// A [Gradient] that is not one of the three built-in types.
class TestGradient extends Gradient {
  const TestGradient({required super.colors});

  @override
  Shader createShader(Rect rect, {TextDirection? textDirection}) =>
      ui.Gradient.linear(rect.topLeft, rect.bottomRight, colors);

  @override
  TestGradient scale(double factor) => TestGradient(
        colors: colors
            .map<Color>((Color color) => Color.lerp(null, color, factor)!)
            .toList(),
      );

  @override
  TestGradient withOpacity(double opacity) => TestGradient(
        colors: colors
            .map<Color>((Color color) => color.withValues(alpha: opacity))
            .toList(),
      );

  @override
  bool operator ==(Object other) =>
      other is TestGradient && listEquals<Color>(other.colors, colors);

  @override
  int get hashCode => Object.hashAll(colors);
}

/// A [Gradient] of an app's own that can interpolate itself.
class GlowGradient extends TestGradient {
  const GlowGradient(this.strength, {required super.colors});

  final double strength;

  @override
  Gradient? lerpFrom(Gradient? a, double t) => a is GlowGradient
      ? GlowGradient(ui.lerpDouble(a.strength, strength, t)!, colors: colors)
      : super.lerpFrom(a, t);

  @override
  Gradient? lerpTo(Gradient? b, double t) => b is LinearGradient
      ? GlowGradient(strength * (1 - t), colors: colors)
      : super.lerpTo(b, t);

  @override
  bool operator ==(Object other) =>
      other is GlowGradient && super == other && other.strength == strength;

  @override
  int get hashCode => Object.hash(super.hashCode, strength);
}

/// A transform that can't be interpolated.
class TestTransform extends GradientTransform {
  const TestTransform();

  @override
  Matrix4? transform(Rect bounds, {TextDirection? textDirection}) =>
      Matrix4.diagonal3Values(2, 1, 1);
}

final DecorationImage kRedDecorationImage =
    DecorationImage(image: kRedImage, fit: BoxFit.fill);
final DecorationImage kBlueDecorationImage =
    DecorationImage(image: kBlueImage, fit: BoxFit.fill, opacity: 0.6);

const BoxDecoration kBlueBox = BoxDecoration(color: kBlue);
const BoxDecoration kRedBox = BoxDecoration(color: kRed);
const BoxDecoration kTranslucentBox = BoxDecoration(color: kTranslucentGreen);
const BoxDecoration kLinearBox = BoxDecoration(gradient: kLinear3);
const BoxDecoration kLinear4Box = BoxDecoration(gradient: kLinear4);
const BoxDecoration kRadialBox = BoxDecoration(gradient: kRadial);
const BoxDecoration kRadial3Box = BoxDecoration(gradient: kRadial3);
const BoxDecoration kSweepBox = BoxDecoration(gradient: kSweep);
const BoxDecoration kSweep2Box = BoxDecoration(gradient: kSweep2);
final BoxDecoration kRedImageBox = BoxDecoration(image: kRedDecorationImage);
final BoxDecoration kBlueImageBox = BoxDecoration(
  image: kBlueDecorationImage,
  color: kTranslucentGreen,
);
final BoxDecoration kBorderedBox = BoxDecoration(
  color: kRed,
  border: Border.all(color: const Color(0xFF000000), width: 4),
  borderRadius: BorderRadius.circular(8),
  boxShadow: const <BoxShadow>[
    BoxShadow(color: Color(0x80000000), blurRadius: 4, offset: Offset(2, 2)),
  ],
);
final BoxDecoration kShadowedLinearBox = BoxDecoration(
  gradient: kLinear4,
  border: Border.all(color: const Color(0xFF3F51B5), width: 2),
  borderRadius: BorderRadius.circular(12),
  boxShadow: const <BoxShadow>[
    BoxShadow(color: Color(0x40000000), blurRadius: 2),
    BoxShadow(color: Color(0x20FF0000), spreadRadius: 3, offset: Offset(1, 1)),
  ],
);
const BoxDecoration kCircleBox = BoxDecoration(
  color: kBlue,
  shape: BoxShape.circle,
);

Decoration lerpAt(Decoration? begin, Decoration? end, double t) =>
    SmoothDecorationTween(begin: begin, end: end).lerp(t);

/// How much is visible of each decoration in [mix].
Map<Decoration, double> sharesOf(Decoration mix) => <Decoration, double>{
      for (final (Decoration part, double share)
          in (mix as DecorationMix).parts)
        part: share,
    };

/// What [shadows] look like while they appear or disappear.
List<BoxShadow> fadedShadows(List<BoxShadow> shadows, double visible) =>
    <BoxShadow>[
      for (final BoxShadow shadow in shadows)
        BoxShadow(
          color: shadow.color.withValues(alpha: shadow.color.a * visible),
          offset: shadow.offset * visible,
          blurRadius: shadow.blurRadius * visible,
          spreadRadius: shadow.spreadRadius * visible,
          blurStyle: shadow.blurStyle,
        ),
    ];

void main() {
  group('SmoothDecorationTween', () {
    test('is a DecorationTween', () {
      final SmoothDecorationTween tween =
          SmoothDecorationTween(begin: kBlueBox, end: kRedBox);
      expect(tween, isA<DecorationTween>());
      expect(tween.begin, same(kBlueBox));
      expect(tween.end, same(kRedBox));
    });

    test('returns the exact begin and end at t = 0 and t = 1', () {
      final List<BoxDecoration> decorations = <BoxDecoration>[
        kBlueBox,
        kLinearBox,
        kSweepBox,
        kRedImageBox,
        kBorderedBox,
        kCircleBox,
      ];
      for (final BoxDecoration a in decorations) {
        for (final BoxDecoration b in decorations) {
          final SmoothDecorationTween tween =
              SmoothDecorationTween(begin: a, end: b);
          expect(tween.lerp(0.0), same(a));
          expect(tween.lerp(1.0), same(b));
          expect(tween.transform(0.0), same(a));
          expect(tween.transform(1.0), same(b));
        }
      }
    });

    test('returns begin when begin and end are equal', () {
      const BoxDecoration a = BoxDecoration(color: kBlue);
      // Not const, so that it is equal to `a` but not identical.
      final BoxDecoration b = BoxDecoration(color: kBlue);
      expect(lerpAt(a, b, 0.5), same(a));
    });

    group('color to color', () {
      test('interpolates the color', () {
        final Decoration result = lerpAt(kBlueBox, kRedBox, 0.5);
        expect(result, isA<BoxDecoration>());
        result as BoxDecoration;
        expect(result.color, Color.lerp(kBlue, kRed, 0.5));
        expect(result.gradient, isNull);
        expect(result.image, isNull);
      });

      test('interpolates from and to no color', () {
        final BoxDecoration result =
            lerpAt(const BoxDecoration(), kRedBox, 0.25) as BoxDecoration;
        expect(result.color, Color.lerp(null, kRed, 0.25));
      });
    });

    group('color and gradient', () {
      test('color to linear gradient lerps every stop from the color', () {
        final BoxDecoration result =
            lerpAt(kBlueBox, kLinearBox, 0.5) as BoxDecoration;
        expect(result.color, isNull);
        expect(result.image, isNull);
        final LinearGradient gradient = result.gradient! as LinearGradient;
        expect(gradient.colors, hasLength(3));
        for (int i = 0; i < 3; i++) {
          expect(gradient.colors[i],
              matchesColor(Color.lerp(kBlue, kLinear3.colors[i], 0.5)!));
        }
        expect(gradient.stops, kLinear3.stops);
        expect(gradient.begin, kLinear3.begin);
        expect(gradient.end, kLinear3.end);
      });

      test('linear gradient to color lerps every stop to the color', () {
        final BoxDecoration result =
            lerpAt(kLinearBox, kRedBox, 0.25) as BoxDecoration;
        final LinearGradient gradient = result.gradient! as LinearGradient;
        for (int i = 0; i < 3; i++) {
          expect(gradient.colors[i],
              matchesColor(Color.lerp(kLinear3.colors[i], kRed, 0.25)!));
        }
      });

      test('a gradient appears and disappears in its own colors', () {
        for (final Gradient gradient in <Gradient>[kLinear3, kRadial, kSweep]) {
          final BoxDecoration box = BoxDecoration(gradient: gradient);
          expect(lerpAt(const BoxDecoration(), box, 0.25),
              BoxDecoration(gradient: gradient.scale(0.25)));
          expect(lerpAt(box, const BoxDecoration(), 0.25),
              BoxDecoration(gradient: gradient.scale(0.75)));
        }
      });

      test('a rotated gradient appears and disappears without turning', () {
        for (final Gradient Function(GradientTransform) gradient
            in <Gradient Function(GradientTransform)>[
          (GradientTransform transform) =>
              LinearGradient(colors: kLinear3.colors, transform: transform),
          (GradientTransform transform) =>
              RadialGradient(colors: kRadial.colors, transform: transform),
          (GradientTransform transform) =>
              SweepGradient(colors: kSweep.colors, transform: transform),
        ]) {
          for (final GradientTransform transform in <GradientTransform>[
            const GradientRotation(1),
            const TestTransform(),
          ]) {
            final BoxDecoration box =
                BoxDecoration(gradient: gradient(transform));
            for (final (Decoration a, Decoration b)
                in <(Decoration, Decoration)>[
              (const BoxDecoration(), box),
              (box, const BoxDecoration()),
              // The opacity of the color applies to the gradient.
              (box.copyWith(color: kTranslucentGreen), box),
            ]) {
              expect((lerpAt(a, b, 0.25) as BoxDecoration).gradient!.transform,
                  transform);
            }
          }
        }
      });

      test('a gradient that does not fill the box is cross-faded', () {
        // The color would disappear from the rest of the box right away.
        for (final Gradient gradient in <Gradient>[
          const LinearGradient(
              colors: <Color>[kBlue, kRed],
              begin: Alignment.center,
              tileMode: TileMode.decal),
          const RadialGradient(
              colors: <Color>[kBlue, kRed], focal: Alignment.topLeft),
        ]) {
          final BoxDecoration box = BoxDecoration(gradient: gradient);
          expect(sharesOf(lerpAt(kRedBox, box, 0.25)),
              <Decoration, double>{kRedBox: 0.75, box: 0.25});
          expect(sharesOf(lerpAt(box, kRedBox, 0.25)),
              <Decoration, double>{box: 0.75, kRedBox: 0.25});
        }
      });

      test('color to radial gradient keeps the radial geometry', () {
        final BoxDecoration result =
            lerpAt(kBlueBox, kRadialBox, 0.5) as BoxDecoration;
        final RadialGradient gradient = result.gradient! as RadialGradient;
        expect(gradient.center, kRadial.center);
        expect(gradient.radius, kRadial.radius);
        for (int i = 0; i < kRadial.colors.length; i++) {
          expect(gradient.colors[i],
              matchesColor(Color.lerp(kBlue, kRadial.colors[i], 0.5)!));
        }
      });
    });

    group('gradient transform', () {
      BoxDecoration rotated(Gradient Function(GradientTransform?) gradient,
              double? radians) =>
          BoxDecoration(
              gradient:
                  gradient(radians == null ? null : GradientRotation(radians)));
      const List<Color> colors = <Color>[kBlue, kRed];
      final Map<String, Gradient Function(GradientTransform?)> gradients =
          <String, Gradient Function(GradientTransform?)>{
        'linear': (GradientTransform? transform) =>
            LinearGradient(colors: colors, transform: transform),
        'radial': (GradientTransform? transform) =>
            RadialGradient(colors: colors, transform: transform),
        'sweep': (GradientTransform? transform) =>
            SweepGradient(colors: colors, transform: transform),
      };
      gradients.forEach(
          (String name, Gradient Function(GradientTransform?) gradient) {
        test('$name gradients rotate', () {
          for (final (double? from, double? to, double expected)
              in <(double?, double?, double)>[
            (1, 3, 1.5),
            (null, 2, 0.5),
            (2, null, 1.5),
          ]) {
            final BoxDecoration result =
                lerpAt(rotated(gradient, from), rotated(gradient, to), 0.25)
                    as BoxDecoration;
            expect(result.gradient.runtimeType, gradient(null).runtimeType);
            expect(result.gradient!.colors, colors);
            expect(result.gradient!.transform, GradientRotation(expected));
          }
        });
      });

      test('is kept if there is a color on the other side', () {
        final BoxDecoration result =
            lerpAt(kBlueBox, rotated(gradients['sweep']!, 1), 0.25)
                as BoxDecoration;
        expect(result.gradient!.transform, const GradientRotation(1));
      });

      test('is cross-faded if it is not a rotation', () {
        const BoxDecoration a = BoxDecoration(
          gradient: LinearGradient(colors: colors, transform: TestTransform()),
        );
        const BoxDecoration b = BoxDecoration(
          gradient:
              LinearGradient(colors: colors, transform: GradientRotation(1)),
        );
        expect(sharesOf(lerpAt(a, b, 0.25)),
            <Decoration, double>{a: 0.75, b: 0.25});
        // But not if both have the same.
        const BoxDecoration c = BoxDecoration(
          gradient: LinearGradient(
              colors: <Color>[kRed, kBlue], transform: TestTransform()),
        );
        expect(lerpAt(a, c, 0.25), isA<BoxDecoration>());
      });
    });

    test('different tile modes are cross-faded', () {
      for (final Gradient Function(TileMode) gradient
          in <Gradient Function(TileMode)>[
        (TileMode mode) =>
            LinearGradient(colors: const <Color>[kBlue, kRed], tileMode: mode),
        (TileMode mode) =>
            RadialGradient(colors: const <Color>[kBlue, kRed], tileMode: mode),
        (TileMode mode) =>
            SweepGradient(colors: const <Color>[kBlue, kRed], tileMode: mode),
      ]) {
        final BoxDecoration a =
            BoxDecoration(gradient: gradient(TileMode.clamp));
        final BoxDecoration b =
            BoxDecoration(gradient: gradient(TileMode.mirror));
        expect(sharesOf(lerpAt(a, b, 0.25)),
            <Decoration, double>{a: 0.75, b: 0.25});
      }
    });

    group('gradient to gradient of the same type', () {
      test('linear gradients with different lengths', () {
        final BoxDecoration result =
            lerpAt(kLinearBox, kLinear4Box, 0.5) as BoxDecoration;
        expect(result.gradient, LinearGradient.lerp(kLinear3, kLinear4, 0.5));
      });

      test('radial gradients with different lengths', () {
        final BoxDecoration result =
            lerpAt(kRadialBox, kRadial3Box, 0.3) as BoxDecoration;
        expect(result.gradient, RadialGradient.lerp(kRadial, kRadial3, 0.3));
      });

      test('sweep gradients', () {
        final BoxDecoration result =
            lerpAt(kSweepBox, kSweep2Box, 0.7) as BoxDecoration;
        expect(result.gradient, SweepGradient.lerp(kSweep, kSweep2, 0.7));
      });
    });

    group('color stops', () {
      BoxDecoration stripes(List<double>? stops,
              {List<Color> colors = const <Color>[kRed, kRed, kBlue, kBlue]}) =>
          BoxDecoration(gradient: LinearGradient(colors: colors, stops: stops));

      test('keep hard edges while a color turns into the gradient', () {
        final BoxDecoration box = stripes(<double>[0, 0.5, 0.5, 1]);
        for (final Decoration result in <Decoration>[
          lerpAt(kTranslucentBox, box, 0.25),
          lerpAt(box, kTranslucentBox, 0.75),
        ]) {
          final Gradient gradient = (result as BoxDecoration).gradient!;
          expect(gradient.stops, <double>[0, 0.5, 0.5, 1]);
          // How much is there of the green, and of the other color?
          final double green = 0.75 * kTranslucentGreen.a;
          const double other = 0.25;
          expect(gradient.colors, <Matcher>[
            for (final Color color in box.gradient!.colors)
              matchesColor(
                  Color.lerp(kTranslucentGreen, color, other / (green + other))!
                      .withValues(alpha: green + other)),
          ]);
        }
      });

      test('move to their new place', () {
        // For example a progress bar.
        final BoxDecoration result = lerpAt(stripes(<double>[0, 0.2, 0.2, 1]),
            stripes(<double>[0, 0.6, 0.6, 1]), 0.25) as BoxDecoration;
        expect(result.gradient!.stops, <Matcher>[
          for (final double stop in <double>[0, 0.3, 0.3, 1])
            moreOrLessEquals(stop),
        ]);
        expect(result.gradient!.colors, <Color>[kRed, kRed, kBlue, kBlue]);

        // Without any, the colors are evenly spaced.
        final BoxDecoration even =
            lerpAt(stripes(null), stripes(<double>[0, 0, 0, 1]), 0.5)
                as BoxDecoration;
        expect(even.gradient!.stops, <Matcher>[
          for (final double stop in <double>[0, 1 / 6, 1 / 3, 1])
            moreOrLessEquals(stop),
        ]);
      });

      test('stay in order if t is not between 0 and 1', () {
        for (final double t in <double>[-1, 2]) {
          final BoxDecoration result = lerpAt(stripes(<double>[0, 0.2, 0.4, 1]),
              stripes(<double>[0.2, 0.3, 0.31, 0.9]), t) as BoxDecoration;
          expect(result.gradient!.stops,
              t < 0 ? <double>[0, 0.2, 0.4, 1] : <double>[0.2, 0.3, 0.31, 0.9]);
        }
      });

      test('are cross-faded with hard edges and other colors', () {
        final BoxDecoration box = stripes(<double>[0, 0.5, 0.5, 1]);
        expect(sharesOf(lerpAt(box, kLinearBox, 0.25)),
            <Decoration, double>{box: 0.75, kLinearBox: 0.25});
        expect(sharesOf(lerpAt(kLinearBox, box, 0.25)),
            <Decoration, double>{kLinearBox: 0.75, box: 0.25});
      });
    });

    test('different color spaces are cross-faded', () {
      const Color p3 = Color.from(
          alpha: 1,
          red: 1,
          green: 0,
          blue: 0,
          colorSpace: ui.ColorSpace.displayP3);
      const BoxDecoration p3Box = BoxDecoration(color: p3);
      const BoxDecoration p3GradientBox =
          BoxDecoration(gradient: LinearGradient(colors: <Color>[p3, p3]));
      for (final (Decoration a, Decoration b) in <(Decoration, Decoration)>[
        (kBlueBox, p3Box),
        (kBlueBox, p3GradientBox),
        (kLinearBox, p3Box),
        (kLinearBox, p3GradientBox),
      ]) {
        expect(sharesOf(lerpAt(a, b, 0.25)),
            <Decoration, double>{a: 0.75, b: 0.25});
      }
      expect(lerpAt(p3Box, p3GradientBox, 0.25), isA<BoxDecoration>());
    });

    group('gradient to gradient of a different type', () {
      for (final (String name, BoxDecoration a, BoxDecoration b)
          in <(String, BoxDecoration, BoxDecoration)>[
        ('linear to sweep', kLinearBox, kSweepBox),
        ('sweep to radial', kSweepBox, kRadialBox),
        ('radial to linear', kRadial3Box, kLinear4Box),
      ]) {
        test('$name cross-fades the two gradients', () {
          expect(sharesOf(lerpAt(a, b, 0.25)),
              <Decoration, double>{a: 0.75, b: 0.25});
        });
      }
    });

    group('images', () {
      for (final (String name, BoxDecoration a, BoxDecoration b)
          in <(String, BoxDecoration, BoxDecoration)>[
        ('color to image', kBlueBox, kRedImageBox),
        ('image to color', kBlueImageBox, kRedBox),
        ('image to image', kBlueImageBox, kRedImageBox),
        ('gradient to image', kLinearBox, kRedImageBox),
      ]) {
        test('$name cross-fades the two', () {
          expect(sharesOf(lerpAt(a, b, 0.25)),
              <Decoration, double>{a: 0.75, b: 0.25});
        });
      }

      test('stay as they are if both sides have the same', () {
        final BoxDecoration result = lerpAt(
          kRedImageBox.copyWith(color: kBlue),
          kRedImageBox.copyWith(
              color: kRed, borderRadius: BorderRadius.circular(8)),
          0.5,
        ) as BoxDecoration;
        expect(result.image, same(kRedDecorationImage));
        expect(result.color, Color.lerp(kBlue, kRed, 0.5));
        expect(result.borderRadius, BorderRadius.circular(4));

        final BoxDecoration withGradient = lerpAt(
          kRedImageBox.copyWith(color: kBlue),
          kRedImageBox.copyWith(gradient: kLinear3),
          0.5,
        ) as BoxDecoration;
        expect(withGradient.image, same(kRedDecorationImage));
        expect(withGradient.gradient, isA<LinearGradient>());
      });
    });

    group('borders, radii and shadows', () {
      test('are interpolated without images or gradients', () {
        final BoxDecoration result =
            lerpAt(kBlueBox, kBorderedBox, 0.5) as BoxDecoration;
        expect(result.border, BoxBorder.lerp(null, kBorderedBox.border, 0.5));
        expect(result.borderRadius,
            BorderRadius.lerp(null, BorderRadius.circular(8), 0.5));
        expect(result.boxShadow, fadedShadows(kBorderedBox.boxShadow!, 0.5));
      });

      test('are interpolated with gradients', () {
        final BoxDecoration result =
            lerpAt(kBorderedBox, kShadowedLinearBox, 0.5) as BoxDecoration;
        expect(
            result.border,
            BoxBorder.lerp(
                kBorderedBox.border, kShadowedLinearBox.border, 0.5));
        expect(
            result.borderRadius,
            BorderRadius.lerp(
                BorderRadius.circular(8), BorderRadius.circular(12), 0.5));
        // The first shadow is interpolated. The second one has no counterpart,
        // so it appears.
        expect(result.boxShadow, <BoxShadow>[
          BoxShadow.lerp(kBorderedBox.boxShadow!.first,
              kShadowedLinearBox.boxShadow!.first, 0.5)!,
          ...fadedShadows(kShadowedLinearBox.boxShadow!.sublist(1), 0.5),
        ]);
      });

      test('of shadows with another blur style are like in Flutter', () {
        for (final BlurStyle from in BlurStyle.values) {
          for (final BlurStyle to in BlurStyle.values) {
            final BoxShadow a =
                BoxShadow(color: kBlue, blurRadius: 2, blurStyle: from);
            final BoxShadow b =
                BoxShadow(color: kRed, blurRadius: 6, blurStyle: to);
            final BoxDecoration result = lerpAt(
              BoxDecoration(boxShadow: <BoxShadow>[a]),
              BoxDecoration(boxShadow: <BoxShadow>[b]),
              0.25,
            ) as BoxDecoration;
            expect(result.boxShadow, <BoxShadow>[BoxShadow.lerp(a, b, 0.25)!],
                reason: '${from.name} to ${to.name}');
          }
        }
      });

      test('are interpolated with images', () {
        final BoxDecoration result =
            (lerpAt(kShadowedLinearBox, kRedImageBox, 0.25) as DecorationMix)
                .frame!;
        expect(result.border,
            BoxBorder.lerp(kShadowedLinearBox.border, null, 0.25));
        expect(result.borderRadius,
            BorderRadius.lerp(BorderRadius.circular(12), null, 0.25));
        expect(result.boxShadow,
            fadedShadows(kShadowedLinearBox.boxShadow!, 0.75));
      });
    });

    group('shape', () {
      test('switches half way', () {
        expect((lerpAt(kCircleBox, kRedBox, 0.4) as BoxDecoration).shape,
            BoxShape.circle);
        expect((lerpAt(kCircleBox, kRedBox, 0.6) as BoxDecoration).shape,
            BoxShape.rectangle);
        expect(
            (lerpAt(kCircleBox, kRedImageBox, 0.4) as DecorationMix)
                .frame!
                .shape,
            BoxShape.circle);
        expect(
            (lerpAt(kCircleBox, kRedImageBox, 0.6) as DecorationMix)
                .frame!
                .shape,
            BoxShape.rectangle);
      });

      test('never produces a circle with a border radius', () {
        for (final BoxDecoration target in <BoxDecoration>[
          kBorderedBox,
          kShadowedLinearBox,
          kBorderedBox.copyWith(image: kRedDecorationImage),
        ]) {
          for (final double t in <double>[0.1, 0.4, 0.6, 0.9]) {
            for (final Decoration result in <Decoration>[
              lerpAt(kCircleBox, target, t),
              lerpAt(target, kCircleBox, t),
            ]) {
              expect(result.debugAssertIsValid(), isTrue);
              final BoxDecoration frame = switch (result) {
                BoxDecoration() => result,
                DecorationMix() => result.frame!,
                _ => throw StateError('unexpected $result'),
              };
              expect(frame.borderRadius,
                  frame.shape == BoxShape.circle ? isNull : isNotNull);
            }
          }
        }
      });
    });

    group('background blend mode', () {
      const BoxDecoration multiplyBlue =
          BoxDecoration(color: kBlue, backgroundBlendMode: BlendMode.multiply);
      const BoxDecoration multiplyRed =
          BoxDecoration(color: kRed, backgroundBlendMode: BlendMode.multiply);

      test('is kept when both sides use the same blend mode', () {
        final BoxDecoration result =
            lerpAt(multiplyBlue, multiplyRed, 0.5) as BoxDecoration;
        expect(result.backgroundBlendMode, BlendMode.multiply);
      });

      test('is cross-faded otherwise', () {
        for (final (Decoration a, Decoration b) in <(Decoration, Decoration)>[
          (multiplyBlue, kLinearBox),
          (kRedImageBox, multiplyRed),
          (const BoxDecoration(), multiplyRed),
        ]) {
          expect(sharesOf(lerpAt(a, b, 0.25)),
              <Decoration, double>{a: 0.75, b: 0.25});
        }
      });

      test('is not cross-faded if it makes no difference', () {
        const BoxDecoration explicit =
            BoxDecoration(color: kRed, backgroundBlendMode: BlendMode.srcOver);
        for (final (Decoration a, Decoration b) in <(Decoration, Decoration)>[
          (kBlueBox, explicit),
          (explicit, kBlueBox),
          (explicit, const BoxDecoration()),
          (const BoxDecoration(), explicit),
        ]) {
          expect(lerpAt(a, b, 0.25), isA<BoxDecoration>());
        }
      });
    });

    test('custom gradient types are cross-faded', () {
      const BoxDecoration custom = BoxDecoration(
        gradient: TestGradient(colors: <Color>[kBlue, kRed]),
      );
      for (final (Decoration a, Decoration b) in <(Decoration, Decoration)>[
        (kBlueBox, custom),
        (custom, kRedBox),
        (custom, kLinearBox),
        (kLinearBox, custom),
      ]) {
        // The custom gradient must not just disappear half way.
        expect(
            sharesOf(lerpAt(a, b, 0.5)), <Decoration, double>{a: 0.5, b: 0.5});
      }
      // From and to nothing, they are scaled.
      for (final Decoration result in <Decoration>[
        lerpAt(const BoxDecoration(), custom, 0.25),
        lerpAt(custom, const BoxDecoration(), 0.75),
      ]) {
        expect(result, BoxDecoration(gradient: custom.gradient!.scale(0.25)));
      }
    });

    test('custom gradient types can interpolate themselves', () {
      const BoxDecoration weak = BoxDecoration(
        gradient: GlowGradient(0, colors: <Color>[kBlue, kRed]),
      );
      const BoxDecoration strong = BoxDecoration(
        gradient: GlowGradient(8, colors: <Color>[kBlue, kRed]),
      );
      double strengthAt(Decoration a, Decoration b, double t) =>
          ((lerpAt(a, b, t) as BoxDecoration).gradient! as GlowGradient)
              .strength;
      expect(strengthAt(weak, strong, 0.25), 2);
      expect(strengthAt(strong, kLinearBox, 0.25), 6);
      expect(sharesOf(lerpAt(strong, kSweepBox, 0.25)),
          <Decoration, double>{strong: 0.75, kSweepBox: 0.25});
    });

    test('subclasses of BoxDecoration can interpolate themselves', () {
      const DottedBox few = DottedBox(0, color: kBlue);
      const DottedBox many = DottedBox(8, color: kRed);
      expect(lerpAt(few, many, 0.25),
          DottedBox(2, color: Color.lerp(kBlue, kRed, 0.25)));
      // Also from a box that knows nothing about it. Like in Flutter, the
      // decoration at the end is asked first.
      expect(
          lerpAt(kRedBox, const LooseBox(8), 0.25), const LooseBox(2, kRedBox));
      // This one can't, so it is like every other box.
      expect(lerpAt(few, kRedBox, 0.25),
          BoxDecoration(color: Color.lerp(kBlue, kRed, 0.25)));
      expect(sharesOf(lerpAt(kSweepBox, kRedImageBox, 0.25)), hasLength(2));
    });

    group('null and non-box decorations', () {
      test('null begin scales the end', () {
        expect(lerpAt(null, kRedBox, 0.25), kRedBox.scale(0.25));
      });

      test('null end scales the begin', () {
        expect(lerpAt(kRedBox, null, 0.25), kRedBox.scale(0.75));
      });

      test('both null gives an empty BoxDecoration', () {
        expect(lerpAt(null, null, 0.5), const BoxDecoration());
      });

      test('null is fine at both ends of an animation', () {
        final SmoothDecorationTween appearing =
            SmoothDecorationTween(end: kRedBox);
        expect(appearing.transform(0), kRedBox.scale(0));
        expect(appearing.transform(1), same(kRedBox));
        final SmoothDecorationTween disappearing =
            SmoothDecorationTween(begin: kRedBox);
        expect(disappearing.transform(0), same(kRedBox));
        expect(disappearing.transform(1), kRedBox.scale(0));
        expect(SmoothDecorationTween().transform(0), const BoxDecoration());
        expect(SmoothDecorationTween().transform(1), const BoxDecoration());
      });

      test('lerpBoxDecoration handles nulls', () {
        final SmoothDecorationTween tween = SmoothDecorationTween();
        expect(tween.lerpBoxDecoration(null, null, 0.5), isNull);
        expect(tween.lerpBoxDecoration(null, kRedBox, 0.5), kRedBox.scale(0.5));
        expect(tween.lerpBoxDecoration(kRedBox, null, 0.5), kRedBox.scale(0.5));
      });

      test('ShapeDecoration is interpolated by Decoration.lerp', () {
        const ShapeDecoration shape = ShapeDecoration(
          color: kRed,
          shape: CircleBorder(),
        );
        expect(lerpAt(kBlueBox, shape, 0.5),
            Decoration.lerp(kBlueBox, shape, 0.5));
        expect(lerpAt(shape, kBlueBox, 0.5),
            Decoration.lerp(shape, kBlueBox, 0.5));
      });
    });

    group('lerpGradient', () {
      final SmoothDecorationTween tween = SmoothDecorationTween();

      test('returns null for two null gradients', () {
        expect(tween.lerpGradient(0.5, null, null, kBlue, kRed), isNull);
      });

      test('uses the colors for the missing gradient', () {
        final LinearGradient from = tween.lerpGradient(
            0.0, null, kLinear3, kBlue, kRed)! as LinearGradient;
        expect(from.colors, <Color>[kBlue, kBlue, kBlue]);
        final LinearGradient to = tween.lerpGradient(
            1.0, kLinear3, null, kBlue, kRed)! as LinearGradient;
        expect(to.colors, <Color>[kRed, kRed, kRed]);
      });

      test('supports all built-in types', () {
        for (final Gradient gradient in <Gradient>[kLinear3, kRadial, kSweep]) {
          final Gradient appearing =
              tween.lerpGradient(0.5, null, gradient, kBlue, kRed)!;
          final Gradient disappearing =
              tween.lerpGradient(0.5, gradient, null, kRed, kBlue)!;
          expect(appearing.runtimeType, gradient.runtimeType);
          expect(appearing, disappearing);
          expect(appearing.colors, <Color>[
            for (final Color color in gradient.colors)
              Color.lerp(kBlue, color, 0.5)!,
          ]);
        }
      });

      test('returns null for one gradient of another type', () {
        const Gradient custom = TestGradient(colors: <Color>[kBlue, kRed]);
        expect(tween.lerpGradient(0.5, null, custom, kBlue, kRed), isNull);
        expect(tween.lerpGradient(0.5, custom, null, kBlue, kRed), isNull);
      });

      test('lerps two gradients with Gradient.lerp', () {
        expect(tween.lerpGradient(0.5, kSweep, kSweep2, kBlue, kRed),
            Gradient.lerp(kSweep, kSweep2, 0.5));
      });
    });

    group('t outside of 0..1 (e.g. elastic curves)', () {
      test('does not throw', () {
        for (final double t in <double>[-0.3, 1.3]) {
          for (final (BoxDecoration a, BoxDecoration b)
              in <(BoxDecoration, BoxDecoration)>[
            (kBlueBox, kRedBox),
            (kBlueBox, kLinearBox),
            (kLinearBox, kSweepBox),
            (kRedImageBox, kBlueImageBox),
            (kCircleBox, kBorderedBox),
          ]) {
            expect(() => lerpAt(a, b, t), returnsNormally);
          }
        }
      });
    });
  });

  group('SmoothDecorationTween painting', () {
    // Pairs that should animate continuously: painting the tween at t = 0 and
    // t = 1 must look (almost) the same as painting it at t = 0.001 and
    // t = 0.999.
    final List<(String, Decoration, Decoration)> pairs =
        <(String, Decoration, Decoration)>[
      ('color -> color', kBlueBox, kRedBox),
      ('translucent color -> image', kTranslucentBox, kRedImageBox),
      ('color -> image', kBlueBox, kRedImageBox),
      ('image -> color', kRedImageBox, kBlueBox),
      ('image -> image', kRedImageBox, kBlueImageBox),
      ('image -> image (reverse)', kBlueImageBox, kRedImageBox),
      ('color -> linear', kBlueBox, kLinearBox),
      ('linear -> sweep', kLinearBox, kSweepBox),
      ('radial -> linear', kRadialBox, kLinear4Box),
      ('linear -> image', kLinearBox, kRedImageBox),
      ('image -> linear', kRedImageBox, kLinearBox),
      ('image + translucent color -> sweep', kBlueImageBox, kSweepBox),
      ('sweep -> image + translucent color', kSweepBox, kBlueImageBox),
      // (Shadows are kept to the same count: BoxShadow.lerpList pops new
      // shadows in at their full color, which is Flutter's behavior.)
      (
        'bordered -> shadowed linear',
        kBorderedBox,
        kShadowedLinearBox.copyWith(
          boxShadow: kShadowedLinearBox.boxShadow!.sublist(0, 1),
        ),
      ),
      ('bordered -> image', kBorderedBox, kRedImageBox),
      ('shadowed linear -> sweep', kShadowedLinearBox, kSweepBox),
      ('circle -> image', kCircleBox, kBlueImageBox),
      (
        'translucent color with gradient -> image',
        const BoxDecoration(color: kTranslucentGreen, gradient: kLinear4),
        kRedImageBox,
      ),
      (
        'translucent color with gradient -> gradient',
        const BoxDecoration(color: kTranslucentGreen, gradient: kLinear4),
        kLinearBox,
      ),
      (
        'translucent color with gradient -> sweep',
        const BoxDecoration(color: kTranslucentGreen, gradient: kLinear4),
        kSweepBox,
      ),
      (
        'custom gradient -> color',
        const BoxDecoration(
          gradient: TestGradient(colors: <Color>[kBlue, kTranslucentGreen]),
        ),
        kRedBox,
      ),
      (
        'blend mode color -> image',
        const BoxDecoration(
            color: kRed, backgroundBlendMode: BlendMode.difference),
        kBlueImageBox,
      ),
      (
        'blend mode color -> blend mode color',
        const BoxDecoration(
            color: kRed, backgroundBlendMode: BlendMode.difference),
        const BoxDecoration(
            color: kBlue, backgroundBlendMode: BlendMode.difference),
      ),
    ];

    for (final (String name, Decoration a, Decoration b) in pairs) {
      testWidgets('$name is continuous at both ends',
          (WidgetTester tester) async {
        await precacheTestImages(tester);
        final SmoothDecorationTween tween =
            SmoothDecorationTween(begin: a, end: b);
        final Pixels begin = await renderDecoration(tester, tween.transform(0));
        final Pixels afterBegin =
            await renderDecoration(tester, tween.transform(0.001));
        final Pixels middle =
            await renderDecoration(tester, tween.transform(0.5));
        final Pixels beforeEnd =
            await renderDecoration(tester, tween.transform(0.999));
        final Pixels end = await renderDecoration(tester, tween.transform(1));
        expect(begin, looksLike(afterBegin), reason: 'jump at the start');
        expect(end, looksLike(beforeEnd), reason: 'jump at the end');
        // Sanity check: something actually changes.
        expect(begin.maxDifference(end), greaterThan(10));
        expect(middle.width, begin.width);
        expect(tester.takeException(), isNull);
      });
    }

    group('from an intermediate decoration (interrupted animation)', () {
      final Decoration mix = lerpAt(kBorderedBox, kRedImageBox, 0.5);

      test('returns the exact begin and end at t = 0 and t = 1', () {
        expect(mix, isA<DecorationMix>());
        final SmoothDecorationTween tween =
            SmoothDecorationTween(begin: mix, end: kCircleBox);
        expect(tween.transform(0), same(mix));
        expect(tween.transform(1), same(kCircleBox));
      });

      test('interpolates the padding', () {
        expect(mix.padding, const EdgeInsets.all(2));
        expect(
            lerpAt(mix, kCircleBox, 0.25).padding, const EdgeInsets.all(1.5));
        expect(
            lerpAt(kCircleBox, mix, 0.25).padding, const EdgeInsets.all(0.5));
      });

      test('hit tests and clips like the closest decoration', () {
        const Size size = Size(40, 40);
        const Offset corner = Offset(0.5, 0.5);
        final Decoration early = lerpAt(mix, kCircleBox, 0.25);
        final Decoration late = lerpAt(mix, kCircleBox, 0.75);
        expect(early.hitTest(size, corner), mix.hitTest(size, corner));
        expect(late.hitTest(size, corner), isFalse);
        expect(late.hitTest(size, const Offset(20, 20)), isTrue);
        const Rect rect = Rect.fromLTWH(0, 0, 40, 40);
        expect(late.getClipPath(rect, TextDirection.ltr).getBounds(), rect);
        expect(late.debugAssertIsValid(), isTrue);
        expect(late.isComplex, isTrue);
        expect(
            lerpAt(kBlueBox, lerpAt(kBlueBox, kRedImageBox, 0.5), 0.5)
                .isComplex,
            isFalse);
      });

      test('is equal for equal arguments', () {
        expect(lerpAt(mix, kCircleBox, 0.25), lerpAt(mix, kCircleBox, 0.25));
        expect(lerpAt(mix, kCircleBox, 0.25).hashCode,
            lerpAt(mix, kCircleBox, 0.25).hashCode);
        expect(
            lerpAt(mix, kCircleBox, 0.25), isNot(lerpAt(mix, kCircleBox, 0.5)));
      });

      for (final (String name, Decoration end) in <(String, Decoration)>[
        ('color', kCircleBox),
        ('image', kBlueImageBox),
        ('gradient', kSweepBox),
        ('an intermediate decoration', lerpAt(kSweepBox, kBlueImageBox, 0.3)),
      ]) {
        testWidgets('paints continuously to $name',
            (WidgetTester tester) async {
          await precacheTestImages(tester);
          final SmoothDecorationTween tween =
              SmoothDecorationTween(begin: mix, end: end);
          expect(
            await renderDecoration(tester, tween.transform(0.001)),
            looksLike(await renderDecoration(tester, mix)),
          );
          expect(
            await renderDecoration(tester, tween.transform(0.999)),
            looksLike(await renderDecoration(tester, end)),
          );
          expect(
            await renderDecoration(tester, tween.transform(0.5)),
            isNot(looksLike(await renderDecoration(tester, end))),
          );
          expect(tester.takeException(), isNull);
        });
      }
    });

    testWidgets('an opaque box stays opaque', (WidgetTester tester) async {
      await precacheTestImages(tester);
      final Map<String, BoxDecoration> boxes = <String, BoxDecoration>{
        'color': kRedBox,
        'linear': kLinear4Box,
        'radial': kRadialBox,
        'sweep': kSweepBox,
        'image': kRedImageBox,
        'color and image': kRedImageBox.copyWith(color: kBlue),
        'border': kBorderedBox,
      };
      for (final MapEntry<String, BoxDecoration>(key: from, value: begin)
          in boxes.entries) {
        for (final MapEntry<String, BoxDecoration>(key: to, value: end)
            in boxes.entries) {
          for (final double t in <double>[0.2, 0.5]) {
            // Something black behind the box must not make a difference.
            final Decoration decoration = lerpAt(begin, end, t);
            final Pixels onWhite = await renderDecoration(tester, decoration);
            final Pixels onBlack = await renderWidget(
              tester,
              ColoredBox(
                color: const Color(0xFF000000),
                child: DecoratedBox(decoration: decoration),
              ),
            );
            expect(onBlack.at(30, 40),
                matchesColor(onWhite.at(30, 40), tolerance: 1),
                reason: '$from to $to at $t');
          }
        }
      }
    });

    testWidgets('a shadow that appears is invisible at first',
        (WidgetTester tester) async {
      const BoxDecoration glass = BoxDecoration(color: Color(0x20FFFFFF));
      final Pixels before = await renderDecoration(tester, glass);
      final Pixels start = await renderDecoration(
        tester,
        lerpAt(
          glass,
          glass.copyWith(boxShadow: const <BoxShadow>[
            BoxShadow(offset: Offset(0, 4), blurRadius: 8),
          ]),
          0.01,
        ),
      );
      expect(start.at(30, 30), matchesColor(before.at(30, 30), tolerance: 3));
    });

    testWidgets('image to image paints the expected colors',
        (WidgetTester tester) async {
      await precacheTestImages(tester);
      final BoxDecoration blue = BoxDecoration(
          image: DecorationImage(image: kBlueImage, fit: BoxFit.fill));
      final SmoothDecorationTween tween =
          SmoothDecorationTween(begin: kRedImageBox, end: blue);
      final Pixels pixels =
          await renderDecoration(tester, tween.transform(0.5));
      expect(pixels.at(30, 30),
          matchesColor(const Color(0xFF800080), tolerance: 3));
      // Outside of the decoration.
      expect(pixels.at(2, 2), matchesColor(const Color(0xFFFFFFFF)));
    });

    testWidgets('color to image paints the expected colors',
        (WidgetTester tester) async {
      await precacheTestImages(tester);
      final SmoothDecorationTween tween = SmoothDecorationTween(
        begin: const BoxDecoration(color: Color(0xFF0000FF)),
        end: kRedImageBox,
      );
      final Pixels pixels =
          await renderDecoration(tester, tween.transform(0.5));
      // Nothing of the white page behind it.
      expect(pixels.at(30, 30),
          matchesColor(const Color(0xFF800080), tolerance: 3));
    });
  });

  group('Of two colors, the more opaque one counts more', () {
    const Color white = Color(0xFFFFFFFF);
    const Color black = Color(0xFF000000);
    const Color transparent = Color(0x00000000);
    const Color yellow = Color(0xFFFFCC00);

    BoxDecoration between(BoxDecoration a, BoxDecoration b, double t) =>
        SmoothDecorationTween(begin: a, end: b).lerp(t) as BoxDecoration;
    void expectColor(Color? actual, Color expected) {
      expect(actual!.a, closeTo(expected.a, 1e-9));
      expect(actual.r, closeTo(expected.r, 1e-9));
      expect(actual.g, closeTo(expected.g, 1e-9));
      expect(actual.b, closeTo(expected.b, 1e-9));
    }

    test('so nothing gets dark on the way from transparent', () {
      for (final double t in <double>[0.01, 0.3, 0.5, 0.99]) {
        final Color expected = white.withValues(alpha: t);
        expectColor(
            between(const BoxDecoration(color: transparent),
                    const BoxDecoration(color: white), t)
                .color,
            expected);
        expectColor(
            between(const BoxDecoration(color: white),
                    const BoxDecoration(color: transparent), 1 - t)
                .color,
            expected);
        for (final Gradient gradient in const <Gradient>[
          LinearGradient(colors: <Color>[white, white]),
          RadialGradient(colors: <Color>[white, white, white]),
          SweepGradient(colors: <Color>[white, white]),
        ]) {
          for (final BoxDecoration nothing in const <BoxDecoration>[
            BoxDecoration(),
            BoxDecoration(color: transparent),
            BoxDecoration(color: Color(0x00FF0000)),
          ]) {
            final BoxDecoration box =
                between(nothing, BoxDecoration(gradient: gradient), t);
            for (final Color color in box.gradient!.colors) {
              expectColor(color, expected);
            }
          }
        }
        // They don't have the same number of colors.
        final Gradient gradient = between(
                const BoxDecoration(
                    gradient: LinearGradient(
                        colors: <Color>[transparent, transparent])),
                const BoxDecoration(
                    gradient:
                        LinearGradient(colors: <Color>[white, black, white])),
                t)
            .gradient!;
        expect(gradient.stops, <double>[0, 0.5, 1]);
        for (int i = 0; i < 3; i += 1) {
          expectColor(gradient.colors[i],
              (i == 1 ? black : white).withValues(alpha: t));
        }
        expectColor(
            between(
                    const BoxDecoration(boxShadow: <BoxShadow>[
                      BoxShadow(color: transparent, blurRadius: 3)
                    ]),
                    const BoxDecoration(boxShadow: <BoxShadow>[
                      BoxShadow(color: white, blurRadius: 3)
                    ]),
                    t)
                .boxShadow!
                .single
                .color,
            expected);
      }
    });

    test('and one that has almost faded away is almost not there', () {
      const BoxDecoration end =
          BoxDecoration(gradient: LinearGradient(colors: <Color>[kBlue, kRed]));
      final BoxDecoration almost =
          BoxDecoration(color: yellow.withValues(alpha: 1e-4));
      for (final double t in <double>[0.2, 0.5, 0.8]) {
        final List<Color> without =
            between(const BoxDecoration(), end, t).gradient!.colors;
        final List<Color> with_ = between(almost, end, t).gradient!.colors;
        for (int i = 0; i < 2; i += 1) {
          expect(with_[i].r, closeTo(without[i].r, 1e-3));
          expect(with_[i].g, closeTo(without[i].g, 1e-3));
          expect(with_[i].b, closeTo(without[i].b, 1e-3));
          expect(with_[i].a, closeTo(without[i].a, 1e-3));
        }
      }
    });

    test('and nothing changes if both are equally opaque', () {
      for (final double opacity in <double>[1, 0.4, 0]) {
        final Color a = kBlue.withValues(alpha: opacity);
        final Color b = yellow.withValues(alpha: opacity);
        for (final double t in <double>[-0.2, 0.3, 0.5, 1.2]) {
          expect(
              between(BoxDecoration(color: a), BoxDecoration(color: b), t)
                  .color,
              Color.lerp(a, b, t));
        }
      }
    });

    test('also if a curve overshoots', () {
      final Color a = kBlue.withValues(alpha: 0.2);
      for (final double t in <double>[-3, -0.3, 1.3, 3]) {
        for (final (Color begin, Color end) in <(Color, Color)>[
          (a, yellow),
          (yellow, a),
          (transparent, a),
          (a, transparent),
        ]) {
          final Color color =
              between(BoxDecoration(color: begin), BoxDecoration(color: end), t)
                  .color!;
          for (final double part in <double>[
            color.a,
            color.r,
            color.g,
            color.b
          ]) {
            expect(part, inInclusiveRange(0, 1));
          }
        }
      }
    });
  });
}
