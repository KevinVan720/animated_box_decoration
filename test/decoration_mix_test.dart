import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:animated_box_decoration/src/decoration_mix.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'test_utils.dart';

const Color kBlue = Color(0xFF2196F3);
const Color kRed = Color(0xFFF44336);
const LinearGradient kLinear = LinearGradient(
  colors: <Color>[Color(0xFF000000), Color(0xFF358F74)],
);
const SweepGradient kSweep = SweepGradient(
  colors: <Color>[Color(0xFFFF0000), Color(0xFF00FF00)],
);
const BoxDecoration kBlueBox = BoxDecoration(color: kBlue);
const BoxDecoration kLinearBox = BoxDecoration(gradient: kLinear);
const BoxDecoration kSweepBox = BoxDecoration(gradient: kSweep);
final BoxDecoration kRedImageBox = BoxDecoration(
  image: DecorationImage(image: kRedImage, fit: BoxFit.fill),
);

/// Covers only the center of the box, and only partly.
final BoxDecoration kSmallImageBox = BoxDecoration(
  color: const Color(0x804CAF50),
  image: DecorationImage(
      image: kBlueImage, fit: BoxFit.none, scale: 0.2, opacity: 0.6),
);

/// A [Border] of an app's own.
class DashedBorder extends BoxBorder {
  const DashedBorder();

  @override
  BorderSide get top => const BorderSide();

  @override
  BorderSide get bottom => const BorderSide();

  @override
  EdgeInsetsGeometry get dimensions => const EdgeInsets.all(1);

  @override
  bool get isUniform => true;

  @override
  BoxBorder scale(double t) => this;

  @override
  void paint(
    Canvas canvas,
    Rect rect, {
    TextDirection? textDirection,
    BoxShape shape = BoxShape.rectangle,
    BorderRadius? borderRadius,
  }) {
    canvas.drawRect(rect.inflate(5), Paint()..style = PaintingStyle.stroke);
  }
}

/// A subclass of [Border] that also paints outside of the box.
class GlowingBorder extends Border {
  const GlowingBorder()
      : super.fromBorderSide(const BorderSide(color: Color(0xFF3F51B5)));

  @override
  void paint(
    Canvas canvas,
    Rect rect, {
    TextDirection? textDirection,
    BoxShape shape = BoxShape.rectangle,
    BorderRadius? borderRadius,
  }) {
    canvas.drawRect(
        rect.inflate(6),
        Paint()
          ..color = const Color(0x803F51B5)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4);
  }
}

/// Moves a gradient, for example to let something shimmer.
class SlideTransform extends GradientTransform {
  const SlideTransform(this.offset);

  final double offset;

  @override
  Matrix4? transform(Rect bounds, {TextDirection? textDirection}) =>
      Matrix4.translationValues(bounds.width * offset, 0, 0);

  @override
  bool operator ==(Object other) =>
      other is SlideTransform && other.offset == offset;

  @override
  int get hashCode => offset.hashCode;
}

/// An [ImageStreamCompleter] that is driven by the test.
class TestImageStreamCompleter extends ImageStreamCompleter {
  bool get listening => hasListeners;

  void emit(ImageInfo info) => setImage(info);
}

/// An [ImageProvider] whose image arrives when the test says so.
class TestImageProvider extends ImageProvider<TestImageProvider> {
  final TestImageStreamCompleter completer = TestImageStreamCompleter();

  @override
  Future<TestImageProvider> obtainKey(ImageConfiguration configuration) =>
      SynchronousFuture<TestImageProvider>(this);

  @override
  void resolveStreamForKey(
    ImageConfiguration configuration,
    ImageStream stream,
    TestImageProvider key,
    ImageErrorListener handleError,
  ) {
    stream.setCompleter(completer);
  }
}

ui.Image createSolidImage() {
  final ui.PictureRecorder recorder = ui.PictureRecorder();
  Canvas(recorder).drawColor(const Color(0xFFFF0000), BlendMode.src);
  final ui.Picture picture = recorder.endRecording();
  final ui.Image image = picture.toImageSync(2, 2);
  picture.dispose();
  return image;
}

