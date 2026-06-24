import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../shared/models/event.dart';
import '../../../shared/widgets/category_badge.dart';
import '../../../shared/widgets/error_view.dart';
import '../../../shared/widgets/loading_shimmer.dart';
import '../providers/event_detail_provider.dart';
import 'widgets/article_list_item.dart';
import 'widgets/related_events_row.dart';
import 'widgets/source_breakdown.dart';
import 'widgets/timeline_view.dart';

class EventDetailScreen extends ConsumerWidget {
  const EventDetailScreen({
    super.key,
    required this.eventId,
    this.preview,
  });

  final String eventId;
  final EventSummary? preview;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final detailAsync = ref.watch(eventDetailProvider(eventId));
    final timelineAsync = ref.watch(timelineProvider(eventId));

    return detailAsync.when(
      data: (detail) => Scaffold(
        body: _DetailBody(detail: detail, timelineAsync: timelineAsync),
      ),
      loading: () => Scaffold(
        body: preview != null
            ? _DetailBody(
                detail: _previewAsDetail(preview!),
                timelineAsync: const AsyncValue.loading(),
              )
            : const LoadingShimmer(itemCount: 3),
      ),
      error: (err, _) => Scaffold(
        appBar: AppBar(
          leading: IconButton(
            icon: const Icon(Icons.arrow_back),
            onPressed: () => context.pop(),
          ),
          title: Text(_errorTitle(err)),
        ),
        body: ErrorView(
          error: err,
          onRetry: () {
            ref.invalidate(eventDetailProvider(eventId));
            ref.invalidate(timelineProvider(eventId));
          },
        ),
      ),
    );
  }

  String _errorTitle(Object err) {
    if (err is NotFoundException) return 'Không tìm thấy sự kiện';
    return 'Chi tiết sự kiện';
  }

  EventDetail _previewAsDetail(EventSummary summary) {
    return EventDetail(
      id: summary.id,
      title: summary.title,
      summary: summary.summary,
      category: summary.category,
      importanceScore: summary.importanceScore,
      articleCount: summary.articleCount,
      firstSeenAt: summary.firstSeenAt,
      lastUpdatedAt: summary.lastUpdatedAt,
      articles: const [],
      sources: summary.sources
          .map((s) => SourceBreakdown(name: s, articleCount: 1))
          .toList(),
      relatedEvents: const [],
    );
  }
}

class _DetailBody extends StatelessWidget {
  const _DetailBody({
    required this.detail,
    required this.timelineAsync,
  });

  final EventDetail detail;
  final AsyncValue timelineAsync;

  @override
  Widget build(BuildContext context) {
    return CustomScrollView(
      slivers: [
        SliverAppBar(
          expandedHeight: 220,
          pinned: true,
          flexibleSpace: FlexibleSpaceBar(
            title: Text(
              detail.title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                shadows: [Shadow(blurRadius: 8, color: Colors.black54)],
              ),
            ),
            background: _HeaderImage(url: detail.articles.isNotEmpty
                ? detail.articles.first.thumbnailUrl
                : null),
          ),
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CategoryBadge(
                  name: detail.category.name,
                  slug: detail.category.slug,
                  icon: detail.category.icon,
                ),
                const SizedBox(height: 12),
                if (detail.summary != null && detail.summary!.isNotEmpty)
                  Text(detail.summary!, style: Theme.of(context).textTheme.bodyLarge),
                const SizedBox(height: 8),
                Text(
                  '${detail.articleCount} bài • ${DateFormatter.dateRange(detail.firstSeenAt, detail.lastUpdatedAt)}',
                  style: Theme.of(context).textTheme.labelMedium,
                ),
              ],
            ),
          ),
        ),
        SliverToBoxAdapter(child: SourceBreakdownRow(sources: detail.sources)),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 24, 16, 8),
            child: Text(
              'Diễn biến',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: timelineAsync.when(
            data: (timeline) => TimelineView(entries: timeline.entries),
            loading: () => const Padding(
              padding: EdgeInsets.all(24),
              child: Center(child: CircularProgressIndicator()),
            ),
            error: (_, __) => const Padding(
              padding: EdgeInsets.all(16),
              child: Text('Không tải được diễn biến'),
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 24, 16, 8),
            child: Text(
              'Bài viết liên quan',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
            ),
          ),
        ),
        SliverList(
          delegate: SliverChildBuilderDelegate(
            (context, index) => ArticleListItem(article: detail.articles[index]),
            childCount: detail.articles.length,
          ),
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 24, 16, 8),
            child: Text(
              'Sự kiện liên quan',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
            ),
          ),
        ),
        SliverToBoxAdapter(child: RelatedEventsRow(events: detail.relatedEvents)),
        const SliverToBoxAdapter(child: SizedBox(height: 24)),
      ],
    );
  }
}

class _HeaderImage extends StatelessWidget {
  const _HeaderImage({this.url});

  final String? url;

  @override
  Widget build(BuildContext context) {
    if (url == null || url!.isEmpty) {
      return const ThumbnailFallback();
    }

    return Stack(
      fit: StackFit.expand,
      children: [
        CachedNetworkImage(
          imageUrl: url!,
          fit: BoxFit.cover,
          memCacheWidth: 800,
          placeholder: (_, __) => const ThumbnailSkeleton(),
          errorWidget: (_, __, ___) => const ThumbnailFallback(),
        ),
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Colors.transparent,
                Colors.black.withValues(alpha: 0.7),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
