import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../shared/providers/categories_provider.dart';
import '../../providers/feed_filter_provider.dart';

class CategoryFilterBar extends ConsumerWidget {
  const CategoryFilterBar({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final categoriesAsync = ref.watch(categoriesProvider);
    final selected = ref.watch(feedFilterProvider.select((f) => f.categorySlug));

    return categoriesAsync.when(
      data: (categories) => SizedBox(
        height: 44,
        child: ListView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          children: [
            _FilterChip(
              label: 'Tất cả',
              selected: selected == null,
              onTap: () => ref.read(feedFilterProvider.notifier).clearCategory(),
            ),
            for (final category in categories)
              _FilterChip(
                label: '${category.icon ?? ''} ${category.name}'.trim(),
                selected: selected == category.slug,
                onTap: () => ref
                    .read(feedFilterProvider.notifier)
                    .setCategory(category.slug),
              ),
          ],
        ),
      ),
      loading: () => const SizedBox(
        height: 44,
        child: Center(child: SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))),
      ),
      error: (_, __) => const SizedBox.shrink(),
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: Semantics(
        label: 'Lọc danh mục $label',
        selected: selected,
        button: true,
        child: FilterChip(
          label: Text(label),
          selected: selected,
          onSelected: (_) => onTap(),
          showCheckmark: false,
        ),
      ),
    );
  }
}
