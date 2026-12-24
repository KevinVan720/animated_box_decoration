# animated_box_decoration

An animated container that goes smoothly from any background to any other:
colors, gradients and images.

<img src="https://raw.githubusercontent.com/KevinVan720/animated_box_decoration/main/screenshots/frames.webp" width="760" alt="Five moments of three animations. The box of AnimatedContainer becomes see-through on the way, the one of SmoothAnimatedContainer does not.">

`SmoothAnimatedContainer` works like Flutter's `AnimatedContainer`. The
difference is what happens on the way: in an `AnimatedContainer`, an opaque box
becomes see-through when its background changes from a color to a gradient or an
image. Here it stays opaque.

## Usage

Use `SmoothAnimatedContainer` in place of `AnimatedContainer`. It has the same
parameters:

```dart
import 'package:animated_box_decoration/animated_box_decoration.dart';

SmoothAnimatedContainer(
  duration: const Duration(milliseconds: 300),
  padding: const EdgeInsets.all(24),
  decoration: isSelected
      ? const BoxDecoration(
          gradient: LinearGradient(colors: [Colors.indigo, Colors.purple]),
        )
      : const BoxDecoration(color: Colors.white),
  child: const Text('Pro'),
)
```

You can change the decoration again while it is still animating. The container
continues from what it is showing at that moment.

### With an animation of your own

`SmoothDecorationTween` gives you every step between two decorations. Use it
where Flutter takes a `DecorationTween`:

```dart
DecoratedBoxTransition(
  decoration: SmoothDecorationTween(
    begin: const BoxDecoration(color: Colors.white),
    end: const BoxDecoration(
      image: DecorationImage(image: AssetImage('images/night.jpg')),
    ),
  ).animate(controller),
  child: child,
)
```

## What happens on the way

| Between | `AnimatedContainer` | `SmoothAnimatedContainer` |
| --- | --- | --- |
| A color and a gradient | 75% see-through half way | The color turns into the gradient |
| `Colors.transparent` and white | Gray half way | Fades |
| Two kinds of gradients | Gone half way | Cross-fades |
| An image and a color or gradient | 25% see-through half way | Cross-fades |
| Two images | Cross-fades | Cross-fades |
| Two rotations of a gradient | Jumps half way | Rotates |
| Color stops in other places | Hard edges are blurry on the way | The stops move |
| Two tile modes of a gradient | Jumps half way | Cross-fades |
| Two blend modes | Lost on the way | Cross-fades |
| A circle and a rounded rectangle | Fails an assertion | Switches half way |

Everything else is the same: colors, borders, corners, the size, the padding and
so on. The more opaque one of two colors counts more, as in CSS. Shadows also fade
when they appear or disappear, and a blend mode that stays the same is kept on the
way.

## Good to know

- **Shapes:** `BoxDecoration.shape` switches half way. To morph from one shape
  into another, look at [morphable_shape](https://pub.dev/packages/morphable_shape).
- **Other decorations:** all of this is about `BoxDecoration`. A
  `ShapeDecoration` is animated like in an `AnimatedContainer`.
- **Images that are still loading** are invisible, so load them before you
  animate to them, with
  [precacheImage](https://api.flutter.dev/flutter/widgets/precacheImage.html).
- **Speed:** a box needs a layer of its own while it cross-fades, and two more if
  it has a border. A few boxes at a time are no problem, but avoid animating every
  cell of a large grid at once.
- **Design systems:** the package only needs `package:flutter/widgets.dart`, so
  it works with Material, Cupertino or neither.

The [example](https://github.com/KevinVan720/animated_box_decoration/tree/main/example)
shows both containers side by side, in slow motion if you like.
