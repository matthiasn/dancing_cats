import 'package:dancing_cats/features/waterfront_3d/domain/waterfront_character_mesh.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('suit and head each form one closed, connected smooth surface', () {
    for (final mesh in [
      WaterfrontCharacterMesh.suit,
      WaterfrontCharacterMesh.head,
    ]) {
      expect(mesh.positions.length, lessThan(65536));
      final parents = List.generate(mesh.positions.length, (i) => i);
      int root(int vertex) {
        var v = vertex;
        while (parents[v] != v) {
          v = parents[v];
        }
        return v;
      }

      final edges = <(int, int), int>{};
      for (var i = 0; i < mesh.indices.length; i += 3) {
        final tri = mesh.indices.sublist(i, i + 3);
        for (var j = 0; j < 3; j++) {
          final a = tri[j];
          final b = tri[(j + 1) % 3];
          parents[root(a)] = root(b);
          final edge = a < b ? (a, b) : (b, a);
          edges.update(edge, (count) => count + 1, ifAbsent: () => 1);
        }
      }
      expect({for (var i = 0; i < parents.length; i++) root(i)}, hasLength(1));
      expect(
        edges.values.every((count) => count == 2),
        isTrue,
        reason:
            'Every edge must join two faces, including ears and sleeve openings.',
      );
      for (final normal in mesh.normals) {
        expect(normal.length, closeTo(1, 1e-5));
      }
    }
  });

  test(
    'cloth skin weights are normalized and blend across elbows and knees',
    () {
      final mesh = WaterfrontCharacterMesh.suit;
      var blended = 0;
      for (final p in mesh.positions) {
        final weights = WaterfrontCharacterMesh.weights(p);
        expect(weights.length, inInclusiveRange(1, 4));
        expect(
          weights.fold<double>(0, (sum, entry) => sum + entry.$2),
          closeTo(1, 1e-6),
        );
        for (final entry in weights) {
          expect(entry.$1, inInclusiveRange(0, 11));
          expect(entry.$2, inInclusiveRange(0, 1));
        }
        if (weights.length > 1) blended++;
      }
      expect(blended, greaterThan(100));
      expect(mesh.skinnedVertices().length, mesh.positions.length * 26);
    },
  );
}
