import 'dart:math' as math;

import 'package:animated_box_decoration/animated_box_decoration.dart';
import 'package:flutter/material.dart';

void main() => runApp(const MyApp());

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'animated_box_decoration example',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(colorSchemeSeed: Colors.indigo),
      darkTheme: ThemeData(
        colorSchemeSeed: Colors.indigo,
        brightness: Brightness.dark,
      ),
      home: const ExamplePage(),
    );
  }
}

class ExamplePage extends StatelessWidget {
  const ExamplePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('animated_box_decoration')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: const <Widget>[
              Heading('Any background to any other'),
              ComparisonDemo(),
              Heading('A card that is selected'),
              PlansDemo(),
              Heading('A button that is pressed'),
              ButtonDemo(),
            ],
          ),
        ),
      ),
    );
  }
}

class Heading extends StatelessWidget {
  const Heading(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: Text(text, style: Theme.of(context).textTheme.titleMedium),
    );
  }
}

/// The backgrounds to choose from.
const Map<String, BoxDecoration> backgrounds = <String, BoxDecoration>{
  'Color': BoxDecoration(color: Color(0xFF3F51B5)),
  'Linear': BoxDecoration(
    gradient: LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: <Color>[Color(0xFFFF8A00), Color(0xFFE52E71)],
    ),
  ),
  'Radial': BoxDecoration(
    gradient: RadialGradient(
      center: Alignment.topRight,
      radius: 1.6,
      colors: <Color>[Color(0xFF7CF5D0), Color(0xFF0B7A75), Color(0xFF10264A)],
    ),
  ),
  'Sweep': BoxDecoration(
    gradient: SweepGradient(
      colors: <Color>[
        Color(0xFFF6EA41),
        Color(0xFFD13ABD),
        Color(0xFF4568DC),
        Color(0xFFF6EA41),
      ],
    ),
  ),
  'Day': BoxDecoration(
    image: DecorationImage(
      image: AssetImage('images/day.jpg'),
      fit: BoxFit.cover,
    ),
  ),
  'Night': BoxDecoration(
    image: DecorationImage(
      image: AssetImage('images/night.jpg'),
      fit: BoxFit.cover,
    ),
  ),
};

/// Animates an [AnimatedContainer] and a [SmoothAnimatedContainer] to the same
/// background.
///
/// Tap several backgrounds quickly to see that an animation can be interrupted.
class ComparisonDemo extends StatefulWidget {
  const ComparisonDemo({super.key});

  @override
  State<ComparisonDemo> createState() => _ComparisonDemoState();
}

class _ComparisonDemoState extends State<ComparisonDemo> {
  String _selected = backgrounds.keys.first;
  bool _isSlow = false;

  @override
  Widget build(BuildContext context) {
    final BoxDecoration decoration = backgrounds[_selected]!
        .copyWith(borderRadius: BorderRadius.circular(24));
    final Duration duration = Duration(milliseconds: _isSlow ? 4000 : 800);
    return Column(
      children: <Widget>[
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Expanded(
              child: Preview(
                name: 'AnimatedContainer',
                child: AnimatedContainer(
                  duration: duration,
                  decoration: decoration,
                ),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Preview(
                name: 'SmoothAnimatedContainer',
                child: SmoothAnimatedContainer(
                  duration: duration,
                  decoration: decoration,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          alignment: WrapAlignment.center,
          children: <Widget>[
            for (final String name in backgrounds.keys)
              ChoiceChip(
                avatar: DecoratedBox(
                  decoration:
                      backgrounds[name]!.copyWith(shape: BoxShape.circle),
                  child: const SizedBox.expand(),
                ),
                label: Text(name),
                showCheckmark: false,
                selected: name == _selected,
                onSelected: (_) => setState(() => _selected = name),
              ),
          ],
        ),
        SwitchListTile(
          title: const Text('Slow motion'),
          value: _isSlow,
          onChanged: (bool value) => setState(() => _isSlow = value),
        ),
      ],
    );
  }
}

/// Shows [child] on a checkerboard, so that you notice if it is see-through.
class Preview extends StatelessWidget {
  const Preview({super.key, required this.name, required this.child});

  final String name;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: <Widget>[
        SizedBox(
          height: 180,
          width: double.infinity,
          child: CustomPaint(
            painter: CheckerboardPainter(
              Theme.of(context).colorScheme.outlineVariant,
            ),
            child: Padding(padding: const EdgeInsets.all(12), child: child),
          ),
        ),
        const SizedBox(height: 8),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(name, style: Theme.of(context).textTheme.labelLarge),
        ),
      ],
    );
  }
}

