// Gene - Dec, 25, 2026: reusable search, sort, and pagination controls for large catalog and inventory lists
import 'package:genexync/ui/theme/app_theme.dart';
import 'package:material_ui/material_ui.dart';

class SortOption<T> {
  const SortOption({
    required this.id,
    required this.label,
    required this.comparator,
  });

  final String id;
  final String label;
  final int Function(T a, T b) comparator;
}

class PaginatedListSlice<T> {
  const PaginatedListSlice({
    required this.items,
    required this.totalCount,
    required this.pageIndex,
    required this.totalPages,
    required this.pageSize,
  });

  final List<T> items;
  final int totalCount;
  final int pageIndex;
  final int totalPages;
  final int pageSize;

  int get startItem => totalCount == 0 ? 0 : (pageIndex * pageSize) + 1;
  int get endItem =>
      totalCount == 0 ? 0 : ((pageIndex * pageSize) + items.length);
  bool get hasPrev => pageIndex > 0;
  bool get hasNext => pageIndex + 1 < totalPages;
}

PaginatedListSlice<T> filterSortAndPaginate<T>({
  required List<T> source,
  required int pageIndex,
  required int pageSize,
  bool Function(T item)? filter,
  Comparator<T>? comparator,
}) {
  final filtered = filter == null
      ? List<T>.of(source)
      : source.where(filter).toList();
  if (comparator != null) {
    filtered.sort(comparator);
  }
  final safeSize = pageSize <= 0 ? 25 : pageSize;
  final totalCount = filtered.length;
  final totalPages = totalCount == 0
      ? 1
      : ((totalCount + safeSize - 1) ~/ safeSize);
  final clampedPage = pageIndex.clamp(0, totalPages - 1);
  final start = clampedPage * safeSize;
  final end = (start + safeSize).clamp(0, totalCount);
  final slice = start < totalCount
      ? filtered.sublist(start, end)
      : const <Never>[];

  return PaginatedListSlice<T>(
    items: List<T>.of(slice),
    totalCount: totalCount,
    pageIndex: clampedPage,
    totalPages: totalPages,
    pageSize: safeSize,
  );
}

class ListSearchSortBar<T> extends StatelessWidget {
  const ListSearchSortBar({
    super.key,
    required this.searchHint,
    required this.searchQuery,
    required this.onSearchChanged,
    this.sortOptions = const [],
    this.selectedSortId,
    this.onSortChanged,
    this.trailing,
  });

  final String searchHint;
  final String searchQuery;
  final ValueChanged<String> onSearchChanged;
  final List<SortOption<T>> sortOptions;
  final String? selectedSortId;
  final ValueChanged<String>? onSortChanged;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: Wrap(
        spacing: 10,
        runSpacing: 8,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 200, maxWidth: 340),
            child: TextFormField(
              initialValue: searchQuery,
              onChanged: onSearchChanged,
              decoration: InputDecoration(
                hintText: searchHint,
                prefixIcon: const Icon(Icons.search_rounded, size: 18),
                isDense: true,
              ),
            ),
          ),
          if (sortOptions.isNotEmpty && onSortChanged != null)
            SizedBox(
              width: 210,
              child: DropdownButtonFormField<String>(
                initialValue: sortOptions.any((o) => o.id == selectedSortId)
                    ? selectedSortId
                    : sortOptions.first.id,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Sort by',
                  isDense: true,
                ),
                items: [
                  for (final opt in sortOptions)
                    DropdownMenuItem(
                      value: opt.id,
                      child: Text(opt.label, overflow: TextOverflow.ellipsis),
                    ),
                ],
                onChanged: (v) {
                  if (v != null) onSortChanged!(v);
                },
              ),
            ),
          ?trailing,
        ],
      ),
    );
  }
}

class PaginationFooter extends StatelessWidget {
  const PaginationFooter({
    super.key,
    required this.slice,
    required this.onPageChanged,
    this.onPageSizeChanged,
    this.pageSizeOptions = const [15, 25, 50, 100],
  });

  final PaginatedListSlice<Object?> slice;
  final ValueChanged<int> onPageChanged;
  final ValueChanged<int>? onPageSizeChanged;
  final List<int> pageSizeOptions;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    if (slice.totalCount == 0) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: SizedBox(
        width: double.infinity,
        child: Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 10,
          runSpacing: 8,
          children: [
            Text(
              'Showing ${slice.startItem}-${slice.endItem} of ${slice.totalCount}',
              style: theme.textTheme.bodySmall?.copyWith(
                color: scheme.onSurfaceVariant,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                if (onPageSizeChanged != null &&
                    slice.totalCount > pageSizeOptions.first)
                  SizedBox(
                    width: 112,
                    child: DropdownButtonFormField<int>(
                      initialValue: pageSizeOptions.contains(slice.pageSize)
                          ? slice.pageSize
                          : pageSizeOptions.first,
                      isDense: true,
                      decoration: const InputDecoration(
                        labelText: 'Rows',
                        contentPadding: EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 8,
                        ),
                      ),
                      items: [
                        for (final size in pageSizeOptions)
                          DropdownMenuItem(value: size, child: Text('$size')),
                      ],
                      onChanged: (v) {
                        if (v != null) onPageSizeChanged!(v);
                      },
                    ),
                  ),
                if (slice.totalPages > 1) ...[
                  IconButton(
                    tooltip: 'Previous page',
                    onPressed: slice.hasPrev
                        ? () => onPageChanged(slice.pageIndex - 1)
                        : null,
                    icon: const Icon(Icons.chevron_left_rounded),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(
                        AppTheme.controlRadius,
                      ),
                      border: Border.all(color: scheme.outline),
                    ),
                    child: Text(
                      '${slice.pageIndex + 1} / ${slice.totalPages}',
                      style: theme.textTheme.labelMedium?.copyWith(
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Next page',
                    onPressed: slice.hasNext
                        ? () => onPageChanged(slice.pageIndex + 1)
                        : null,
                    icon: const Icon(Icons.chevron_right_rounded),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}
