import 'package:flutter/material.dart';

import '../../core/constants/app_theme.dart';

/// Picks up from Android's splash screen: the page on the icon grows until it
/// becomes the app. The app loads underneath meanwhile, so nothing waits on it.
class SplashOverlay extends StatefulWidget {
  const SplashOverlay({super.key, required this.child});
  final Widget child;

  @override
  State<SplashOverlay> createState() => _SplashOverlayState();
}

class _SplashOverlayState extends State<SplashOverlay> with SingleTickerProviderStateMixin {
  late final _time = AnimationController(vsync: this, duration: const Duration(milliseconds: 900))
    ..addStatusListener((s) {
      if (s.isCompleted) setState(() => done = true);
    });
  bool done = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (done || _time.isAnimating) return;
    if (MediaQuery.disableAnimationsOf(context)) {
      done = true;
    } else {
      _time.forward();
    }
  }

  @override
  void dispose() {
    _time.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Stack(fit: StackFit.expand, children: [
        widget.child,
        if (!done)
          AbsorbPointer(
            key: const Key('splash'),
            child: FadeTransition(
              opacity: CurvedAnimation(parent: ReverseAnimation(_time), curve: const Interval(0, .25)),
              child: CustomPaint(painter: _OpeningPage(_time)),
            ),
          ),
      ]);
}

class _OpeningPage extends CustomPainter {
  _OpeningPage(this.time) : super(repaint: time);
  final Animation<double> time;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = AppTheme.green);
    // Same size and place as drawable/ic_page.xml on Android's splash screen.
    final icon = Rect.fromCenter(center: size.center(Offset.zero), width: 96, height: 128);
    final grow = const Interval(.25, .8, curve: Curves.easeInOutCubic).transform(time.value);
    final page = Rect.lerp(icon, Offset.zero & size, grow)!;
    canvas.drawRect(page, Paint()..color = Colors.white);

    // The photo and two lines of text thin out as the page becomes the app.
    final ink = Paint()..color = AppTheme.green.withValues(alpha: (1 - grow * 1.6).clamp(0, 1));
    Rect part(double l, double t, double r, double b) => Rect.fromLTRB(page.left + page.width * l,
        page.top + page.height * t, page.left + page.width * r, page.top + page.height * b);
    canvas
      ..drawRect(part(5 / 36, 5 / 48, 31 / 36, 29 / 48), ink)
      ..drawRect(part(5 / 36, 33 / 48, 25 / 36, 36 / 48), ink)
      ..drawRect(part(5 / 36, 40 / 48, 17 / 36, 43 / 48), ink);
  }

  @override
  bool shouldRepaint(_OpeningPage old) => false;
}
