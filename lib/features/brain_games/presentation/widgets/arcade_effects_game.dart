import 'dart:math' as math;

import 'package:flame/components.dart';
import 'package:flame/game.dart';
import 'package:flame/particles.dart';
import 'package:material_ui/material_ui.dart';

/// Shared 60 fps Flame engine base/overlay powering particle bursts,
/// floating score/combo popups, gentle wrong-tap camera shake, and Fever Mode
/// aura sparkles across all 10 Brain Games.
class ArcadeEffectsGame extends FlameGame {
  ArcadeEffectsGame({
    this.accentColor = const Color(0xFF38BDF8),
    this.secondaryColor = const Color(0xFFA855F7),
  });

  final Color accentColor;
  final Color secondaryColor;

  final math.Random _rng = math.Random();
  bool feverMode = false;
  double _feverSpawnAccum = 0;
  double _ambientSpawnAccum = 0;
  double _shakeTimer = 0;
  double _shakeIntensity = 0;

  @override
  Color backgroundColor() => Colors.transparent;

  /// Spawns a joyful burst of glowing sparkles at [position] (in widget/game coords).
  void spawnBurst(
    Vector2 position, {
    Color? color,
    int count = 18,
    double speed = 170,
  }) {
    if (!isMounted || !hasLayout) return;
    final burstColor = color ?? accentColor;
    add(
      ParticleSystemComponent(
        position: position.clone(),
        particle: Particle.generate(
          count: count,
          lifespan: 0.65,
          generator: (i) {
            final angle = (_rng.nextDouble() * math.pi * 2);
            final mag = speed * (0.35 + _rng.nextDouble() * 0.85);
            final vx = math.cos(angle) * mag;
            final vy = math.sin(angle) * mag - 45;
            final radius = 2.5 + _rng.nextDouble() * 3.8;
            final pColor = i.isEven
                ? burstColor
                : Color.lerp(burstColor, Colors.white, 0.45)!;
            return AcceleratedParticle(
              speed: Vector2(vx, vy),
              acceleration: Vector2(0, 260),
              child: CircleParticle(
                radius: radius,
                paint: Paint()..color = pColor,
              ),
            );
          },
        ),
      ),
    );
  }

  /// Spawns a floating `+XP` or `COMBO!` popup that rises and fades out.
  void spawnFloatingText(
    Vector2 position,
    String label, {
    Color color = const Color(0xFFFDE047),
  }) {
    if (!isMounted || !hasLayout) return;
    add(_FloatingLabelComponent(text: label, position: position.clone(), color: color));
  }

  /// Triggers a crisp, short damped camera shake on errors.
  void triggerShake({double intensity = 8.0, double duration = 0.28}) {
    _shakeIntensity = intensity;
    _shakeTimer = duration;
  }

  void setFeverMode(bool enabled) {
    feverMode = enabled;
  }

  @override
  void update(double dt) {
    super.update(dt);

    // Gentle camera shake
    if (_shakeTimer > 0) {
      _shakeTimer = (_shakeTimer - dt).clamp(0.0, 1.0);
      final decay = _shakeTimer / 0.28;
      final dx = (_rng.nextDouble() * 2 - 1) * _shakeIntensity * decay;
      final dy = (_rng.nextDouble() * 2 - 1) * _shakeIntensity * decay;
      camera.viewfinder.position = Vector2(dx, dy);
    } else if (camera.viewfinder.position.length2 > 0.001) {
      camera.viewfinder.position = Vector2.zero();
    }

    if (!hasLayout || size.x <= 0 || size.y <= 0) return;

    // Subtle ambient floating motes for living glass atmosphere
    _ambientSpawnAccum += dt;
    if (_ambientSpawnAccum >= 0.35) {
      _ambientSpawnAccum = 0;
      final x = _rng.nextDouble() * size.x;
      final y = size.y + 8;
      add(
        ParticleSystemComponent(
          position: Vector2(x, y),
          particle: AcceleratedParticle(
            lifespan: 3.2,
            speed: Vector2((_rng.nextDouble() - 0.5) * 18, -32 - _rng.nextDouble() * 28),
            child: CircleParticle(
              radius: 1.5 + _rng.nextDouble() * 2.0,
              paint: Paint()
                ..color = (_rng.nextBool() ? accentColor : secondaryColor)
                    .withValues(alpha: 0.28),
            ),
          ),
        ),
      );
    }

    // Energetic golden aura embers during Fever Mode
    if (feverMode) {
      _feverSpawnAccum += dt;
      if (_feverSpawnAccum >= 0.08) {
        _feverSpawnAccum = 0;
        final x = _rng.nextDouble() * size.x;
        final y = size.y + 4;
        add(
          ParticleSystemComponent(
            position: Vector2(x, y),
            particle: AcceleratedParticle(
              lifespan: 1.4,
              speed: Vector2((_rng.nextDouble() - 0.5) * 40, -110 - _rng.nextDouble() * 80),
              child: CircleParticle(
                radius: 2.2 + _rng.nextDouble() * 2.5,
                paint: Paint()
                  ..color = (_rng.nextBool()
                          ? const Color(0xFFFBBF24)
                          : const Color(0xFFEC4899))
                      .withValues(alpha: 0.65),
              ),
            ),
          ),
        );
      }
    }
  }
}

class _FloatingLabelComponent extends TextComponent {
  _FloatingLabelComponent({
    required String text,
    required Vector2 position,
    required Color color,
  }) : super(
          text: text,
          position: position,
          anchor: Anchor.center,
          textRenderer: TextPaint(
            style: TextStyle(
              color: color,
              fontSize: 18,
              fontWeight: FontWeight.w900,
              shadows: const [
                Shadow(color: Colors.black54, blurRadius: 8, offset: Offset(0, 2)),
              ],
            ),
          ),
        );

  double _elapsed = 0;
  static const double _lifespan = 0.85;

  @override
  void update(double dt) {
    super.update(dt);
    _elapsed += dt;
    position.y -= 52 * dt;
    if (_elapsed >= _lifespan) {
      removeFromParent();
    }
  }
}
