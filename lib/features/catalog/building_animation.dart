import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/constants/app_theme.dart';

/// The seller's own photos dropping onto a page, which then turns. Shown only
/// while a catalog is really being made.
class BuildingAnimation extends StatefulWidget {
  const BuildingAnimation({super.key, required this.photos});
  final List<String> photos;

  @override
  State<BuildingAnimation> createState() => _BuildingAnimationState();
}

class _BuildingAnimationState extends State<BuildingAnimation> with SingleTickerProviderStateMixin {
  late final _time = AnimationController(vsync: this, duration: const Duration(milliseconds: 2400));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _time.value = .7; // a finished page
    } else if (!_time.isAnimating) {
      _time.repeat();
    }
  }

  @override
  void dispose() {
    _time.dispose();
    super.dispose();
  }

  static const _page = Size(168, 236), _gap = 10.0;

  @override
  Widget build(BuildContext context) {
    final tile = Size((_page.width - 3 * _gap) / 2, (_page.height - 3 * _gap) / 2 - 14);
    final tiles = [
      for (var i = 0; i < 4; i++)
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          SizedBox.fromSize(size: tile, child: _photo(i)),
          Container(margin: const EdgeInsets.only(top: 5), width: tile.width * .6, height: 4, color: AppTheme.line),
        ]),
    ];
    return SizedBox(
      width: _page.width + 120,
      height: _page.height + 40,
      child: AnimatedBuilder(
        animation: _time,
        builder: (_, __) {
          final t = _time.value;
          final turn = const Interval(.84, 1, curve: Curves.easeIn).transform(t);
          return Stack(alignment: Alignment.center, children: [
            _sheet(const []), // the next page, waiting underneath
            Opacity(
              opacity: 1 - turn,
              child: Transform.translate(
                offset: Offset(-90 * turn, 0),
                child: Transform.rotate(
                  angle: -.12 * turn,
                  child: _sheet([
                    for (var i = 0; i < 4; i++) _dropping(i, t, tile, tiles[i]),
                  ]),
                ),
              ),
            ),
          ]);
        },
      ),
    );
  }

  Widget _sheet(List<Widget> children) => Container(
        width: _page.width,
        height: _page.height,
        decoration: BoxDecoration(color: Colors.white, border: Border.all(color: AppTheme.line)),
        child: Stack(clipBehavior: Clip.none, children: children),
      );

  Widget _dropping(int i, double t, Size tile, Widget child) {
    final p = Interval(i * .14, i * .14 + .2, curve: Curves.easeOutCubic).transform(t);
    return Positioned(
      left: _gap + (i % 2) * (tile.width + _gap) - 1,
      top: _gap + (i ~/ 2) * (tile.height + 14 + _gap) - 46 * (1 - p),
      child: Opacity(
        opacity: math.min(1, p * 2),
        child: Transform.rotate(angle: (i.isEven ? -.16 : .16) * (1 - p), child: child),
      ),
    );
  }

  Widget _photo(int i) {
    final blank = ColoredBox(color: AppTheme.green.withValues(alpha: .12 + .08 * i));
    if (widget.photos.isEmpty) return blank;
    return Image.file(File(widget.photos[i % widget.photos.length]),
        fit: BoxFit.cover, cacheWidth: 240, errorBuilder: (_, __, ___) => blank);
  }
}
