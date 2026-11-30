import 'dart:math' as math;
import 'package:flutter/material.dart';

/// 🤖 «بنّو» — أيقونة نموذج بنيان المتحركة (مرسومة بالكود، من غير صور)
/// بيعوم بهدوء، بيرمش، بيبص يمين وشمال، بيميل راسه ويضحك، والأنتينا الدهبي بينوّر،
/// وكل شوية دايرة خفيفة بتطلع حواليه عشان تلفت النظر.
class AiBot extends StatefulWidget {
  final double size;
  const AiBot({super.key, this.size = 44});
  @override
  State<AiBot> createState() => _AiBotState();
}

class _AiBotState extends State<AiBot> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(seconds: 8))..repeat();
  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => RepaintBoundary(
        child: AnimatedBuilder(
          animation: _c,
          builder: (_, __) => CustomPaint(size: Size.square(widget.size), painter: _BotPainter(_c.value * 8)),
        ),
      );
}

double _ease(double x) {
  final v = x.clamp(0.0, 1.0).toDouble();
  return v * v * (3 - 2 * v);
}

/// نبضة من 0 لـ 1 ولـ 0 حوالين لحظة معينة
double _bump(double t, double at, double half) {
  final d = (t - at).abs();
  return d >= half ? 0.0 : 1.0 - d / half;
}

class _BotPainter extends CustomPainter {
  final double t; // ثانية جوه لفة الـ 8 ثواني
  _BotPainter(this.t);

  static const _navyTop = Color(0xFF2E6496), _navy = Color(0xFF14304A), _screen = Color(0xFF0A1726);
  static const _eye = Color(0xFF5EEAD4), _gold = Color(0xFFF5B83D), _teal = Color(0xFF2DD4BF);

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width;
    final c = Offset(s / 2, s / 2);

    // 🔵 دايرة بتطلع حواليه في أول اللفة
    final p = (t / 1.4).clamp(0.0, 1.0).toDouble();
    if (t < 1.4) {
      canvas.drawCircle(
          c,
          s * 0.40 * (1 + p * 0.22),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = s * 0.035
            ..color = _teal.withOpacity((1 - p) * 0.55));
    }

    // حركة الجسم: عوم + ميلة وقت الضحكة
    final bob = math.sin(t * math.pi) * s * 0.025;
    final happy = _ease((t - 5.0) / 0.25) - _ease((t - 5.9) / 0.25);
    final tilt = math.sin(((t - 5.0) / 0.9).clamp(0.0, 1.0).toDouble() * math.pi) * 0.14;

    canvas.save();
    canvas.translate(c.dx, c.dy + bob + s * 0.04);
    canvas.rotate(tilt);

    // 📡 الأنتينا
    final glow = 0.5 + 0.5 * math.sin(t * math.pi * 1.5);
    final stem = Paint()
      ..color = _navy
      ..strokeWidth = s * 0.035
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset(0, -s * 0.27), Offset(0, -s * 0.39), stem);
    canvas.drawCircle(Offset(0, -s * 0.41), s * (0.06 + 0.02 * glow), Paint()..color = _gold.withOpacity(0.35 * glow)..maskFilter = MaskFilter.blur(BlurStyle.normal, s * 0.04));
    canvas.drawCircle(Offset(0, -s * 0.41), s * 0.045, Paint()..color = _gold);

    // 👂 الودان
    final ear = Paint()..color = _teal;
    for (final dx in [-1.0, 1.0]) {
      canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(dx * s * 0.40, 0), width: s * 0.07, height: s * 0.20), Radius.circular(s * 0.035)), ear);
    }

    // 🟦 الراس
    final head = RRect.fromRectAndRadius(Rect.fromCenter(center: Offset.zero, width: s * 0.76, height: s * 0.56), Radius.circular(s * 0.22));
    canvas.drawShadow(Path()..addRRect(head), Colors.black, s * 0.06, false);
    canvas.drawRRect(
        head,
        Paint()
          ..shader = const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [_navyTop, _navy])
              .createShader(head.outerRect));
    // لمعة
    canvas.drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTWH(-s * 0.26, -s * 0.255, s * 0.30, s * 0.07), Radius.circular(s * 0.035)),
        Paint()..color = Colors.white.withOpacity(0.22));

    // 🖥 الشاشة
    final screen = RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(0, s * 0.025), width: s * 0.58, height: s * 0.36), Radius.circular(s * 0.15));
    canvas.drawRRect(screen, Paint()..color = _screen);

    // 👀 العينين: بيبص يمين (1–2.8) وشمال (3.4–4.8)
    final look = (_ease((t - 1.0) / 0.35) - _ease((t - 2.8) / 0.35)) - (_ease((t - 3.4) / 0.35) - _ease((t - 4.8) / 0.35));
    final blink = math.max(math.max(_bump(t, 0.6, 0.12), _bump(t, 6.5, 0.12)), _bump(t, 6.85, 0.12));
    final ex = look * s * 0.055, ey = s * 0.005;
    final eyeGlow = Paint()
      ..color = _eye.withOpacity(0.55)
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, s * 0.035);
    final eye = Paint()..color = _eye;
    for (final dx in [-1.0, 1.0]) {
      final ec = Offset(dx * s * 0.125 + ex, ey);
      if (happy > 0.5) {
        // ^ ^ عيون ضاحكة
        final r = Rect.fromCenter(center: ec.translate(0, s * 0.02), width: s * 0.10, height: s * 0.09);
        final arc = Paint()
          ..color = _eye
          ..style = PaintingStyle.stroke
          ..strokeWidth = s * 0.03
          ..strokeCap = StrokeCap.round;
        canvas.drawArc(r, math.pi * 1.1, math.pi * 0.8, false, arc);
      } else {
        final h = s * 0.13 * (1 - 0.88 * blink);
        final er = RRect.fromRectAndRadius(Rect.fromCenter(center: ec, width: s * 0.085, height: h), Radius.circular(s * 0.04));
        canvas.drawRRect(er.inflate(s * 0.01), eyeGlow);
        canvas.drawRRect(er, eye);
        // نقطة لمعة في العين
        if (blink < 0.5) canvas.drawCircle(ec.translate(s * 0.015, -h * 0.22), s * 0.013, Paint()..color = Colors.white.withOpacity(0.9));
      }
    }

    // 🙂 الابتسامة (بتكبر وهو بيضحك)
    final sm = Paint()
      ..color = _eye.withOpacity(0.85)
      ..style = PaintingStyle.stroke
      ..strokeWidth = s * 0.022
      ..strokeCap = StrokeCap.round;
    final sw = s * (0.09 + 0.05 * happy);
    canvas.drawArc(Rect.fromCenter(center: Offset(ex * 0.6, s * 0.10), width: sw, height: s * (0.05 + 0.04 * happy)), 0.15 * math.pi, 0.7 * math.pi, false, sm);

    // ✨ لمعة صغيرة وقت الضحكة
    if (happy > 0) {
      final sp = Paint()..color = _gold.withOpacity(happy);
      final o = Offset(s * 0.36, -s * 0.30);
      final r = s * 0.05 * happy;
      final path = Path()
        ..moveTo(o.dx, o.dy - r)
        ..quadraticBezierTo(o.dx, o.dy, o.dx + r, o.dy)
        ..quadraticBezierTo(o.dx, o.dy, o.dx, o.dy + r)
        ..quadraticBezierTo(o.dx, o.dy, o.dx - r, o.dy)
        ..quadraticBezierTo(o.dx, o.dy, o.dx, o.dy - r);
      canvas.drawPath(path, sp);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_BotPainter o) => o.t != t;
}
