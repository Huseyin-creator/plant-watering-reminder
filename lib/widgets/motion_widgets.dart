import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme.dart';

/// Basınca 0.96'ya küçülen sarmalayıcı (dokunma geri bildirimi).
class Pressable extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final double scale;

  const Pressable({
    super.key,
    required this.child,
    this.onTap,
    this.scale = 0.96,
  });

  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> {
  bool _down = false;

  void _set(bool v) {
    if (_down != v) setState(() => _down = v);
  }

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onTap != null;
    return Listener(
      onPointerDown: enabled ? (_) => _set(true) : null,
      onPointerUp: (_) => _set(false),
      onPointerCancel: (_) => _set(false),
      child: AnimatedScale(
        scale: _down && !Motion.reduced(context) ? widget.scale : 1,
        duration: Motion.press,
        curve: Motion.easeOut,
        child: widget.child,
      ),
    );
  }
}

/// Ekrana ilk girişte gecikmeli belirme + aşağıdan kayma.
/// [delay] sıralı girişin adımı, [distance] ne kadar kayacağı (ana öğe daha uzun yol alır).
class Entrance extends StatefulWidget {
  final Widget child;
  final Duration delay;
  final double distance;
  final Duration duration;

  const Entrance({
    super.key,
    required this.child,
    this.delay = Duration.zero,
    this.distance = 18,
    this.duration = Motion.enter,
  });

  @override
  State<Entrance> createState() => _EntranceState();
}

class _EntranceState extends State<Entrance>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: widget.duration,
  );
  late final Animation<double> _t = CurvedAnimation(
    parent: _c,
    curve: Motion.easeOut,
  );
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer(widget.delay, () {
      if (mounted) _c.forward();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduce = Motion.reduced(context);
    return AnimatedBuilder(
      animation: _t,
      child: widget.child,
      builder: (context, child) => Opacity(
        opacity: _t.value,
        child: Transform.translate(
          offset: Offset(0, reduce ? 0 : (1 - _t.value) * widget.distance),
          child: child,
        ),
      ),
    );
  }
}

/// Sıralı giriş için azalan aralıklı gecikme: 0, 70, 125, 170, 205 ... ms
/// (eşit aralık mekanik görünür; ilk 6 öğeden sonrası sonuncuyla birlikte gelir).
Duration staggerDelay(int index, {int baseMs = 0}) {
  const steps = [0, 70, 125, 170, 205, 230];
  final i = index.clamp(0, steps.length - 1);
  return Duration(milliseconds: baseMs + steps[i]);
}

/// Sonsuz, yavaş yukarı-aşağı süzülme (ortam döngüsü). Hareket azaltılmışsa durur.
class Floating extends StatefulWidget {
  final Widget child;
  final double amplitude;
  final Duration period;
  final double phase;

  const Floating({
    super.key,
    required this.child,
    this.amplitude = 5,
    this.period = const Duration(milliseconds: 4200),
    this.phase = 0,
  });

  @override
  State<Floating> createState() => _FloatingState();
}

class _FloatingState extends State<Floating>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: widget.period,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final run =
        !Motion.reduced(context) && TickerMode.valuesOf(context).enabled;
    if (run && !_c.isAnimating) {
      _c.repeat();
    } else if (!run) {
      _c.stop();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      child: widget.child,
      builder: (context, child) {
        final v = math.sin((_c.value + widget.phase) * 2 * math.pi);
        return Transform.translate(
          offset: Offset(0, v * widget.amplitude),
          child: child,
        );
      },
    );
  }
}
