import 'package:flutter/material.dart';

import '../core/constants.dart';
import '../core/utils.dart';
import '../models/news_item.dart';

class NewsCard extends StatelessWidget {
  final NewsItem story;

  final VoidCallback onTap;

  final String heroTag;

  const NewsCard({
    super.key,
    required this.story,
    required this.onTap,
    required this.heroTag,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    final borderRadius = BorderRadius.circular(
      AppConstants.cardRadius,
    );

    return Semantics(
      button: true,
      label: '${story.title}. '
          '${story.domain}. '
          '${story.score} points. '
          '${story.commentsCount} comments. '
          '${story.timeAgo}.',
      hint: 'Open story details',
      onTap: onTap,
      excludeSemantics: true,
      child: Card(
        margin: EdgeInsets.zero,
        elevation: 0,
        // White card on the light grey feed background.
        color: scheme.surfaceContainerLowest,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: borderRadius,
          side: BorderSide(
            color: scheme.outlineVariant,
            width: 0.8,
          ),
        ),
        child: InkWell(
          onTap: onTap,
          borderRadius: borderRadius,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _NewsCardHeader(
                  domain: story.domain,
                  timeAgo: story.timeAgo,
                  hasUrl: story.hasUrl,
                ),
                const SizedBox(height: 14),
                Hero(
                  tag: heroTag,
                  child: Material(
                    type: MaterialType.transparency,
                    child: Text(
                      story.title,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: scheme.onSurface,
                        height: 1.35,
                        letterSpacing: -0.2,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Divider(
                  height: 1,
                  thickness: 1,
                  color: scheme.outlineVariant.withValues(alpha: 0.6),
                ),
                const SizedBox(height: 12),
                _NewsCardFooter(
                  score: story.score,
                  commentsCount: story.commentsCount,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// Displays the website domain and publication time.
class _NewsCardHeader extends StatelessWidget {
  final String domain;

  final String timeAgo;

  final bool hasUrl;

  const _NewsCardHeader({
    required this.domain,
    required this.timeAgo,
    required this.hasUrl,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Row(
      children: [
        Container(
          width: 30,
          height: 30,
          decoration: BoxDecoration(
            color: scheme.primaryContainer,
            borderRadius: BorderRadius.circular(9),
          ),
          child: Icon(
            hasUrl ? Icons.language_rounded : Icons.forum_outlined,
            size: 17,
            color: scheme.onPrimaryContainer,
          ),
        ),
        const SizedBox(width: 9),
        Expanded(
          flex: 3,
          child: Text(
            domain,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.labelLarge?.copyWith(
              color: scheme.primary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Flexible(
          flex: 2,
          child: Align(
            alignment: AlignmentDirectional.centerEnd,
            child: Text(
              timeAgo,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.end,
              style: theme.textTheme.bodySmall?.copyWith(
                color: scheme.onSurfaceVariant,
                fontWeight: FontWeight.w400,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

// Displays the article's score and comment count.
class _NewsCardFooter extends StatelessWidget {
  final int score;

  final int commentsCount;

  const _NewsCardFooter({
    required this.score,
    required this.commentsCount,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Row(
      children: [
        Expanded(
          child: Wrap(
            spacing: 16,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              _NewsMetric(
                icon: Icons.arrow_upward_rounded,
                value: AppUtils.formatNumber(score),
                color: scheme.primary,
              ),
              _NewsMetric(
                icon: Icons.mode_comment_outlined,
                value: AppUtils.formatNumber(commentsCount),
                color: scheme.onSurfaceVariant,
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        Icon(
          Icons.chevron_right_rounded,
          size: 22,
          color: scheme.onSurfaceVariant,
        ),
      ],
    );
  }
}

// Reusable icon and number combination.
class _NewsMetric extends StatelessWidget {
  final IconData icon;

  final String value;

  final Color color;

  const _NewsMetric({
    required this.icon,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          icon,
          size: 17,
          color: color,
        ),
        const SizedBox(width: 5),
        Flexible(
          child: Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.labelLarge?.copyWith(
              color: color,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}
