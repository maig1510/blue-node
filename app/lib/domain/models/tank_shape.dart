/// The tank shapes the backend knows about, and the measurements each needs.
///
/// This mirrors `backend/api/calculators/` — one module per shape there, one
/// value here. A fourth shape means touching both sides, plus the
/// `tanks_shape_dimensions` CHECK in `backend/infra/timescale/init.sql`.
///
/// The form is driven off this table rather than a `switch` spread across the
/// screens: pick a shape, render its fields. What each is called on screen is
/// the UI's business (`ui/tanks/tank_shape_text.dart`); enums, so that a new
/// shape or dimension without a name there does not compile.
library;

import 'package:flutter/material.dart';

/// One measurement a shape needs. All dimensions are centimetres.
enum TankDimension {
  diameter('diameter_cm'),
  width('width_cm'),
  depth('depth_cm'),
  base('base_cm'),

  /// The altitude of the triangular floor plan, not the tank's own height.
  /// See backend/api/calculators/triangular.py.
  triangleHeight('triangle_height_cm');

  const TankDimension(this.key);

  /// The JSON key the API expects in the tank's `dimensions` map.
  final String key;
}

enum TankShape {
  cylinder('cylinder', Icons.circle_outlined, [TankDimension.diameter]),
  rectangular('rectangular', Icons.crop_square, [
    TankDimension.width,
    TankDimension.depth,
  ]),
  triangular('triangular', Icons.change_history, [
    TankDimension.base,
    TankDimension.triangleHeight,
  ]);

  const TankShape(this.value, this.icon, this.dimensions);

  /// The exact string stored in `tanks.shape` and accepted by the API.
  final String value;

  /// The tank's FOOTPRINT, which is what the shape actually describes: a
  /// circle, a square or a triangle seen from above.
  final IconData icon;

  /// The measurements this shape needs, in the order the form asks for them.
  final List<TankDimension> dimensions;

  /// Look up a shape by the value the API uses.
  ///
  /// Falls back to the first shape rather than throwing: a tank created
  /// against a newer backend should still render, not crash the list.
  static TankShape byValue(String value) {
    return values.firstWhere(
      (shape) => shape.value == value,
      orElse: () => values.first,
    );
  }
}
