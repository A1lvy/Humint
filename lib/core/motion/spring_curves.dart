import 'package:flutter/animation.dart';
import 'package:flutter/physics.dart';

/// Spring-physics animation descriptors for Humint.
/// Used for natural, fluid interactions instead of linear or default Material curves.
abstract final class SpringCurves {
  /// Standard spring — ~280–320ms feel. Used for screen transitions and general items.
  static const SpringDescription standard = SpringDescription(
    mass: 1.0,
    stiffness: 300,
    damping: 28,
  );

  /// Snappy spring — ~200ms feel. Used for pills, beads, and quick micro-interactions.
  static const SpringDescription snappy = SpringDescription(
    mass: 0.8,
    stiffness: 400,
    damping: 30,
  );

  /// Gentle spring — ~400ms feel. Used for sheet expansion and ambient transitions.
  static const SpringDescription gentle = SpringDescription(
    mass: 1.2,
    stiffness: 180,
    damping: 22,
  );

  static Curve get standardCurve => const _SpringSimulationCurve(standard);
  static Curve get snappyCurve => const _SpringSimulationCurve(snappy);
  static Curve get gentleCurve => const _SpringSimulationCurve(gentle);
}

class _SpringSimulationCurve extends Curve {
  const _SpringSimulationCurve(this.description);
  final SpringDescription description;

  @override
  double transform(double t) {
    if (t <= 0.0) return 0.0;
    if (t >= 1.0) return 1.0;
    final simulation = SpringSimulation(
      description,
      0,
      1,
      0,
      tolerance: const Tolerance(distance: 0.001, velocity: 0.001),
    );
    return simulation.x(t * 1.0).clamp(0.0, 1.0);
  }
}
