import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../providers/feed_filter_provider.dart';

const _periods = [
  ('today', 'Hôm nay'),
  ('week', 'Tuần này'),
  ('trending', 'Nổi bật'),
];

class PeriodTabBar extends ConsumerWidget {
  const PeriodTabBar({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selected = ref.watch(feedFilterProvider.select((f) => f.period));

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          for (final (value, label) in _periods)
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Semantics(
                  label: 'Khoảng thời gian $label',
                  selected: selected == value,
                  button: true,
                  child: ChoiceChip(
                    label: Center(child: Text(label)),
                    selected: selected == value,
                    onSelected: (_) =>
                        ref.read(feedFilterProvider.notifier).setPeriod(value),
                    showCheckmark: false,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
