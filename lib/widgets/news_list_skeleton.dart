import 'package:flutter/material.dart';

import '../core/constants.dart';

class NewsListSkeleton extends StatefulWidget {
  final int itemCount;

  const NewsListSkeleton({
    super.key,
    this.itemCount = 6,
  }) : assert(itemCount >= 0);

  @override
  State<NewsListSkeleton> createState() => _NewsListSkeletonState();
}

class _NewsListSkeletonState extends State<NewsListSkeleton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  bool _animationsDisabled = false;

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    _animationsDisabled = MediaQuery.disableAnimationsOf(context);

    if (_animationsDisabled) {
      _controller.stop();
      _controller.value = 0.5;
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Loading stories',
      liveRegion: true,
      child: ExcludeSemantics(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final isWide =
                constraints.maxWidth >= AppConstants.wideScreenBreakpoint;

            if (isWide) {
              return GridView.builder(
                padding: const EdgeInsets.all(
                  AppConstants.screenPadding,
                ),
                physics: const NeverScrollableScrollPhysics(),
                itemCount: widget.itemCount,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  crossAxisSpacing: 16,
                  mainAxisSpacing: 16,
                  mainAxisExtent: 172,
                ),
                itemBuilder: (context, index) {
                  return _SkeletonNewsCard(
                    animation: _controller,
                    index: index,
                    animationsDisabled: _animationsDisabled,
                  );
                },
              );
            }

            return ListView.separated(
              padding: const EdgeInsets.all(
                AppConstants.screenPadding,
              ),
              physics: const NeverScrollableScrollPhysics(),
              itemCount: widget.itemCount,
              separatorBuilder: (context, index) {
                return const SizedBox(height: 14);
              },
              itemBuilder: (context, index) {
                return _SkeletonNewsCard(
                  animation: _controller,
                  index: index,
                  animationsDisabled: _animationsDisabled,
                );
              },
            );
          },
        ),
      ),
    );
  }
}

class _SkeletonNewsCard extends StatelessWidget {
  final Animation<double> animation;

  final int index;

  final bool animationsDisabled;

  const _SkeletonNewsCard({
    required this.animation,
    required this.index,
    required this.animationsDisabled,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    final baseColor = scheme.surfaceContainerHighest;

    final highlightColor = Color.lerp(
      baseColor,
      scheme.surface,
      0.75,
    )!;

    final content = _SkeletonCardContent(
      index: index,
      color: baseColor,
    );

    return Card(
      margin: EdgeInsets.zero,
      elevation: 0,
      color: scheme.surfaceContainerLow,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(
          AppConstants.cardRadius,
        ),
        side: BorderSide(
          color: scheme.outlineVariant,
          width: 0.7,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: animationsDisabled
            ? content
            : AnimatedBuilder(
                animation: animation,
                child: content,
                builder: (context, child) {
                  final position = -2.0 + (animation.value * 4.0);

                  return ShaderMask(
                    blendMode: BlendMode.srcATop,
                    shaderCallback: (bounds) {
                      return LinearGradient(
                        begin: Alignment(position - 1, -0.3),
                        end: Alignment(position + 1, 0.3),
                        colors: [
                          baseColor,
                          highlightColor,
                          baseColor,
                        ],
                        stops: const [
                          0.1,
                          0.5,
                          0.9,
                        ],
                        tileMode: TileMode.clamp,
                      ).createShader(bounds);
                    },
                    child: child,
                  );
                },
              ),
      ),
    );
  }
}

class _SkeletonCardContent extends StatelessWidget {
  final int index;

  final Color color;

  const _SkeletonCardContent({
    required this.index,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final secondTitleWidth = switch (index % 3) {
      0 => 0.76,
      1 => 0.58,
      _ => 0.88,
    };

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Website domain and publication time.
        Row(
          children: [
            Expanded(
              flex: 5,
              child: _SkeletonBar(
                height: 12,
                color: color,
              ),
            ),
            const Spacer(flex: 4),
            Expanded(
              flex: 3,
              child: _SkeletonBar(
                height: 12,
                color: color,
              ),
            ),
          ],
        ),

        const SizedBox(height: 18),

        // First title line.
        _SkeletonBar(
          height: 17,
          color: color,
        ),

        const SizedBox(height: 9),

        // Second title line.
        FractionallySizedBox(
          widthFactor: secondTitleWidth,
          child: _SkeletonBar(
            height: 17,
            color: color,
          ),
        ),

        const SizedBox(height: 22),

        // Score, comments and trailing action.
        Row(
          children: [
            Expanded(
              flex: 3,
              child: _SkeletonBar(
                height: 13,
                color: color,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              flex: 4,
              child: _SkeletonBar(
                height: 13,
                color: color,
              ),
            ),
            const Spacer(flex: 6),
            Container(
              width: 20,
              height: 20,
              decoration: BoxDecoration(
                color: color,
                shape: BoxShape.circle,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _SkeletonBar extends StatelessWidget {
  final double height;

  final Color color;

  const _SkeletonBar({
    required this.height,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      height: height,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(6),
      ),
    );
  }
}
