import 'package:flutter/material.dart';

/// Route into a movie's details screen. The poster Hero does the moving, so
/// the page itself only fades: the default Material transition slides and
/// scales the whole screen under the flying poster, which reads as a flash.
Route<T> detailsRoute<T>(WidgetBuilder builder) {
  return PageRouteBuilder<T>(
    transitionDuration: const Duration(milliseconds: 550),
    reverseTransitionDuration: const Duration(milliseconds: 450),
    pageBuilder: (context, animation, secondaryAnimation) => builder(context),
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      return FadeTransition(
        opacity: CurvedAnimation(
          parent: animation,
          curve: const Interval(0.0, 0.5, curve: Curves.easeInOut),
          reverseCurve: const Interval(0.5, 1.0, curve: Curves.easeInOut),
        ),
        child: child,
      );
    },
  );
}

/// Rect tween for the poster Hero. Flutter feeds Heroes a fastOutSlowIn
/// curve, which covers ~90% of the distance in the first half of the route
/// and leaves a tail too slow to see. This undoes that curve and applies an
/// even ease-in-out, so the flight fills the whole route duration.
RectTween evenPosterRectTween(Rect? begin, Rect? end) =>
    _EvenRectTween(begin: begin, end: end);

class _EvenRectTween extends RectTween {
  _EvenRectTween({super.begin, super.end});

  static const _flutterCurve = Curves.fastOutSlowIn;

  @override
  Rect? lerp(double t) {
    // fastOutSlowIn is monotonic, so bisect for the linear time it came from.
    var lo = 0.0;
    var hi = 1.0;
    for (var i = 0; i < 20; i++) {
      final mid = (lo + hi) / 2;
      if (_flutterCurve.transform(mid) < t) {
        lo = mid;
      } else {
        hi = mid;
      }
    }
    return super.lerp(Curves.easeInOutCubic.transform((lo + hi) / 2));
  }
}