class CheckerboardPainter extends CustomPainter {
  const CheckerboardPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    const double side = 12;
    final Paint paint = Paint()..color = color;
    canvas.clipRect(Offset.zero & size);
    for (int row = 0; row * side < size.height; row++) {
      for (int column = row % 2; column * side < size.width; column += 2) {
        canvas.drawRect(
          Rect.fromLTWH(column * side, row * side, side, side),
          paint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(CheckerboardPainter oldDelegate) =>
      oldDelegate.color != color;
}

/// Animates a color, a border and a shadow together.
class PlansDemo extends StatefulWidget {
  const PlansDemo({super.key});

  @override
  State<PlansDemo> createState() => _PlansDemoState();
}

class _PlansDemoState extends State<PlansDemo> {
  static const Map<String, String> _plans = <String, String>{
    'Free': r'$0',
    'Pro': r'$8',
    'Team': r'$20',
  };

  String _selected = 'Pro';

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        for (final MapEntry<String, String>(key: name, value: price)
            in _plans.entries)
          Expanded(
            child: PlanCard(
              name: name,
              price: price,
              isSelected: name == _selected,
              onSelected: () => setState(() => _selected = name),
            ),
          ),
      ],
    );
  }
}

class PlanCard extends StatelessWidget {
  const PlanCard({
    super.key,
    required this.name,
    required this.price,
    required this.isSelected,
    required this.onSelected,
  });

  final String name;
  final String price;
  final bool isSelected;
  final VoidCallback onSelected;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    return Semantics(
      button: true,
      selected: isSelected,
      child: GestureDetector(
        onTap: onSelected,
        child: SmoothAnimatedContainer(
          duration: const Duration(milliseconds: 400),
          curve: Curves.easeInOut,
          margin: const EdgeInsets.symmetric(horizontal: 6),
          padding: const EdgeInsets.symmetric(vertical: 24),
          decoration: isSelected
              ? const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: <Color>[Color(0xFF6A5AE0), Color(0xFF2B2D8C)],
                  ),
                  borderRadius: BorderRadius.all(Radius.circular(24)),
                  boxShadow: <BoxShadow>[
                    BoxShadow(
                      color: Color(0x806A5AE0),
                      offset: Offset(0, 8),
                      blurRadius: 20,
                    ),
                  ],
                )
              : BoxDecoration(
                  color: colors.surface,
                  border: Border.all(color: colors.outlineVariant),
                  borderRadius: const BorderRadius.all(Radius.circular(12)),
                ),
          child: AnimatedDefaultTextStyle(
            duration: const Duration(milliseconds: 400),
            style: Theme.of(context).textTheme.bodyLarge!.copyWith(
                  color: isSelected ? Colors.white : colors.onSurface,
                ),
            child: Column(
              children: <Widget>[
                Text(name),
                Text(
                  price,
                  style: const TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Rotates the gradient of a button while it is hovered, focused or pressed.
class ButtonDemo extends StatefulWidget {
  const ButtonDemo({super.key});

  @override
  State<ButtonDemo> createState() => _ButtonDemoState();
}

class _ButtonDemoState extends State<ButtonDemo> {
  final WidgetStatesController _states = WidgetStatesController();

  @override
  void dispose() {
    _states.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ListenableBuilder(
        listenable: _states,
        builder: (BuildContext context, Widget? child) {
          final bool isActive = _states.value.isNotEmpty;
          return SmoothAnimatedContainer(
            duration: const Duration(milliseconds: 600),
            curve: Curves.easeOut,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(40),
              gradient: LinearGradient(
                colors: const <Color>[Color(0xFFFF8A00), Color(0xFFD13ABD)],
                transform: GradientRotation(isActive ? math.pi : 0),
              ),
              boxShadow: <BoxShadow>[
                if (isActive)
                  const BoxShadow(color: Color(0x99E52E71), blurRadius: 24),
              ],
            ),
            child: child,
          );
        },
        child: TextButton(
          statesController: _states,
          style: TextButton.styleFrom(
            foregroundColor: Colors.white,
            overlayColor: Colors.transparent,
            padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 20),
          ),
          onPressed: () {},
          child: const Text('Get started'),
        ),
      ),
    );
  }
}
