import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';

class SynIconsScreen extends StatelessWidget {
  const SynIconsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      backgroundColor: Color(0xFFF0F4F9),
      body: Center(child: SynIconsButton()),
    );
  }
}

class SynIconsButton extends StatefulWidget {
  const SynIconsButton({super.key});

  @override
  State<SynIconsButton> createState() => _SynIconsButtonState();
}

class _SynIconsButtonState extends State<SynIconsButton>
    with SingleTickerProviderStateMixin {
  static const _cues = [
    [0.0, .75],
    [0.0, .75, 1.0],
    [0.0, .75],
    [0.0, .75],
  ];

  final _key = GlobalKey();
  final _clock = Stopwatch()..start();
  late final Ticker _ticker;

  final _scale = _Spring(1, 3, .45);
  final _lift = _Spring(1, 2.5, .7);
  final _glow = _Spring(0, 2, .9);
  final _tiltX = _Spring(0, 2.2, .6);
  final _tiltY = _Spring(0, 2.2, .6);
  final _moveX = _Spring(0, 2.6, .45);
  final _moveY = _Spring(0, 2.6, .45);
  final _sink = _Spring(1, 2.4, .5);

  final _icons = [
    _Icon('M80-520 280-880 480-520ZM216-600h128l-64-115Z'),
    _Icon('M680-520q-57-48-95.5-81T523-659q-23-25-33-47t-10-47q0-45 31.5-76t78.5-31q27 0 50.5 12.5T680-813q16-22 39.5-34.5T770-860q47 0 78.5 31t31.5 76q0 25-10 47t-33 47q-23 25-61.5 58T680-520Zm0-105q72-60 96-85t24-41q0-13-7.5-21t-20.5-8q-10 0-19.5 5.5T729-755l-49 47-49-47q-14-14-23.5-19.5T588-780q-13 0-20.5 8t-7.5 21q0 16 24 41t96 85Z'),
    _Icon('M520-120v-320h320v320ZM600-200h160v-160H600Z'),
    _Icon('M280-120q-66 0-113-47t-47-113q0-67 47-113.5T280-440q66 0 113 47t47 113q0 66-47 113t-113 47Zm0-80q33 0 56.5-23.5T360-280q0-33-23.5-56.5T280-360q-33 0-56.5 23.5T200-280q0 33 23.5 56.5T280-200Z'),
  ];

  late final List<_Spring> _springs = [
    _scale, _lift, _glow, _tiltX, _tiltY, _moveX, _moveY, _sink,
    for (final icon in _icons) ...icon.springs,
  ];

  final _waves = <({Offset at, double start})>[];
  Offset _spot = const Offset(79, 79);
  Offset? _down;
  double _since = 1e9, _started = -1e9, _last = 0, _time = 0;
  bool _calm = false, _focus = false, _booted = false;

  double get _now => _clock.elapsedMicroseconds / 1e6;

  Matrix4 get _matrix =>
      Matrix4.translationValues(79 + _moveX.x, 79 + _moveY.x, 0)
        ..multiply(Matrix4.identity()..setEntry(3, 2, -1 / 600))
        ..multiply(Matrix4.rotationX(_tiltX.x * math.pi / 180))
        ..multiply(Matrix4.rotationY(_tiltY.x * math.pi / 180))
        ..multiply(Matrix4.diagonal3Values(_scale.x, _scale.x, 1))
        ..multiply(Matrix4.translationValues(-79, -79, 0));

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_frame);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _calm = MediaQuery.of(context).disableAnimations;
    if (_booted) return;
    _booted = true;
    if (!_calm) {
      _play();
      _started -= .18;
      _since = .18;
    }
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  void _wake() {
    if (_ticker.isActive) return;
    _last = _now;
    _ticker.start();
  }

  void _frame(Duration _) {
    _time = _now;
    final dt = (_time - _last).clamp(0.0, .05);
    _last = _time;
    _since = _time - _started;

    for (var k = 0; k < _icons.length; k++) {
      final icon = _icons[k];
      final age = _since - .18 - k * .11;
      while (icon.next < _cues[k].length && age >= _cues[k][icon.next]) {
        if (icon.next++ == 0) {
          icon.size.x = .82;
        } else {
          switch (k) {
            case 0:
              icon.turn.v += 420;
            case 1:
              icon.size.v += 3.4;
            case 2:
              icon.turn.to += 90;
            case 3:
              icon.squash.v += 4;
          }
        }
      }
    }

    for (final spring in _springs) {
      spring.step(dt);
    }
    _waves.removeWhere((w) => _time - w.start >= .8);

    if (_since >= 2.4 && _waves.isEmpty && _springs.every((s) => s.resting)) {
      _ticker.stop();
    }
    setState(() {});
  }

  void _play() {
    _started = _now;
    for (final icon in _icons) {
      icon.next = 0;
    }
    _wake();
  }

  void _aim(Offset global) {
    final box = _key.currentContext!.findRenderObject()! as RenderBox;
    final p = box.globalToLocal(global);
    final r = MatrixUtils.transformRect(_matrix, _IconsPainter.rect);
    final px = ((p.dx - r.left) / r.width * 2 - 1).clamp(-1.0, 1.0);
    final py = ((p.dy - r.top) / r.height * 2 - 1).clamp(-1.0, 1.0);
    _tiltX.to = -py * 9;
    _tiltY.to = px * 9;
    for (final icon in _icons) {
      icon.dx.to = px * 26;
      icon.dy.to = py * 26;
    }
    _spot = Offset((px + 1) * 79, (py + 1) * 79);
    _glow.to = 1;
    if (_down == null) _lift.to = 1.25;
    _wake();
  }

  void _rest() {
    _tiltX.to = _tiltY.to = _glow.to = 0;
    _lift.to = 1;
    for (final icon in _icons) {
      icon.dx.to = icon.dy.to = 0;
    }
    _wake();
  }

  void _pointerDown(PointerDownEvent e) {
    if (_calm) return;
    _down = e.position;
    _scale.to = .93;
    _sink.to = .95;
    _lift.to = .45;
    _waves.add((at: e.localPosition, start: _now));
    _aim(e.position);
  }

  void _pointerMove(PointerEvent e) {
    if (_calm) return;
    final down = _down;
    if (down != null) {
      _moveX.to = 14 * _tanh((e.position.dx - down.dx) / 90);
      _moveY.to = 14 * _tanh((e.position.dy - down.dy) / 90);
    }
    _aim(e.position);
  }

  void _pointerEnd(PointerEvent e) {
    final down = _down;
    if (down == null) return;
    final mouse = e.kind == PointerDeviceKind.mouse;
    _down = null;
    _scale.to = _lift.to = _sink.to = 1;
    _moveX.to = _moveY.to = 0;
    _wake();
    if (!mouse || !_IconsPainter.rect.contains(e.localPosition)) _rest();
    if (e is PointerUpEvent &&
        (mouse || (e.position - down).distance <= kTouchSlop)) {
      _tap();
    }
  }

  void _tap({bool keyboard = false}) {
    if (_calm) return;
    if (keyboard) _scale.v -= 1.4;
    HapticFeedback.lightImpact();
    _play();
  }

  @override
  Widget build(BuildContext context) {
    final activate = CallbackAction<Intent>(
      onInvoke: (_) {
        _tap(keyboard: true);
        return null;
      },
    );
    return FocusableActionDetector(
      mouseCursor: SystemMouseCursors.click,
      onShowFocusHighlight: (value) => setState(() => _focus = value),
      actions: {ActivateIntent: activate, ButtonActivateIntent: activate},
      child: Semantics(
        button: true,
        label: 'Icons',
        onTap: () => _tap(keyboard: true),
        child: SizedBox(
          key: _key,
          width: 158,
          height: 158,
          child: Transform(
            transform: _matrix,
            child: MouseRegion(
              onExit: (_) {
                if (_down == null) _rest();
              },
              child: RawGestureDetector(
                gestures: {
                  EagerGestureRecognizer:
                      GestureRecognizerFactoryWithHandlers<
                          EagerGestureRecognizer>(
                    EagerGestureRecognizer.new,
                    (_) {},
                  ),
                },
                child: Listener(
                  onPointerDown: _pointerDown,
                  onPointerMove: _pointerMove,
                  onPointerHover: _pointerMove,
                  onPointerUp: _pointerEnd,
                  onPointerCancel: _pointerEnd,
                  child: CustomPaint(painter: _IconsPainter(this)),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _IconsPainter extends CustomPainter {
  _IconsPainter(this.s);

  final _SynIconsButtonState s;
  static const rect = Rect.fromLTWH(0, 0, 158, 158);
  static final box = RRect.fromRectAndRadius(rect, const Radius.circular(44));

  @override
  bool hitTest(Offset position) => box.contains(position);

  @override
  void paint(Canvas canvas, Size size) {
    final lift = math.max(0.0, s._lift.x);
    void shadow(double y, double blur, double alpha) {
      canvas.drawRRect(
        box.shift(Offset(0, y)),
        Paint()
          ..color = Color.fromRGBO(31, 31, 31, alpha)
          ..maskFilter =
              MaskFilter.blur(BlurStyle.normal, math.max(.01, blur / 2)),
      );
    }

    shadow(16 * lift, 38 * lift, .075);
    shadow(6 * lift, 12 * lift, .045);
    shadow(1, 2, .04);
    canvas.drawRRect(box, Paint()..color = Colors.white);

    canvas.save();
    canvas.clipRRect(box);
    canvas.drawPath(
      Path()
        ..fillType = PathFillType.evenOdd
        ..addRect(rect.inflate(30))
        ..addRRect(box.shift(const Offset(0, -2))),
      Paint()
        ..color = const Color.fromRGBO(68, 71, 70, .05)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3),
    );

    final glow = s._glow.x.clamp(0.0, 1.0);
    canvas.drawRect(
      rect,
      Paint()
        ..shader = ui.Gradient.radial(
          s._spot,
          110,
          [
            Color.fromRGBO(120, 140, 180, .13 * glow),
            const Color.fromRGBO(120, 140, 180, 0),
          ],
          [0, .7],
        ),
    );

    for (final wave in s._waves) {
      final t = ((s._time - wave.start) / .8).clamp(0.0, 1.0);
      final p = const Cubic(.2, .7, .2, 1).transform(t);
      final r = 170 * (.1 + .9 * p);
      canvas.drawCircle(
        wave.at,
        r,
        Paint()
          ..shader = ui.Gradient.radial(
            wave.at,
            r,
            [
              Color.fromRGBO(68, 71, 70, .09 * (1 - p)),
              const Color.fromRGBO(68, 71, 70, 0),
            ],
            [.55, 1],
          ),
      );
    }

    canvas.translate(79, 79);
    canvas.scale(s._sink.x);
    canvas.translate(-42, -42);
    canvas.scale(84 / 960);
    canvas.translate(0, 960);

    final since = s._since;
    final leaving = since < .18;
    for (var k = 0; k < s._icons.length; k++) {
      final icon = s._icons[k];
      final age = since - .18 - k * .11;
      final draw = leaving ? 1.0 : _ease(age / .8);
      final fill = leaving ? 1.0 : _ease((age - .5) / .55);
      final width = leaving ? 0.0 : 18 * (1 - _ease((age - .85) / .5));
      final alpha = leaving ? 1 - _ease(since / .18) : 1.0;
      final grow = icon.size.x;
      final jelly = icon.squash.x;

      canvas.save();
      canvas.translate(icon.center.dx + icon.dx.x, icon.center.dy + icon.dy.x);
      canvas.rotate(icon.turn.x * math.pi / 180);
      canvas.scale(grow * (1 + jelly), grow * (1 - jelly));
      canvas.translate(-icon.center.dx, -icon.center.dy);
      final faded = alpha < 1;
      if (faded) {
        canvas.saveLayer(null, Paint()..color = Color.fromRGBO(0, 0, 0, alpha));
      }
      canvas.drawPath(
          icon.path, Paint()..color = Color.fromRGBO(68, 71, 70, fill));
      if (width > 0 && draw > 0) {
        final pen = Paint()
          ..color = const Color(0xFF444746)
          ..style = PaintingStyle.stroke
          ..strokeWidth = width
          ..strokeJoin = StrokeJoin.round;
        for (final metric in icon.metrics) {
          final end = math.min(draw * icon.length, metric.length);
          canvas.drawPath(metric.extractPath(0, end), pen);
        }
      }
      if (faded) canvas.restore();
      canvas.restore();
    }
    canvas.restore();

    if (s._focus) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect.inflate(7), const Radius.circular(51)),
        Paint()
          ..color = const Color(0xFF7A9BE8)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
    }
  }

  @override
  bool shouldRepaint(_IconsPainter old) => true;
}

class _Icon {
  _Icon(String data) : path = _parse(data);

  final Path path;
  late final Offset center = path.getBounds().center;
  late final List<ui.PathMetric> metrics = path.computeMetrics().toList();
  late final double length =
      metrics.fold<double>(0, (sum, m) => sum + m.length);

  int next = 9;
  final dx = _Spring(0, 2, .6);
  final dy = _Spring(0, 2, .6);
  final size = _Spring(1, 3, .35);
  final turn = _Spring(0, 1.8, .45);
  final squash = _Spring(0, 3.2, .22);

  List<_Spring> get springs => [dx, dy, size, turn, squash];
}

class _Spring {
  _Spring(double value, double hz, this.z)
      : x = value,
        to = value,
        w = hz * 2 * math.pi;

  double x, to, v = 0;
  final double w, z;

  void step(double dt) {
    final d = w * math.sqrt(1 - z * z);
    final a = x - to;
    final b = (v + z * w * a) / d;
    final e = math.exp(-z * w * dt);
    final c = math.cos(d * dt);
    final s = math.sin(d * dt);
    x = to + e * (a * c + b * s);
    v = e * (v * c - (a * d + z * w * b) * s);
  }

  bool get resting => (x - to).abs() < .001 && v.abs() < .01;
}

double _ease(double t) {
  t = t.clamp(0.0, 1.0);
  return t * t * t * (t * (t * 6 - 15) + 10);
}

double _tanh(double x) => 1 - 2 / (math.exp(2 * x) + 1);

Path _parse(String data) {
  final tokens = RegExp(r'[A-Za-z]|-?\d*\.?\d+')
      .allMatches(data)
      .map((m) => m[0]!)
      .toList();
  final path = Path();
  var i = 0;
  var command = '';
  var pen = Offset.zero;
  var start = Offset.zero;
  Offset? control;
  double read() => double.parse(tokens[i++]);

  while (i < tokens.length) {
    if (double.tryParse(tokens[i]) == null) command = tokens[i++];
    final base = command == command.toLowerCase() ? pen : Offset.zero;
    Offset point() => base + Offset(read(), read());
    Offset? next;
    switch (command.toUpperCase()) {
      case 'M':
        pen = start = point();
        path.moveTo(pen.dx, pen.dy);
        command = command == 'm' ? 'l' : 'L';
      case 'L':
        pen = point();
        path.lineTo(pen.dx, pen.dy);
      case 'H':
        pen = Offset(base.dx + read(), pen.dy);
        path.lineTo(pen.dx, pen.dy);
      case 'V':
        pen = Offset(pen.dx, base.dy + read());
        path.lineTo(pen.dx, pen.dy);
      case 'Q' || 'T':
        next = command.toUpperCase() == 'Q'
            ? point()
            : control == null
                ? pen
                : pen * 2 - control;
        pen = point();
        path.quadraticBezierTo(next.dx, next.dy, pen.dx, pen.dy);
      case 'Z':
        path.close();
        pen = start;
    }
    control = next;
  }
  return path;
}
