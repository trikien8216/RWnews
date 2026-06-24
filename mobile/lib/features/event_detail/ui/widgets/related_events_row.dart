import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../shared/models/event.dart';

class RelatedEventsRow extends StatelessWidget {
  const RelatedEventsRow({super.key, required this.events});

  final List<RelatedEvent> events;

  @override
  Widget build(BuildContext context) {
    if (events.isEmpty) return const SizedBox.shrink();

    return SizedBox(
      height: 120,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: events.length,
        separatorBuilder: (_, __) => const SizedBox(width: 12),
        itemBuilder: (context, index) {
          final event = events[index];
          return Semantics(
            label: 'Sự kiện liên quan ${event.title}',
            button: true,
            child: InkWell(
              onTap: () => context.pushNamed(
                'event_detail',
                pathParameters: {'id': event.id},
              ),
              borderRadius: BorderRadius.circular(12),
              child: Container(
                width: 200,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  border: Border.all(color: Theme.of(context).dividerColor),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      event.title,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                    const Spacer(),
                    Text(
                      '${event.articleCount} bài',
                      style: Theme.of(context).textTheme.labelSmall,
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
