import 'package:flutter/material.dart';

import '../../../../shared/models/event.dart';
class SourceBreakdownRow extends StatelessWidget {
  const SourceBreakdownRow({super.key, required this.sources});

  final List<SourceBreakdown> sources;

  @override
  Widget build(BuildContext context) {
    if (sources.isEmpty) return const SizedBox.shrink();

    return SizedBox(
      height: 36,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: sources.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final source = sources[index];
          return InputChip(
            label: Text('${source.name} (${source.articleCount})'),
            onPressed: () {},
          );
        },
      ),
    );
  }
}
