import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:flutter/scheduler.dart';

class SynBulbIcon extends StatefulWidget {
  const SynBulbIcon({super.key, this.size = 420});

  final double size;

  @override
  State<SynBulbIcon> createState() => _SynBulbIconState();
}

class _SynBulbIconState extends State<SynBulbIcon>
    with SingleTickerProviderStateMixin {
  final _sim = _SynBulbSim();
  final _frame = ValueNotifier<int>(0);
  late final Ticker _ticker;
  Duration _last = Duration.zero;
  double _pending = 0;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_onTick);
  }

  @override
  void dispose() {
    _ticker.dispose();
    _frame.dispose();
    super.dispose();
  }

  void _onTick(Duration elapsed) {
    final ms = (elapsed - _last).inMicroseconds / 1000;
    _last = elapsed;
    _pending += ms.clamp(0.0, 80.0);
    while (_pending >= 16.6) {
      _sim.step();
      _pending -= 16.6;
    }
    _frame.value++;
    if (_sim.isResting) _ticker.stop();
  }

  void _play() {
    _sim.play();
    if (!_ticker.isActive) {
      _last = Duration.zero;
      _pending = 0;
      _ticker.start();
    }
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    _sim.damp = MediaQuery.of(context).disableAnimations ? .6 : .78;
    return Center(
      widthFactor: 1,
      heightFactor: 1,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: widget.size,
          maxHeight: widget.size,
        ),
        child: AspectRatio(
          aspectRatio: 1,
          child: Semantics(
            button: true,
            label: 'Plug in',
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: _play,
              child: RepaintBoundary(
                child: CustomPaint(
                  painter: _SynBulbPainter(
                    sim: _sim,
                    line: dark ? Colors.white : Colors.black,
                    plate: Color(dark ? 0xFF151515 : 0xFFF4F4F6),
                    repaint: _frame,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SynPart {
  _SynPart(this.px, this.py);

  final double px;
  final double py;
  double y = 0;
  double w = 0;
  double sx = 1;
  double sy = 1;
  double vy = 0;
  double vw = 0;
  double ty = 0;

  void move(double damp) {
    vy = (vy + (ty - y) * .06) * damp;
    y += vy;
    vw = (vw - w * .12) * .87;
    w += vw;
    final b = math.min(vy.abs() * .008, .14);
    sx = math.max(0.0, 1 + w - b * .6);
    sy = math.max(0.0, 1 - w + b);
  }

  Offset attach(double ax, double ay) =>
      Offset((ax - px) * (sx - 1), y + (ay - py) * (sy - 1));
}

class _SynCordPoint {
  _SynCordPoint(this.u, this.home) : pos = home;

  final double u;
  final Offset home;
  Offset pos;
  Offset vel = Offset.zero;
}

class _SynBulbSim {
  final bulb = _SynPart(260, 330);
  final plug = _SynPart(514, 420);
  final person = _SynPart(514, 250);
  final List<(double, VoidCallback)> _queue = [];
  late final List<_SynCordPoint> cord = _buildCord();
  double damp = .78;
  double _time = 0;
  double? trace;

  List<_SynPart> get _parts => [bulb, plug, person];

  List<_SynCordPoint> _buildCord() {
    final metric = _SynBulbPainter.cordPath.computeMetrics().first;
    return List.generate(121, (n) {
      final u = n / 120;
      final tangent = metric.getTangentForOffset(metric.length * u)!;
      return _SynCordPoint(u, tangent.position);
    });
  }

  void _after(double seconds, VoidCallback job) =>
      _queue.add((_time + seconds, job));

  void play() {
    _queue.clear();
    trace = null;
    bulb.ty = 0;
    plug.ty = 0;
    person.ty = -24;
    _after(.35, () => person.ty = 42);
    _after(.6, () {
      person.vw += .1;
      plug.vw += .08;
    });
    _after(.75, () {
      bulb.vw += .1;
      trace = 0;
    });
    _after(2.8, () => person.ty = 0);
  }

  void step() {
    _time += 1 / 60;
    final t = trace;
    if (t != null) trace = t + 1 / 60 < .8 ? t + 1 / 60 : null;

    final due = _queue.where((q) => q.$1 <= _time).toList();
    _queue.removeWhere((q) => q.$1 <= _time);
    for (final q in due) {
      q.$2();
    }

    for (final part in _parts) {
      part.move(damp);
    }

    final a = bulb.attach(260, 440);
    final b = plug.attach(513, 495);
    for (final c in cord) {
      final w = c.u * c.u * (3 - 2 * c.u);
      final k = .06 + .45 * math.pow(c.u * 2 - 1, 4);
      c.vel = (c.vel + (c.home + a * (1 - w) + b * w - c.pos) * k) * .84;
      c.pos += c.vel;
    }
    cord.first.pos = cord.first.home + a;
    cord.last.pos = cord.last.home + b;
  }

  bool get isResting =>
      _queue.isEmpty &&
      trace == null &&
      _parts.every((p) =>
          (p.ty - p.y).abs() + p.vy.abs() + p.w.abs() + p.vw.abs() < .001) &&
      cord.every((c) => (c.pos - c.home).distance + c.vel.distance < .01);
}

class _SynBulbPainter extends CustomPainter {
  _SynBulbPainter({
    required this.sim,
    required this.line,
    required this.plate,
    required super.repaint,
  });

  final _SynBulbSim sim;
  final Color line;
  final Color plate;

  static final cordPath = Path()
    ..moveTo(260, 440)
    ..lineTo(260, 535.5)
    ..arcToPoint(const Offset(329, 535.5),
        radius: const Radius.circular(34.5), clockwise: false)
    ..lineTo(329, 429)
    ..arcToPoint(const Offset(389, 429), radius: const Radius.circular(30))
    ..lineTo(389, 508)
    ..arcToPoint(const Offset(513, 508),
        radius: const Radius.circular(62), clockwise: false)
    ..lineTo(513, 495);

  static final _glass = Path()
    ..moveTo(232, 398)
    ..cubicTo(223, 371, 204, 346, 189.5, 329)
    ..arcToPoint(const Offset(330.5, 329),
        radius: const Radius.circular(92), largeArc: true)
    ..cubicTo(316, 346, 297, 371, 288, 398)
    ..close();

  static final _shine = Path()
    ..moveTo(191, 270)
    ..arcToPoint(const Offset(265, 201),
        radius: const Radius.elliptical(74, 69));

  static final _tick = Path()
    ..moveTo(206, 300)
    ..lineTo(222, 284)
    ..lineTo(254, 313)
    ..quadraticBezierTo(260, 319, 266, 313)
    ..lineTo(298, 284)
    ..lineTo(314, 300)
    ..lineTo(267, 345)
    ..quadraticBezierTo(260, 351, 253, 345)
    ..close();

  static final _base = Path()
    ..moveTo(237, 423)
    ..lineTo(243, 440)
    ..quadraticBezierTo(245, 445, 250, 445)
    ..lineTo(270, 445)
    ..quadraticBezierTo(275, 445, 277, 440)
    ..lineTo(283, 423);

  static final _collar = Path()
    ..addRRect(RRect.fromLTRBR(224, 399, 296, 421, const Radius.circular(11)));

  static final _box = Path()
    ..moveTo(502, 453)
    ..lineTo(526, 453)
    ..quadraticBezierTo(534, 453, 534, 461)
    ..lineTo(534, 487)
    ..quadraticBezierTo(534, 495, 526, 495)
    ..lineTo(502, 495)
    ..quadraticBezierTo(494, 495, 494, 487)
    ..lineTo(494, 461)
    ..quadraticBezierTo(494, 453, 502, 453)
    ..close();

  static final _loop = Path()
    ..moveTo(464, 382)
    ..lineTo(464, 408)
    ..arcToPoint(const Offset(504, 448),
        radius: const Radius.circular(40), clockwise: false)
    ..lineTo(524, 448)
    ..arcToPoint(const Offset(564, 408),
        radius: const Radius.circular(40), clockwise: false)
    ..lineTo(564, 382);

  static final _prongs = Path()
    ..moveTo(490, 321)
    ..lineTo(490, 356)
    ..moveTo(538, 321)
    ..lineTo(538, 356);

  static final _bar = Path()
    ..addRRect(RRect.fromLTRBR(459, 356, 569, 382, const Radius.circular(13)));

  static final _head = Path()
    ..addOval(Rect.fromCircle(center: const Offset(514, 205), radius: 27.5));

  static final _body = Path()
    ..moveTo(455, 291)
    ..lineTo(455, 275)
    ..cubicTo(455, 251, 473, 233, 497, 233)
    ..lineTo(531, 233)
    ..cubicTo(555, 233, 573, 251, 573, 275)
    ..lineTo(573, 291)
    ..quadraticBezierTo(573, 297, 567, 297)
    ..lineTo(461, 297)
    ..quadraticBezierTo(455, 297, 455, 291)
    ..close();

  static final _arms = Path()
    ..moveTo(482, 277)
    ..lineTo(482, 295)
    ..moveTo(546, 277)
    ..lineTo(546, 295);

  Paint _pen(Color color, double width, [StrokeCap cap = StrokeCap.round]) =>
      Paint()
        ..style = PaintingStyle.stroke
        ..color = color
        ..strokeWidth = width
        ..strokeCap = cap
        ..strokeJoin = StrokeJoin.round;

  @override
  void paint(Canvas canvas, Size size) {
        final radius = 36.0 * math.min(1.0, size.shortestSide / 336);
    final frame = RRect.fromRectAndRadius(
      Offset.zero & size,
      Radius.circular(radius),
    );
    canvas.clipRRect(frame);
    canvas.drawRRect(frame, Paint()..color = plate);
    canvas.scale(size.width / 556, size.height / 556);
    canvas.translate(-93, -103);

    final cord = Path()..addPolygon([for (final c in sim.cord) c.pos], false);
    canvas.drawPath(cord, _pen(line, 38, StrokeCap.butt));
    canvas.drawPath(cord, _pen(plate, 18, StrokeCap.butt));

    final fill = Paint()..color = plate;
    final stroke = _pen(line, 10);

    void shape(Path path) {
      canvas.drawPath(path, fill);
      canvas.drawPath(path, stroke);
    }

    void group(_SynPart part, VoidCallback draw) {
      canvas.save();
      canvas.translate(part.px, part.py + part.y);
      canvas.scale(part.sx, part.sy);
      canvas.translate(-part.px, -part.py);
      draw();
      canvas.restore();
    }

    group(sim.bulb, () {
      shape(_glass);
      shape(_shine);
      final t = sim.trace;
      if (t == null) {
        shape(_tick);
      } else {
        _drawTrace(canvas, t);
      }
      shape(_base);
      shape(_collar);
    });
    group(sim.plug, () => [_box, _loop, _prongs, _bar].forEach(shape));
    group(sim.person, () => [_head, _body, _arms].forEach(shape));
  }

  void _drawTrace(Canvas canvas, double t) {
    final p = const Cubic(.65, 0, .35, 1).transform(t / .8);
    final alpha = (math.min(1.0, p / .05) * 255).round();
    final shown = 1 - 1.02 * (1 - p);
    canvas.drawPath(_tick, Paint()..color = plate.withAlpha(alpha));
    if (shown <= 0) return;
    final metric = _tick.computeMetrics().first;
    canvas.drawPath(
      metric.extractPath(0, metric.length * shown),
      _pen(line.withAlpha(alpha), 10),
    );
  }

  @override
  bool shouldRepaint(_SynBulbPainter old) =>
      old.line != line || old.plate != plate;
}
