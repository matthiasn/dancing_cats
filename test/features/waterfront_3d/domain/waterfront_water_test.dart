import 'dart:math' as math;
import 'dart:typed_data';

import 'package:dancing_cats/features/waterfront_3d/domain/waterfront_water.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'water changes shape and normals, remains bounded, and replays exactly',
    () {
      final field = WaterfrontWater();
      final original = Float32List.fromList(field.positions);
      final normals = Float32List.fromList(field.normals);
      field.sample(0.8);
      var changedHeights = 0;
      var changedNormals = 0;
      for (var i = 0; i < field.positions.length; i += 3) {
        if ((field.positions[i + 1] - original[i + 1]).abs() > 0.01) {
          changedHeights++;
        }
        if ((field.normals[i] - normals[i]).abs() > 0.01) changedNormals++;
        expect(field.positions[i], original[i]);
        expect(field.positions[i + 2], original[i + 2]);
        expect(field.positions[i + 1], inInclusiveRange(-0.51, 0.13));
        final nx = field.normals[i];
        final ny = field.normals[i + 1];
        final nz = field.normals[i + 2];
        expect(math.sqrt(nx * nx + ny * ny + nz * nz), closeTo(1, 1e-6));
      }
      expect(changedHeights, greaterThan(10000));
      expect(changedNormals, greaterThan(10000));
      field.sample(0);
      expect(field.positions, orderedEquals(original));
      expect(field.normals, orderedEquals(normals));
    },
  );
}
