import 'package:flutter/material.dart';

class SourceChip extends StatelessWidget {
  const SourceChip({super.key, required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Chip(
      label: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      visualDensity: VisualDensity.compact,
      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
      padding: EdgeInsets.zero,
      labelPadding: const EdgeInsets.symmetric(horizontal: 8),
    );
  }
}

class SourceChipRow extends StatelessWidget {
  const SourceChipRow({super.key, required this.sources, this.maxVisible = 3});

  final List<String> sources;
  final int maxVisible;

  @override
  Widget build(BuildContext context) {
    if (sources.isEmpty) return const SizedBox.shrink();

    final visible = sources.take(maxVisible).toList();
    final remaining = sources.length - visible.length;

    return Wrap(
      spacing: 6,
      runSpacing: 4,
      children: [
        for (final source in visible) SourceChip(label: source),
        if (remaining > 0)
          Chip(
            label: Text('+$remaining more'),
            visualDensity: VisualDensity.compact,
            materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
            padding: EdgeInsets.zero,
            labelPadding: const EdgeInsets.symmetric(horizontal: 8),
          ),
      ],
    );
  }
}
