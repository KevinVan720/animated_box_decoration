import 'package:animated_box_decoration/animated_box_decoration.dart';
import 'package:example/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// The decoration of the [SmoothAnimatedContainer] in [parent] right now.
Decoration decorationIn(WidgetTester tester, Finder parent) {
  return tester
      .widget<DecoratedBox>(find
          .descendant(
            of: find.descendant(
              of: parent,
              matching: find.byType(SmoothAnimatedContainer),
            ),
            matching: find.byType(DecoratedBox),
          )
          .first)
      .decoration;
}

void main() {
  testWidgets('fits on a small phone with large text', (tester) async {
    tester.view
      ..physicalSize = const Size(320, 640)
      ..devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    await tester.pumpWidget(const MyApp());
    await tester.scrollUntilVisible(find.byType(ButtonDemo), 200,
        scrollable: find.byType(Scrollable).first);
    expect(tester.takeException(), isNull);
  });

  testWidgets('animates to every background', (tester) async {
    await tester.pumpWidget(const MyApp());
    final Finder demo = find.byType(ComparisonDemo);
    for (final MapEntry<String, BoxDecoration>(key: name, value: background)
        in backgrounds.entries) {
      await tester.tap(find.widgetWithText(ChoiceChip, name));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(tester.takeException(), isNull);
      await tester.pumpAndSettle();
      final BoxDecoration decoration =
          decorationIn(tester, demo) as BoxDecoration;
      expect(decoration.color, background.color);
      expect(decoration.gradient, background.gradient);
      expect(decoration.image, background.image);
    }
  });

  testWidgets('can be slowed down', (tester) async {
    await tester.pumpWidget(const MyApp());
    await tester.tap(find.text('Slow motion'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Linear'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 3));
    final Finder demo = find.byType(ComparisonDemo);
    expect(decorationIn(tester, demo), isNot(backgrounds['Linear']));
    expect(tester.hasRunningAnimations, isTrue);
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
  });

  testWidgets('selects a plan', (tester) async {
    await tester.pumpWidget(const MyApp());
    final Finder team = find.widgetWithText(PlanCard, 'Team');
    await tester.ensureVisible(team);
    await tester.pumpAndSettle();
    expect((decorationIn(tester, team) as BoxDecoration).gradient, isNull);
    await tester.tap(team);
    await tester.pumpAndSettle();
    expect((decorationIn(tester, team) as BoxDecoration).gradient, isNotNull);
    final Finder pro = find.widgetWithText(PlanCard, 'Pro');
    expect((decorationIn(tester, pro) as BoxDecoration).gradient, isNull);
  });

  testWidgets('rotates the gradient of the button', (tester) async {
    await tester.pumpWidget(const MyApp());
    final Finder demo = find.byType(ButtonDemo);
    await tester.scrollUntilVisible(demo, 200,
        scrollable: find.byType(Scrollable).first);
    double rotation() =>
        ((decorationIn(tester, demo) as BoxDecoration).gradient!.transform!
                as GradientRotation)
            .radians;
    expect(rotation(), 0);
    final TestGesture gesture =
        await tester.startGesture(tester.getCenter(find.text('Get started')));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(milliseconds: 100));
    final double pressed = rotation();
    expect(pressed, greaterThan(0));
    await gesture.up();
    await tester.pumpAndSettle();
    expect(rotation(), 0);
  });
}
