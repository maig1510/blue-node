import '../../domain/models/tank_shape.dart';
import '../../l10n/app_localizations.dart';

/// What the tank shapes and their measurements are called on screen.
///
/// Exhaustive switches: a shape or dimension added to the model without a
/// name here is a compile error, not a blank label.
extension TankShapeText on AppLocalizations {
  String tankShapeName(TankShape shape) => switch (shape) {
    TankShape.cylinder => tankShapeCylinder,
    TankShape.rectangular => tankShapeRectangular,
    TankShape.triangular => tankShapeTriangular,
  };

  String tankDimensionName(TankDimension dimension) => switch (dimension) {
    TankDimension.diameter => tankDimensionDiameter,
    TankDimension.width => tankDimensionWidth,
    TankDimension.depth => tankDimensionDepth,
    TankDimension.base => tankDimensionBase,
    TankDimension.triangleHeight => tankDimensionTriangleHeight,
  };

  /// A clarification under the field, for the dimensions that need one.
  ///
  /// Two different "heights" end up side by side in the form, so the
  /// triangle's has to say which it is.
  String? tankDimensionHint(TankDimension dimension) => switch (dimension) {
    TankDimension.triangleHeight => tankDimensionTriangleHeightHint,
    _ => null,
  };
}