/// Fades from [a] to [b].
DecorationMix mix(Decoration a, Decoration b, [double t = 0.5]) =>
    DecorationMix.lerp(a, b, t) as DecorationMix;

/// How much is visible of each decoration in [mix].
Map<Decoration, double> sharesOf(Decoration mix) => <Decoration, double>{
      for (final (Decoration part, double share)
          in (mix as DecorationMix).parts)
        part: share,
    };

double sumOf(Decoration mix) => (mix as DecorationMix)
    .parts
    .fold(0.0, (double sum, (Decoration, double) part) => sum + part.$2);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('lerp', () {
    test('gives each background a share', () {
      final DecorationMix result = mix(kLinearBox, kSweepBox, 0.25);
      expect(sharesOf(result),
          <Decoration, double>{kLinearBox: 0.75, kSweepBox: 0.25});
      expect(result.frame, const BoxDecoration());
    });

    test('interpolates the frame', () {
      final BoxDecoration a = kLinearBox.copyWith(
        border: Border.all(width: 4),
        borderRadius: BorderRadius.circular(8),
        boxShadow: const <BoxShadow>[BoxShadow(blurRadius: 4)],
      );
      final DecorationMix result = mix(a, kSweepBox, 0.25);
      expect(
        result.frame,
        BoxDecoration(
          border: Border.all(width: 3),
          borderRadius: BorderRadius.circular(6),
          // Shadows also fade.
          boxShadow: const <BoxShadow>[
            BoxShadow(
              color: Color.from(alpha: 0.75, red: 0, green: 0, blue: 0),
              blurRadius: 3,
            ),
          ],
        ),
      );
      // The frame is not part of the backgrounds.
      expect(sharesOf(result).keys, <Decoration>[kLinearBox, kSweepBox]);
    });

    test('uses the images as they are', () {
      // Copying them could lose a property that this package doesn't know.
      final DecorationMix result = mix(kRedImageBox, kSmallImageBox);
      expect(
        result.parts
            .map(
                ((Decoration, double) part) => (part.$1 as BoxDecoration).image)
            .toList(),
        <Matcher>[
          same(kRedImageBox.image),
          same(kSmallImageBox.image),
        ],
      );
    });

    test('does not fade between equal backgrounds', () {
      expect(
        DecorationMix.lerp(
          kRedImageBox,
          kRedImageBox.copyWith(borderRadius: BorderRadius.circular(8)),
          0.5,
        ),
        kRedImageBox.copyWith(borderRadius: BorderRadius.circular(4)),
      );
    });

    test('continues from another mix', () {
      final DecorationMix interrupted = mix(kLinearBox, kSweepBox, 0.4);
      final DecorationMix back = mix(interrupted, kLinearBox);
      expect(sharesOf(back)[kLinearBox], moreOrLessEquals(0.6 * 0.5 + 0.5));
      expect(sharesOf(back)[kSweepBox], moreOrLessEquals(0.4 * 0.5));

      final DecorationMix third = mix(interrupted, kRedImageBox);
      expect(sharesOf(third)[kLinearBox], moreOrLessEquals(0.3));
      expect(sharesOf(third)[kSweepBox], moreOrLessEquals(0.2));
      expect(sharesOf(third)[kRedImageBox], moreOrLessEquals(0.5));

      // In the other direction, and between two mixes.
      expect(sharesOf(mix(kRedImageBox, interrupted)), hasLength(3));
      expect(sharesOf(mix(interrupted, third)), hasLength(3));
    });

    test('interpolates the backgrounds that it can', () {
      final DecorationMix interrupted = mix(kLinearBox, kSweepBox, 0.4);
      final DecorationMix result = mix(interrupted, kBlueBox);
      // The color and the linear gradient have become one: 0.3 of the gradient
      // and 0.5 of the color.
      expect(result.parts, hasLength(2));
      final BoxDecoration merged = result.parts.first.$1 as BoxDecoration;
      expect(merged.gradient, isA<LinearGradient>());
      expect(merged.gradient!.colors, <Color>[
        for (final Color color in kLinear.colors)
          Color.lerp(color, kBlue, 0.5 / 0.8)!,
      ]);
      expect(result.parts.first.$2, moreOrLessEquals(0.8));
      expect(result.parts.last.$1, kSweepBox);
      expect(result.parts.last.$2, moreOrLessEquals(0.2));
    });

    group('does not grow and stays opaque', () {
      test('if an animation goes back and forth', () {
        Decoration current = kLinearBox;
        for (int i = 0; i < 100; i++) {
          current = DecorationMix.lerp(
              current, i.isEven ? kSweepBox : kLinearBox, 0.4);
          expect(sharesOf(current), hasLength(2));
          expect(sumOf(current), moreOrLessEquals(1));
        }
      });

      test('if the target changes in every frame', () {
        // For example while the user drags a slider, or while the theme of the
        // app is animating.
        Decoration current = mix(kLinearBox, kSweepBox, 0.01);
        for (int i = 0; i < 1000; i++) {
          final Color color = Color.fromARGB(255, i % 256, 0, 0);
          current = DecorationMix.lerp(
              current,
              BoxDecoration(
                gradient: SweepGradient(colors: <Color>[color, kBlue]),
              ),
              0.01);
          if (current is! DecorationMix) break;
          expect(current.parts, hasLength(2));
          expect(sumOf(current), moreOrLessEquals(1));
        }
        // Nothing is left of the linear gradient.
        expect(current, isA<BoxDecoration>());
      });

      test('if no picture of a slide show ever arrives completely', () {
        Decoration current = kLinearBox;
        for (int i = 0; i < 100; i++) {
          final BoxDecoration slide = BoxDecoration(
            image: DecorationImage(image: AssetImage('$i.png')),
          );
          current = DecorationMix.lerp(current, slide, 0.4);
          expect(sharesOf(current).length, lessThanOrEqualTo(8));
          expect(sumOf(current), moreOrLessEquals(1));
        }
      });

      test('if the targets have nothing in between', () {
        BoxDecoration target(int i) => BoxDecoration(
              gradient: LinearGradient(
                  colors: kLinear.colors, transform: SlideTransform(i / 100)),
            );
        Decoration current = kSweepBox;
        for (int i = 1; i <= 100; i++) {
          current = DecorationMix.lerp(current, target(i), 0.05);
          final List<(Decoration, double)> parts =
              (current as DecorationMix).parts;
          expect(parts.length, lessThanOrEqualTo(8));
          expect(sumOf(current), moreOrLessEquals(1));
          // What is well visible doesn't jump to something else.
          expect(sharesOf(current)[kSweepBox],
              moreOrLessEquals(math.pow(0.95, i).toDouble()));
          expect(parts.last.$1, target(i));
          expect(parts.last.$2, greaterThanOrEqualTo(0.049));
        }
      });
    });

    test('supports a t outside of 0 to 1', () {
      final BoxDecoration a = kLinearBox
          .copyWith(boxShadow: const <BoxShadow>[BoxShadow(blurRadius: 4)]);
      final BoxDecoration b = kSweepBox.copyWith(
          boxShadow: const <BoxShadow>[BoxShadow(), BoxShadow(blurRadius: 1)]);
      for (final double t in <double>[-0.5, 1.5]) {
        final BoxDecoration result =
            DecorationMix.lerp(a, b, t) as BoxDecoration;
        expect(result.gradient, t < 0 ? kLinear : kSweep);
        for (final BoxShadow shadow in result.boxShadow!) {
          expect(shadow.blurRadius, isNonNegative);
        }
      }
    });

    test('fades from and to nothing', () {
      final DecorationMix half = mix(kLinearBox, kSweepBox);
      final DecorationMix appearing =
          Decoration.lerp(null, half, 0.5)! as DecorationMix;
      // An empty box and a gradient can be interpolated.
      expect(sharesOf(appearing), <Decoration, double>{
        BoxDecoration(gradient: kLinear.scale(0.25 / 0.75)): 0.75,
        kSweepBox: 0.25,
      });
      expect(sharesOf(Decoration.lerp(half, null, 0.5)!), hasLength(2));
    });

    test('fades from and to decorations of other types', () {
      const ShapeDecoration star = ShapeDecoration(
        color: kRed,
        shape: StadiumBorder(),
      );
      final DecorationMix half = mix(kLinearBox, kSweepBox);
      for (final (Decoration a, Decoration b) in <(Decoration, Decoration)>[
        (half, star),
        (star, half),
      ]) {
        final DecorationMix result =
            Decoration.lerp(a, b, 0.5)! as DecorationMix;
        expect(result.frame, isNull);
        expect(sharesOf(result), <Decoration, double>{half: 0.5, star: 0.5});

        // It stays flat if that is interrupted as well.
        final DecorationMix back =
            Decoration.lerp(result, star, 0.5)! as DecorationMix;
        expect(sharesOf(back), <Decoration, double>{half: 0.25, star: 0.75});
      }
    });

    test('does not take a subclass of BoxDecoration apart', () {
      const DottedBox dotted = DottedBox(4, color: kRed);
      final DecorationMix half = mix(kLinearBox, kSweepBox);
      final DecorationMix result = mix(half, dotted);
      expect(result.frame, isNull);
      expect(sharesOf(result), <Decoration, double>{half: 0.5, dotted: 0.5});
    });
  });

  group('box', () {
    final BoxDecoration rounded = kLinearBox.copyWith(
      border: Border.all(width: 4),
      borderRadius: BorderRadius.circular(20),
      boxShadow: const <BoxShadow>[BoxShadow()],
    );
    const BoxDecoration circle =
        BoxDecoration(gradient: kSweep, shape: BoxShape.circle);
    const Size size = Size(40, 40);
    const Offset corner = Offset(1, 1);
    const Rect rect = Rect.fromLTWH(0, 0, 40, 40);

    test('has the padding of its border', () {
      expect(mix(rounded, kSweepBox).padding, const EdgeInsets.all(2));
      expect(mix(kLinearBox, kSweepBox).padding, EdgeInsets.zero);
    });

    test('has the outline of its frame', () {
      final DecorationMix result = mix(rounded, kSweepBox, 0.1);
      expect(result.hitTest(size, corner), isFalse);
      expect(result.hitTest(size, const Offset(20, 20)), isTrue);
      expect(result.getClipPath(rect, TextDirection.ltr).contains(corner),
          isFalse);
      expect(mix(kLinearBox, kSweepBox).hitTest(size, corner), isTrue);
    });

    test('is a circle for half of the time', () {
      final DecorationMix early = mix(circle, rounded, 0.4);
      expect(early.frame!.shape, BoxShape.circle);
      expect(early.frame!.borderRadius, isNull);
      final DecorationMix late = mix(circle, rounded, 0.6);
      expect(late.frame!.shape, BoxShape.rectangle);
      expect(late.frame!.borderRadius, isNotNull);
      expect(early.debugAssertIsValid(), isTrue);
      expect(late.debugAssertIsValid(), isTrue);
    });

    test('is complex if one of its decorations is', () {
      expect(mix(rounded, kSweepBox).isComplex, isTrue);
      expect(mix(kLinearBox, kSweepBox).isComplex, isFalse);
      expect(DecorationMix(<(Decoration, double)>[(rounded, 1)]).isComplex,
          isTrue);
    });

    test('follows the most visible decoration without a frame', () {
      const ShapeDecoration stadium =
          ShapeDecoration(color: kRed, shape: StadiumBorder());
      final DecorationMix half = mix(rounded, kSweepBox);
      final DecorationMix early = mix(half, stadium, 0.1);
      final DecorationMix late = mix(half, stadium, 0.9);
      const Offset nearCorner = Offset(3, 3);
      expect(half.hitTest(size, nearCorner), isTrue);
      expect(stadium.hitTest(size, nearCorner), isFalse);
      expect(early.hitTest(size, nearCorner), isTrue);
      expect(late.hitTest(size, nearCorner), isFalse);
      expect(late.getClipPath(rect, TextDirection.ltr).contains(nearCorner),
          isFalse);
      expect(early.padding, const EdgeInsets.all(1.8));
      expect(early.debugAssertIsValid(), isTrue);
    });

    test('is equal if everything is equal', () {
      final DecorationMix a = mix(rounded, kSweepBox);
      expect(a, a);
      expect(a, mix(rounded, kSweepBox));
      expect(a.hashCode, mix(rounded, kSweepBox).hashCode);
      expect(a, isNot(mix(rounded, kSweepBox, 0.4)));
      expect(a, isNot(mix(kLinearBox, kSweepBox)));
      expect(a, isNot(mix(rounded, kRedImageBox)));
      expect(a, isNot(kSweepBox));
    });

    test('describes itself', () {
      final String description =
          mix(rounded, kSweepBox, 0.25).toDiagnosticsNode().toStringDeep();
      expect(description, contains('frame'));
      expect(description, contains('75%'));
      expect(description, contains('25%'));
    });
  });

  group('painting', () {
    final Map<String, BoxDecoration> frames = <String, BoxDecoration>{
      'nothing else': const BoxDecoration(),
      'rounded corners': BoxDecoration(borderRadius: BorderRadius.circular(12)),
      'a circle': const BoxDecoration(shape: BoxShape.circle),
      'an opaque border': BoxDecoration(
        border: Border.all(width: 4),
        borderRadius: BorderRadius.circular(12),
      ),
      'a translucent border': BoxDecoration(
        border: Border.all(width: 4, color: const Color(0x80FF9800)),
      ),
      'a border outside': BoxDecoration(
        border: Border.all(
            width: 6,
            color: const Color(0x80FF9800),
            strokeAlign: BorderSide.strokeAlignOutside),
        borderRadius: BorderRadius.circular(6),
      ),
      'a directional border': const BoxDecoration(
        border: BorderDirectional(start: BorderSide(width: 5)),
      ),
      'a border of its own': const BoxDecoration(border: DashedBorder()),
      'a border that also paints outside':
          const BoxDecoration(border: GlowingBorder()),
      'shadows': BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        boxShadow: const <BoxShadow>[
          BoxShadow(color: Color(0x80000000), blurRadius: 6),
          BoxShadow(color: Color(0x40FF0000), offset: Offset(4, 4)),
        ],
      ),
    };
    final List<(String, BoxDecoration, BoxDecoration)> backgrounds =
        <(String, BoxDecoration, BoxDecoration)>[
      ('two gradients', kLinearBox, kSweepBox),
      ('a color and an image', kBlueBox, kRedImageBox),
      ('a gradient and a small image', kSweepBox, kSmallImageBox),
      (
        'two gradients behind small images',
        kSweepBox.copyWith(image: kSmallImageBox.image),
        kLinearBox.copyWith(image: kSmallImageBox.image),
      ),
      (
        'a gradient and an image that hangs out of the box',
        kSweepBox,
        BoxDecoration(
          image: DecorationImage(
              image: kBlueImage,
              fit: BoxFit.none,
              scale: 0.2,
              alignment: const Alignment(1.6, -1.6)),
        ),
      ),
      (
        'translucent gradients',
        kLinearBox.copyWith(color: const Color(0x80000000)),
        const BoxDecoration(
          gradient: RadialGradient(
              colors: <Color>[Color(0x00FFFFFF), Color(0xC0FF00FF)]),
        ),
      ),
    ];

    frames.forEach((String frameName, BoxDecoration frame) {
      testWidgets('fades evenly with $frameName', (WidgetTester tester) async {
        await precacheTestImages(tester);
        for (final (String name, BoxDecoration from, BoxDecoration to)
            in backgrounds) {
          final BoxDecoration a = frame.copyWith(
              color: from.color, gradient: from.gradient, image: from.image);
          final BoxDecoration b = frame.copyWith(
              color: to.color, gradient: to.gradient, image: to.image);
          final Pixels aPixels = await renderDecoration(tester, a);
          final Pixels bPixels = await renderDecoration(tester, b);
          for (final double t in <double>[0.1, 0.5, 0.8]) {
            // Every pixel is the average of what it is at both ends. So an
            // opaque box never lets through what is behind it.
            expect(await renderDecoration(tester, mix(a, b, t)),
                looksLike(aPixels.lerpTo(bPixels, t)),
                reason: '$name at $t');
          }
        }
        expect(tester.takeException(), isNull);
      });
    });

    testWidgets('fades evenly to a decoration of another type',
        (WidgetTester tester) async {
      await precacheTestImages(tester);
      final DecorationMix half = mix(kLinearBox, kRedImageBox);
      const ShapeDecoration stadium = ShapeDecoration(
        color: kBlue,
        shape: StadiumBorder(side: BorderSide(width: 3)),
        shadows: <BoxShadow>[BoxShadow(offset: Offset(5, 5))],
      );
      final Pixels halfPixels = await renderDecoration(tester, half);
      final Pixels stadiumPixels = await renderDecoration(tester, stadium);
      final Pixels pixels =
          await renderDecoration(tester, mix(half, stadium, 0.5));
      expect(pixels, looksLike(halfPixels.lerpTo(stadiumPixels, 0.5)));
    });

    group('fades evenly with a blend mode', () {
      /// What is in the center of a box with [decoration]. The colors are
      /// multiplied with the opacity, so they can be added up.
      Future<List<double>> centerOf(
          WidgetTester tester, Decoration decoration) async {
        final Pixels pixels = await renderWidget(
          tester,
          DecoratedBox(
            decoration: const BoxDecoration(color: Color(0xFF80C0FF)),
            child: DecoratedBox(decoration: decoration),
          ),
        );
        final Color color = pixels.at(30, 30);
        return <double>[
          color.a,
          for (final double channel in <double>[color.r, color.g, color.b])
            channel * color.a,
        ];
      }

      Future<void> expectEven(
          WidgetTester tester, BoxDecoration a, BoxDecoration b) async {
        final List<double> start = await centerOf(tester, a);
        final List<double> end = await centerOf(tester, b);
        for (final double t in <double>[0.1, 0.5, 0.8]) {
          final List<double> color = await centerOf(tester, mix(a, b, t));
          for (int i = 0; i < 4; i++) {
            expect(
                color[i],
                moreOrLessEquals(ui.lerpDouble(start[i], end[i], t)!,
                    epsilon: 0.02),
                reason: '$a to $b at $t');
          }
        }
      }

      for (final BlendMode mode in BlendMode.values) {
        if (mode == BlendMode.srcOver) continue;
        testWidgets(mode.name, (WidgetTester tester) async {
          final BoxDecoration box = BoxDecoration(
              color: const Color(0xFF403060), backgroundBlendMode: mode);
          await expectEven(tester, box, const BoxDecoration());
          await expectEven(
              tester, const BoxDecoration(color: Color(0x80FF0000)), box);
          // With what is painted into the layer first.
          await expectEven(
            tester,
            box,
            const BoxDecoration(
              gradient: LinearGradient(
                  colors: <Color>[Color(0xC000FF00), Color(0x4000FF00)]),
            ),
          );
        });
      }

      testWidgets('and an image', (WidgetTester tester) async {
        await precacheTestImages(tester);
        for (final BlendMode mode in <BlendMode>[
          BlendMode.multiply,
          BlendMode.screen,
          BlendMode.modulate,
        ]) {
          await expectEven(
              tester,
              BoxDecoration(
                  color: const Color(0xFF403060), backgroundBlendMode: mode),
              kRedImageBox);
        }
      });

      testWidgets('and a border', (WidgetTester tester) async {
        for (final BoxDecoration frame in <BoxDecoration>[
          BoxDecoration(
              border: Border.all(width: 5, color: const Color(0x60FF9800))),
          BoxDecoration(border: Border.all(width: 4)),
        ]) {
          for (final BlendMode mode in <BlendMode>[
            BlendMode.multiply,
            BlendMode.screen,
            BlendMode.modulate,
          ]) {
            Future<Pixels> render(Decoration decoration) => renderWidget(
                  tester,
                  DecoratedBox(
                    decoration: const BoxDecoration(color: Color(0xFF80C0FF)),
                    child: DecoratedBox(decoration: decoration),
                  ),
                );
            final BoxDecoration a = frame.copyWith(
                color: const Color(0xFF403060), backgroundBlendMode: mode);
            final Pixels aPixels = await render(a);
            final Pixels bPixels = await render(frame);
            for (final double t in <double>[0.1, 0.5, 0.8]) {
              expect(await render(mix(a, frame, t)),
                  looksLike(aPixels.lerpTo(bPixels, t)),
                  reason: '${mode.name} at $t');
            }
          }
        }
      });

      testWidgets('and a translucent color', (WidgetTester tester) async {
        // These are only useful with one.
        for (final BlendMode mode in <BlendMode>[
          BlendMode.dstIn,
          BlendMode.dstOut,
        ]) {
          for (final BoxDecoration box in <BoxDecoration>[
            BoxDecoration(
                color: const Color(0x60403060), backgroundBlendMode: mode),
            BoxDecoration(
              gradient: const LinearGradient(
                  colors: <Color>[Color(0xFF403060), Color(0x00403060)]),
              backgroundBlendMode: mode,
            ),
          ]) {
            await expectEven(tester, box, const BoxDecoration());
          }
        }
        // This erases everything, no matter the color.
        await expectEven(
          tester,
          const BoxDecoration(
              color: Color(0x00000000), backgroundBlendMode: BlendMode.clear),
          const BoxDecoration(),
        );
      });
    });

    testWidgets('keeps the blend mode of each background',
        (WidgetTester tester) async {
      await precacheTestImages(tester);
      final BoxDecoration a = BoxDecoration(
        color: const Color(0xFFFF0000),
        backgroundBlendMode: BlendMode.difference,
        border: Border.all(color: kBlue),
      );
      final BoxDecoration b = kSmallImageBox.copyWith(
        backgroundBlendMode: BlendMode.multiply,
        boxShadow: const <BoxShadow>[BoxShadow(color: kRed, spreadRadius: 4)],
      );
      expect(await renderDecoration(tester, mix(a, b, 0.003)),
          looksLike(await renderDecoration(tester, a)));
      expect(await renderDecoration(tester, mix(a, b, 0.997)),
          looksLike(await renderDecoration(tester, b)));
    });

    test('repaints when an image arrives, and releases it in the end', () {
      const ImageConfiguration configuration = ImageConfiguration(
        size: Size(20, 30),
        textDirection: TextDirection.ltr,
      );
      final TestImageProvider first = TestImageProvider();
      final TestImageProvider second = TestImageProvider();
      int changes = 0;
      final BoxPainter painter = mix(
        BoxDecoration(image: DecorationImage(image: first)),
        BoxDecoration(image: DecorationImage(image: second)),
      ).createBoxPainter(() => changes++);
      painter.paint(TestRecordingCanvas(), Offset.zero, configuration);
      expect(first.completer.listening, isTrue);
      expect(second.completer.listening, isTrue);

      final ui.Image image = createSolidImage();
      first.completer.emit(ImageInfo(image: image.clone()));
      expect(changes, 1);
      second.completer.emit(ImageInfo(image: image.clone()));
      expect(changes, 2);
      painter.paint(TestRecordingCanvas(), Offset.zero, configuration);

      painter.dispose();
      expect(first.completer.listening, isFalse);
      expect(second.completer.listening, isFalse);
      image.dispose();
    });

    test('needs a callback for images', () {
      expect(mix(kLinearBox, kRedImageBox).createBoxPainter,
          throwsA(isA<Error>()));
      expect(mix(kLinearBox, kSweepBox).createBoxPainter, returnsNormally);
    });
  });
}
