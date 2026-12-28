import 'dart:math' as math;

import 'package:flutter/gestures.dart' show kTouchSlop;
import 'package:material_ui/material_ui.dart';

class SynPieIcon extends StatefulWidget {
  const SynPieIcon({super.key, this.size, this.selected = false});

  final double? size;
  final bool selected;

  @override
  State<SynPieIcon> createState() => _SynPieIconState();
}

class _SynPieIconState extends State<SynPieIcon> with TickerProviderStateMixin {
  late final AnimationController _play = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1300),
  );
  late final AnimationController _press = AnimationController(vsync: this);

  Curve _curve = Curves.easeOut;
  double _from = 1;
  double _to = 1;
  double _start = 1;
  double _factor = 1;
  Offset? _down;

  double get _scale => _from + (_to - _from) * _curve.transform(_press.value);

  void _setPressed(bool pressed) {
    final target = pressed ? 0.92 : 1.0;
    if (target == _to) return;
    final current = _scale;
    if (_press.isAnimating && target == _start) {
      _factor = (_curve.transform(_press.value) * _factor + 1 - _factor)
          .abs()
          .clamp(0.0, 1.0);
      _start = _to;
    } else {
      _factor = 1;
      _start = current;
    }
    _from = current;
    _to = target;
    _curve = pressed ? Curves.easeOut : const Cubic(0.34, 1.8, 0.64, 1);
    _press.duration = Duration(
      microseconds: ((pressed ? 140000 : 500000) * _factor).round(),
    );
    _press.forward(from: 0);
  }

  @override
  void didUpdateWidget(SynPieIcon oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.selected && !oldWidget.selected) {
      _play.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _play.dispose();
    _press.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = widget.size ?? IconTheme.of(context).size ?? 24;
    final color = Theme.of(context).brightness == Brightness.dark
        ? Colors.white
        : const Color(0xFF374857);

    return Listener(
      behavior: HitTestBehavior.opaque,
      onPointerDown: (event) {
        _down = event.position;
        _setPressed(true);
      },
      onPointerMove: (event) {
        final down = _down;
        if (down != null && (event.position - down).distance > kTouchSlop) {
          _down = null;
          _setPressed(false);
        }
      },
      onPointerUp: (event) {
        if (_down != null) _play.forward(from: 0);
        _down = null;
        _setPressed(false);
      },
      onPointerCancel: (event) {
        _down = null;
        _setPressed(false);
      },
      child: SizedBox.square(
        dimension: size,
        child: AnimatedBuilder(
          animation: Listenable.merge([_play, _press]),
          builder: (context, child) => CustomPaint(
            painter: _SynPiePainter(_play.value, _scale, color),
          ),
        ),
      ),
    );
  }
}

class _SynPieFrame {
  const _SynPieFrame(
    this.at,
    this.shift,
    this.turn,
    this.scale, [
    this.curve = const Cubic(0.45, 0, 0.55, 1),
  ]);

  final double at;
  final double shift;
  final double turn;
  final double scale;
  final Curve curve;
}

const Cubic _synPieOut = Cubic(0.22, 1, 0.36, 1);
const Cubic _synPiePull = Cubic(0.7, 0, 0.84, 0);

const List<_SynPieFrame> _synPieSliceFrames = [
  _SynPieFrame(0, 0, 0, 1, _synPieOut),
  _SynPieFrame(0.32, -30, 14, 1.04, _synPiePull),
  _SynPieFrame(0.5, 34, 0, 1, _synPieOut),
  _SynPieFrame(0.68, -12, -3, 1),
  _SynPieFrame(0.84, 4, 1, 1),
  _SynPieFrame(1, 0, 0, 1),
];

const List<_SynPieFrame> _synPieBodyFrames = [
  _SynPieFrame(0, 0, 0, 1),
  _SynPieFrame(0.32, 5, 0, 0.99),
  _SynPieFrame(0.5, 0, 0, 1, _synPieOut),
  _SynPieFrame(0.62, 16, 0, 0.965),
  _SynPieFrame(0.78, -6, 0, 1.012),
  _SynPieFrame(0.9, 2, 0, 0.998),
  _SynPieFrame(1, 0, 0, 1),
];

class _SynPiePainter extends CustomPainter {
  const _SynPiePainter(this.time, this.press, this.color);

  final double time;
  final double press;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 41.5
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..color = color;

    final body = Path()
      ..moveTo(298, 182)
      ..lineTo(298, 282)
      ..arcToPoint(const Offset(360, 344),
          radius: const Radius.circular(62), clockwise: false)
      ..lineTo(459.5, 344)
      ..arcToPoint(const Offset(499.5, 395),
          radius: const Radius.circular(41.5))
      ..arcToPoint(const Offset(247, 143),
          radius: const Radius.circular(207.5), largeArc: true)
      ..arcToPoint(const Offset(298, 182),
          radius: const Radius.circular(41.5))
      ..close();

    final slice = Path()
      ..moveTo(405.6, 100.3)
      ..arcToPoint(const Offset(542.3, 237),
          radius: const Radius.circular(162))
      ..arcToPoint(const Offset(522, 260.5),
          radius: const Radius.circular(20.5))
      ..lineTo(423, 260.5)
      ..arcToPoint(const Offset(381.5, 219),
          radius: const Radius.circular(41.5))
      ..lineTo(381.5, 121)
      ..arcToPoint(const Offset(405.6, 100.3),
          radius: const Radius.circular(21))
      ..close();

    canvas
      ..translate(size.width / 2, size.height / 2)
      ..scale(size.shortestSide / 493.2 * press)
      ..translate(-316.7, -325.8);

    _draw(canvas, body, const Offset(295.73, 346.72), _synPieBodyFrames, paint);
    _draw(canvas, slice, const Offset(462.01, 180.29), _synPieSliceFrames, paint);
  }

  void _draw(Canvas canvas, Path path, Offset origin,
      List<_SynPieFrame> frames, Paint paint) {
    var i = 0;
    while (i < frames.length - 2 && time >= frames[i + 1].at) {
      i++;
    }
    final a = frames[i];
    final b = frames[i + 1];
    final t =
        a.curve.transform(((time - a.at) / (b.at - a.at)).clamp(0.0, 1.0));
    final shift = a.shift + (b.shift - a.shift) * t;
    final turn = a.turn + (b.turn - a.turn) * t;
    final scale = a.scale + (b.scale - a.scale) * t;

    canvas
      ..save()
      ..translate(origin.dx - shift, origin.dy + shift)
      ..rotate(turn * math.pi / 180)
      ..scale(scale)
      ..translate(-origin.dx, -origin.dy)
      ..drawPath(path, paint)
      ..restore();
  }

  @override
  bool shouldRepaint(_SynPiePainter oldDelegate) =>
      oldDelegate.time != time ||
      oldDelegate.press != press ||
      oldDelegate.color != color;
}
