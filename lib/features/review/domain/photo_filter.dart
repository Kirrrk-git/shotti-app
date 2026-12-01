import 'dart:ui';

/// Curated photographic color-grading presets for post-capture review.
enum PhotoFilterPreset {
  original(id: 'original', label: 'Original', matrix: _identityMatrix),
  warmFilm(
    id: 'warm_film',
    label: 'Warm Film',
    matrix: <double>[
      1.07, 0.03, -0.02, 0, 6, //
      0.01, 1.02, -0.01, 0, 3, //
      -0.02, 0.01, 0.90, 0, -4, //
      0, 0, 0, 1, 0, //
    ],
  ),
  kindredGlow(
    id: 'kindred_glow',
    label: 'Kindred',
    matrix: <double>[
      1.06, 0.02, 0.01, 0, 6, //
      -0.01, 0.97, 0.02, 0, -1, //
      0.02, 0.01, 1.06, 0, 5, //
      0, 0, 0, 1, 0, //
    ],
  ),
  crispEditorial(
    id: 'crisp',
    label: 'Crisp',
    matrix: <double>[
      1.15, -0.04, -0.01, 0, -12, //
      -0.02, 1.14, -0.02, 0, -12, //
      -0.01, -0.03, 1.15, 0, -12, //
      0, 0, 0, 1, 0, //
    ],
  ),
  coolMist(
    id: 'cool_mist',
    label: 'Cool Mist',
    matrix: <double>[
      0.93, 0.01, 0.02, 0, 2, //
      0.01, 1.02, 0.03, 0, 5, //
      0.02, 0.04, 1.09, 0, 9, //
      0, 0, 0, 1, 0, //
    ],
  ),
  softMatte(
    id: 'soft_matte',
    label: 'Matte',
    matrix: <double>[
      0.86, 0.05, 0.02, 0, 16, //
      0.03, 0.88, 0.02, 0, 14, //
      0.02, 0.04, 0.85, 0, 13, //
      0, 0, 0, 1, 0, //
    ],
  ),
  bwStudio(
    id: 'bw_studio',
    label: 'B&W',
    matrix: <double>[
      0.335, 0.657, 0.128, 0, -12, //
      0.335, 0.657, 0.128, 0, -12, //
      0.335, 0.657, 0.128, 0, -12, //
      0, 0, 0, 1, 0, //
    ],
  );

  const PhotoFilterPreset({
    required this.id,
    required this.label,
    required this.matrix,
  });

  final String id;
  final String label;
  final List<double> matrix;

  static const List<double> _identityMatrix = <double>[
    1, 0, 0, 0, 0, //
    0, 1, 0, 0, 0, //
    0, 0, 1, 0, 0, //
    0, 0, 0, 1, 0, //
  ];

  /// Whether applying this preset with [intensity] produces any visible change.
  bool isActiveAt(double intensity) =>
      this != PhotoFilterPreset.original && intensity > 0.005;

  /// Linearly blends between the identity matrix and this preset's 4x5 matrix.
  List<double> interpolatedMatrix(double intensity) {
    final t = intensity.clamp(0.0, 1.0);
    if (this == PhotoFilterPreset.original || t <= 0.0) {
      return List<double>.of(_identityMatrix);
    }
    if (t >= 1.0) {
      return List<double>.of(matrix);
    }
    return List<double>.generate(
      20,
      (i) => _identityMatrix[i] + (matrix[i] - _identityMatrix[i]) * t,
      growable: false,
    );
  }

  /// Returns a Flutter [ColorFilter] at [intensity], or `null` when neutral.
  ColorFilter? toColorFilter(double intensity) {
    if (!isActiveAt(intensity)) return null;
    return ColorFilter.matrix(interpolatedMatrix(intensity));
  }
}
