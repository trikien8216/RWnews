import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/utils/date_formatter.dart';
import '../../../../shared/models/event.dart';
import '../../../../shared/widgets/category_badge.dart';
import '../../../../shared/widgets/loading_shimmer.dart';
import '../../../../shared/widgets/source_chip.dart';

class EventCard extends StatelessWidget {
  const EventCard({super.key, required this.event});

  final EventSummary event;

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: Semantics(
        label: 'Sự kiện: ${event.title}',
        button: true,
        child: InkWell(
          onTap: () => context.pushNamed(
            'event_detail',
            pathParameters: {'id': event.id},
            extra: event,
          ),
          borderRadius: BorderRadius.circular(12),
          child: Card(
            margin: EdgeInsets.zero,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: SizedBox(
                      width: 88,
                      height: 88,
                      child: _Thumbnail(url: event.thumbnailUrl),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        CategoryBadge(
                          name: event.category.name,
                          slug: event.category.slug,
                          icon: event.category.icon,
                        ),
                        const SizedBox(height: 6),
                        Text(
                          event.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                        ),
                        if (event.summary != null && event.summary!.isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Text(
                            event.summary!,
                            maxLines: 3,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                        const SizedBox(height: 8),
                        SourceChipRow(sources: event.sources),
                        const SizedBox(height: 6),
                        Text(
                          '${event.articleCount} bài • ${DateFormatter.relative(event.lastUpdatedAt)}',
                          style: Theme.of(context).textTheme.labelSmall,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Thumbnail extends StatelessWidget {
  const _Thumbnail({this.url});

  final String? url;

  @override
  Widget build(BuildContext context) {
    if (url == null || url!.isEmpty) {
      return const ThumbnailFallback();
    }

    return CachedNetworkImage(
      imageUrl: url!,
      fit: BoxFit.cover,
      memCacheWidth: 400,
      maxWidthDiskCache: 800,
      placeholder: (_, __) => const ThumbnailSkeleton(),
      errorWidget: (_, __, ___) => const ThumbnailFallback(),
    );
  }
}
