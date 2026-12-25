// Gene - Dec, 25, 2026: unit tests for filterSortAndPaginate across large datasets
import 'package:flutter_test/flutter_test.dart';
import 'package:genexync/ui/widgets/paginated_table_controls.dart';

void main() {
  test(
    'filterSortAndPaginate slices, sorts, and clamps out-of-range pages',
    () {
      final items = List<int>.generate(250, (i) => i + 1);
      final page0 = filterSortAndPaginate<int>(
        source: items,
        pageIndex: 0,
        pageSize: 25,
        filter: (n) => n.isEven,
        comparator: (a, b) => b.compareTo(a),
      );
      expect(page0.totalCount, 125);
      expect(page0.totalPages, 5);
      expect(page0.items.length, 25);
      expect(page0.items.first, 250);
      expect(page0.items.last, 202);
      expect(page0.startItem, 1);
      expect(page0.endItem, 25);
      expect(page0.hasPrev, isFalse);
      expect(page0.hasNext, isTrue);

      final clamped = filterSortAndPaginate<int>(
        source: items,
        pageIndex: 99,
        pageSize: 25,
        filter: (n) => n.isEven,
      );
      expect(clamped.pageIndex, 4);
      expect(clamped.hasNext, isFalse);
      expect(clamped.hasPrev, isTrue);
    },
  );
}
